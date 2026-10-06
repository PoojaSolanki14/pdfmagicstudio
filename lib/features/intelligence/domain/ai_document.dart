import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import 'ai_conversation.dart';

/// A document the gateway is holding, ready to be asked about.
///
/// **Upload once, ask many — and that shapes the whole protocol.** The obvious
/// design sends the document with every question. It works, and it is wrong
/// twice over: the user pays to re-upload a 4 MB report on every follow-up, and
/// the service pays to re-read it. A gateway that keeps the document under a
/// stable handle can serve the second question against a warm prompt cache for a
/// fraction of the first, which is exactly the shape of "chat with a PDF" — one
/// large fixed context, many small varying questions.
///
/// So a handle is obtained once and every turn refers to it. The cost of that
/// choice is the expiry below: a handle does not live forever, and a
/// conversation resumed the next morning has to re-prepare the document. The
/// screen says so rather than failing on the user's next question.
///
/// **Identity is the content hash**, the same rule Phase 9's backup uses. Two
/// copies of one report under different names are one document, so re-opening a
/// file the gateway already holds costs nothing.
@immutable
class AiDocument extends Equatable {
  const AiDocument({
    required this.handle,
    required this.contentHash,
    required this.fileName,
    required this.pageCount,
    required this.characterCount,
    this.expiresAt,
  });

  /// Gateway-assigned identifier for the prepared document.
  final String handle;

  /// `FileSystemService.quickHash` of the source file.
  final String contentHash;

  final String fileName;
  final int pageCount;

  /// Characters of extracted text — **not** tokens.
  ///
  /// The app deliberately does not estimate tokens. Every client-side estimator
  /// is a different tokeniser than the model's, so an estimate is wrong by an
  /// unknown margin in an unknown direction, and a wrong estimate that *blocks*
  /// a request is worse than no estimate. The service decides what it can take;
  /// this figure exists to catch the obviously hopeless before an upload, and to
  /// show the user how much text was actually found.
  final int characterCount;

  /// When the gateway stops holding it. Null means the gateway did not say.
  final DateTime? expiresAt;

  bool get isExpired {
    final DateTime? expiry = expiresAt;
    return expiry != null && DateTime.now().isAfter(expiry);
  }

  /// True where the document yielded so little text that answering questions
  /// about it would be answering questions about nothing.
  ///
  /// Almost always a scan: a photographed page holds a picture of words and no
  /// words. The screen names OCR rather than letting the model be asked about an
  /// empty document and invent an answer.
  bool get isEffectivelyEmpty => characterCount < minimumUsefulCharacters;

  /// Roughly a paragraph. Below this there is nothing to ground an answer in.
  static const int minimumUsefulCharacters = 200;

  /// A rough pre-flight ceiling, not a token count.
  ///
  /// Sized well above any document this app can realistically produce, so it
  /// catches a pathological input before a long upload rather than second-
  /// guessing the service. A document under this may still be refused with a
  /// 413, and that answer is the authoritative one.
  static const int maximumCharacters = 4 * 1000 * 1000;

  bool get isTooLarge => characterCount > maximumCharacters;

  @override
  List<Object?> get props => <Object?>[
    handle,
    contentHash,
    fileName,
    pageCount,
    characterCount,
    expiresAt,
  ];
}

/// A piece of a streamed answer.
///
/// Sealed so the controller's handling is exhaustive: a stream event the UI
/// silently ignores is how a refusal ends up looking like an answer that stopped
/// early.
sealed class AiChunk {
  const AiChunk();
}

/// More text for the answer in progress.
final class AiTextChunk extends AiChunk {
  const AiTextChunk(this.text);

  final String text;
}

/// The answer's citations, which arrive once the spans they annotate are
/// complete rather than token by token.
final class AiCitationsChunk extends AiChunk {
  const AiCitationsChunk(this.citations);

  final List<AiCitation> citations;
}

/// The model declined. Terminal, and not a failure — see
/// `AiMessage.refusalReason`.
final class AiRefusalChunk extends AiChunk {
  const AiRefusalChunk(this.reason);

  final String reason;
}

/// The answer finished normally.
final class AiDoneChunk extends AiChunk {
  const AiDoneChunk();
}
