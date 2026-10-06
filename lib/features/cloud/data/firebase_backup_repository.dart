import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/services/isolate_runner.dart';
import '../../files/domain/library_file.dart';
import '../../pdf_operations/domain/pdf_operations_repository.dart';
import '../domain/backup.dart';
import '../domain/backup_repository.dart';

/// Library backup over Firestore and Cloud Storage.
///
/// **One document is two writes, and they are ordered.** The bytes go to Cloud
/// Storage; the row that says "this document is backed up" goes to Firestore.
/// The row is written *after* the upload succeeds, and never before, because the
/// only thing worse than a document that is not backed up is a restore list that
/// offers one that is not there. [BackupItem.hasBytes] is what carries that
/// distinction upwards.
///
/// **The content hash is the identity everywhere.** It is the Firestore document
/// id and the Storage object name, so re-uploading the same bytes overwrites one
/// object rather than accumulating copies, and two devices that hold the same
/// report under different file names agree about it without coordinating.
///
/// **Nothing here can reach another account.** Every path is built from
/// `FirebaseAuth.instance.currentUser.uid` read at the moment of the call. There
/// is no uid parameter, because a caller able to pass one is a caller able to
/// pass the wrong one, and the Storage and Firestore rules that back this up are
/// in `docs/firebase_setup.md`.
class FirebaseBackupRepository implements BackupRepository {
  // Dart forbids named parameters beginning with an underscore, so the
  // initializing formals this lint asks for (`this._auth`) cannot be written
  // for a named constructor. The suppression is the accurate response, and the
  // same one `IsarLibraryRepository` carries.
  // ignore_for_file: prefer_initializing_formals
  FirebaseBackupRepository({
    required bool isFirebaseAvailable,
    fb.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _isFirebaseAvailable = isFirebaseAvailable,
       _auth = auth,
       _firestore = firestore,
       _storage = storage;

  final bool _isFirebaseAvailable;

  // Resolved lazily rather than in the constructor: touching
  // `FirebaseFirestore.instance` before `Firebase.initializeApp` throws, and
  // this repository is constructed by a provider that may be read in a build
  // where Firebase never came up.
  final fb.FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;
  final FirebaseStorage? _storage;

  /// Top-level Firestore collection. One document per account.
  static const String usersCollection = 'users';

  /// Sub-collection holding one row per backed-up document.
  static const String backupsCollection = 'backups';

  /// Storage prefix. Mirrors the Firestore path so a rule written for one reads
  /// the same as the rule written for the other.
  static const String storagePrefix = 'users';

  /// Long enough for a large document on a slow connection, short enough that a
  /// stalled transfer does not hold the pass open indefinitely.
  static const Duration transferTimeout = Duration(minutes: 15);

  fb.FirebaseAuth get _authInstance => _auth ?? fb.FirebaseAuth.instance;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  FirebaseStorage get _files => _storage ?? FirebaseStorage.instance;

  /// The account backups belong to, or null when there is nothing durable to
  /// belong to.
  ///
  /// An anonymous uid is real but disposable: it does not survive a reinstall or
  /// move to a second device, so backing up to it would promise a restore that
  /// cannot happen. Refusing here is better than discovering it on a new phone.
  String? get _uid {
    if (!_isFirebaseAvailable) return null;
    final fb.User? user = _authInstance.currentUser;
    if (user == null || user.isAnonymous) return null;
    return user.uid;
  }

  @override
  bool get isConfigured => _uid != null;

  // ---------------------------------------------------------------------------
  // Manifest
  // ---------------------------------------------------------------------------

  @override
  Future<Result<List<BackupItem>>> manifest() => guardAsync<List<BackupItem>>(
    () async {
      final QuerySnapshot<Map<String, dynamic>> snapshot = await _backups()
          .get();

      return <BackupItem>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs)
          if (itemFromJson(doc.id, doc.data()) case final BackupItem item) item,
      ];
    },
  );

  @override
  Future<Result<BackupQuota>> quota() async {
    final Result<List<BackupItem>> result = await manifest();
    return result.map(
      (List<BackupItem> items) => BackupQuota(
        // Counted from what the account has actually stored rather than asked of
        // Storage, which exposes no usage API to a client. Only items whose
        // bytes landed are counted, so a half-finished upload does not inflate
        // the figure the user is shown.
        usedBytes: items
            .where((BackupItem i) => i.hasBytes)
            .fold(0, (int sum, BackupItem i) => sum + i.sizeBytes),
        itemCount: items.where((BackupItem i) => i.hasBytes).length,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Transfer
  // ---------------------------------------------------------------------------

  @override
  Future<Result<BackupItem>> upload(
    LibraryFile file, {
    required String contentHash,
    BackupMetadata metadata = const BackupMetadata(),
    JobProgressCallback? onProgress,
  }) => guardAsync<BackupItem>(() async {
    final String uid = _requireUid();

    if (contentHash.trim().isEmpty) {
      throw const ValidationFailure(
        message:
            'That document could not be fingerprinted, so it cannot be '
            'backed up without risking a duplicate.',
        code: 'backup_no_hash',
      );
    }

    final File source = file.file;
    if (!source.existsSync()) {
      throw const StorageFailure(
        message: 'That document is no longer on this device.',
        code: 'backup_missing_source',
      );
    }

    final String objectPath = storagePathFor(uid, contentHash);
    final Reference reference = _files.ref(objectPath);

    final UploadTask task = reference.putFile(
      source,
      SettableMetadata(
        contentType: 'application/pdf',
        // Carried on the object as well as in Firestore. If the Firestore row is
        // ever lost, the bytes still say what they were called.
        customMetadata: <String, String>{
          'fileName': file.fileName,
          'contentHash': contentHash,
        },
      ),
    );

    await _track(
      task,
      onProgress: onProgress,
      label: 'Backing up ${file.displayName}',
      fallbackTotal: file.sizeBytes,
    );

    final DateTime uploadedAt = DateTime.now();
    final BackupItem item = BackupItem(
      contentHash: contentHash,
      fileName: file.fileName,
      sizeBytes: file.sizeBytes,
      uploadedAt: uploadedAt,
      pageCount: file.pageCount,
      metadata: metadata,
      storagePath: objectPath,
      uploadedFromDevice: deviceLabel,
    );

    // Only now, with the bytes safely up.
    await _backups().doc(contentHash).set(jsonFor(item));

    return item;
  });

  @override
  Future<Result<File>> download(
    BackupItem item,
    File target, {
    JobProgressCallback? onProgress,
  }) async {
    final Result<File> result = await guardAsync<File>(() async {
      _requireUid();

      if (!item.hasBytes) {
        throw const ValidationFailure(
          message:
              'That document was listed but its contents never finished '
              'uploading, so there is nothing to restore.',
          code: 'backup_no_bytes',
        );
      }

      target.parent.createSync(recursive: true);

      final DownloadTask task = _files
          .ref(item.storagePath!)
          .writeToFile(target);

      await _track(
        task,
        onProgress: onProgress,
        label: 'Restoring ${item.fileName}',
        fallbackTotal: item.sizeBytes,
      );

      if (!target.existsSync() || target.lengthSync() == 0) {
        throw const StorageFailure(
          message: 'The restored file arrived empty.',
          code: 'backup_empty_download',
        );
      }

      return target;
    });

    // A partial file must never be left for the library to catalogue as a real
    // document. Same rule the Drive client holds to, for the same reason.
    if (result.isFailure) _deleteQuietly(target);

    return result;
  }

  @override
  Future<Result<void>> writeMetadata(
    String contentHash,
    BackupMetadata metadata,
  ) => guardAsync<void>(() async {
    _requireUid();
    // A merge rather than a set: this writes the three fields that can differ
    // between devices and must not touch the row's identity, size or storage
    // path, which belong to whichever device uploaded the bytes.
    await _backups()
        .doc(contentHash)
        .set(metadataJsonFor(metadata), SetOptions(merge: true));
  });

  // ---------------------------------------------------------------------------
  // Removal
  // ---------------------------------------------------------------------------

  @override
  Future<Result<void>> remove(String contentHash) => guardAsync<void>(() async {
    final String uid = _requireUid();

    // Bytes first. A row without an object is a document reported as not backed
    // up, which is true; an object without a row is a file nothing can ever
    // find or delete, which is a leak the user pays for.
    await _deleteObject(storagePathFor(uid, contentHash));
    await _backups().doc(contentHash).delete();
  });

  @override
  Future<Result<void>> removeAll() => guardAsync<void>(() async {
    final String uid = _requireUid();

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _backups().get();
    if (snapshot.docs.isEmpty) return;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      await _deleteObject(storagePathFor(uid, doc.id));
    }

    // Batched: five hundred deletes in one round trip rather than five hundred
    // round trips, and the whole thing either lands or does not.
    WriteBatch batch = _db.batch();
    int queued = 0;
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      batch.delete(doc.reference);
      queued++;
      // Firestore's hard limit on one batch.
      if (queued == 500) {
        await batch.commit();
        batch = _db.batch();
        queued = 0;
      }
    }
    if (queued > 0) await batch.commit();
  });

  // ---------------------------------------------------------------------------
  // Serialisation
  // ---------------------------------------------------------------------------

  /// Storage object path for one document.
  static String storagePathFor(String uid, String contentHash) =>
      '$storagePrefix/$uid/library/$contentHash.pdf';

  /// What goes into a Firestore row.
  ///
  /// Timestamps are written as epoch milliseconds rather than as a `Timestamp`
  /// or a `serverTimestamp()` sentinel. The sentinel reads back as null on the
  /// device that wrote it until the server echoes, which would make a just-
  /// completed backup look unfinished; and a plain integer needs no vendor type
  /// above this file.
  static Map<String, dynamic> jsonFor(BackupItem item) => <String, dynamic>{
    'fileName': item.fileName,
    'sizeBytes': item.sizeBytes,
    'uploadedAt': item.uploadedAt.toUtc().millisecondsSinceEpoch,
    if (item.pageCount != null) 'pageCount': item.pageCount,
    'storagePath': item.storagePath,
    if (item.uploadedFromDevice != null)
      'uploadedFromDevice': item.uploadedFromDevice,
    ...metadataJsonFor(item.metadata),
  };

  static Map<String, dynamic> metadataJsonFor(BackupMetadata metadata) =>
      <String, dynamic>{
        'isFavourite': metadata.isFavourite,
        'tags': metadata.tags,
        'lastReadPage': metadata.lastReadPage,
      };

  /// Reads one Firestore row, or null when it is not usable.
  ///
  /// Public and static so the shape can be tested without Firebase — the same
  /// seam `GoogleDriveClient.listingFrom` and `ConversionApiClient.jobFromJson`
  /// provide, and it matters here for a sharper reason: a row written by a
  /// future version of the app, or half-written by an interrupted upload, must
  /// degrade to "not restorable" rather than throw and take the whole manifest
  /// with it.
  static BackupItem? itemFromJson(String id, Map<String, dynamic> json) {
    if (id.trim().isEmpty) return null;

    final Object? storagePath = json['storagePath'];
    final Object? uploadedAt = json['uploadedAt'];

    return BackupItem(
      contentHash: id,
      fileName: _stringFrom(json['fileName']) ?? 'Document.pdf',
      sizeBytes: _intFrom(json['sizeBytes']) ?? 0,
      uploadedAt: uploadedAt is int
          ? DateTime.fromMillisecondsSinceEpoch(
              uploadedAt,
              isUtc: true,
            ).toLocal()
          // Epoch zero rather than "now": a row with no timestamp sorts to the
          // bottom of a "recently backed up" list instead of the top, which is
          // the honest place for a fact nobody recorded.
          : DateTime.fromMillisecondsSinceEpoch(0),
      pageCount: _intFrom(json['pageCount']),
      metadata: metadataFromJson(json),
      storagePath: storagePath is String && storagePath.isNotEmpty
          ? storagePath
          : null,
      uploadedFromDevice: _stringFrom(json['uploadedFromDevice']),
    );
  }

  static BackupMetadata metadataFromJson(Map<String, dynamic> json) {
    final Object? tags = json['tags'];
    return BackupMetadata(
      isFavourite: json['isFavourite'] == true,
      tags: <String>[
        if (tags is List<dynamic>)
          for (final Object? tag in tags)
            if (tag is String && tag.trim().isNotEmpty) tag.trim(),
      ],
      lastReadPage: _intFrom(json['lastReadPage']) ?? 0,
    );
  }

  /// Where a restore list says a document came from.
  ///
  /// The platform, not the device. A model name would be more informative and is
  /// also a stable-enough fingerprint to correlate a person's devices, which is
  /// more than a "where did this come from" label is worth.
  static String get deviceLabel {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iPhone or iPad';
    if (Platform.isMacOS) return 'Mac';
    return Platform.operatingSystem;
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> _backups() => _db
      .collection(usersCollection)
      .doc(_requireUid())
      .collection(backupsCollection);

  String _requireUid() {
    final String? uid = _uid;
    if (uid != null) return uid;

    throw const AuthFailure(
      message:
          'Backup needs an account that survives a reinstall. Sign in with '
          'Google, Apple or an email address to use it.',
      code: 'backup_no_durable_account',
    );
  }

  /// Awaits [task], reporting progress, and turns a stall into a failure.
  ///
  /// Both Firebase task types stream snapshots and complete as futures, so one
  /// implementation covers upload and download. The subscription is cancelled in
  /// a `finally`, because a task that fails mid-transfer would otherwise leave a
  /// listener attached to a stream nobody reads.
  Future<void> _track(
    Task task, {
    required JobProgressCallback? onProgress,
    required String label,
    required int fallbackTotal,
  }) async {
    StreamSubscription<TaskSnapshot>? subscription;
    try {
      if (onProgress != null) {
        subscription = task.snapshotEvents.listen(
          (TaskSnapshot snapshot) {
            final int total = snapshot.totalBytes > 0
                ? snapshot.totalBytes
                : fallbackTotal;
            onProgress(
              JobProgress(
                fraction: total > 0
                    ? (snapshot.bytesTransferred / total).clamp(0.0, 1.0)
                    : -1,
                label: label,
              ),
            );
          },
          // The failure surfaces from awaiting the task itself; an unhandled
          // error on the stream would otherwise escape to the zone handler and
          // be reported twice.
          onError: (Object _) {},
        );
      }

      await task.timeout(
        transferTimeout,
        onTimeout: () async {
          await task.cancel();
          throw const NetworkFailure(
            message:
                'That transfer stalled and was stopped. Check your connection '
                'and try again.',
            code: 'backup_timeout',
          );
        },
      );
    } finally {
      await subscription?.cancel();
    }
  }

  Future<void> _deleteObject(String path) async {
    try {
      await _files.ref(path).delete();
    } on FirebaseException catch (error) {
      // `object-not-found` is the ordinary outcome for a row whose upload never
      // finished. Anything else is worth knowing about but not worth failing a
      // deletion the user asked for.
      if (error.code != 'object-not-found') {
        AppLogger.warn('Could not delete backup object $path: ${error.code}');
      }
    }
  }

  static void _deleteQuietly(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // A leftover scratch file is a smaller problem than masking the failure
      // that produced it.
    }
  }

  static String? _stringFrom(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static int? _intFrom(Object? value) => switch (value) {
    final int n => n,
    final num n => n.toInt(),
    final String s => int.tryParse(s),
    _ => null,
  };
}
