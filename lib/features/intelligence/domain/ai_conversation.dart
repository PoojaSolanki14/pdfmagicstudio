import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/failure.dart';

/// A passage of the answer attributed to somewhere in the document.
///
/// **Page numbers are the whole point.** A citation that only quoted the source
/// text would be a footnote; one that carries a page range is a destination, and
/// this app already has a reader to send the user to. That is the difference
/// between "chat with a PDF" here and in a chat app: the answer stays one tap
/// from the page it came from, so a user can check it rather than trust it.
///
/// Pages are **1-indexed**, as printed on the page and as the gateway reports
/// them; the viewer takes a 0-indexed position, and [pageIndex] does that one
/// conversion in one place rather than at every call site.
@immutable
class AiCitation extends Equatable {
  const AiCitation({
    required this.quotedText,
    required this.startPage,
    required this.endPage,
  });

  /// The text in the document the answer drew on, as the document words it.
  final String quotedText;

  /// 1-indexed, inclusive.
  final int startPage;
  final int endPage;

  /// 0-indexed first page, for `AppRoutes.viewerPath`.
  int get pageIndex => (startPage - 1).clamp(0, 1 << 30);

  bool get spansPages => endPage > startPage;

  /// The chip's label: `p. 12` or `pp. 12–14`.
  String get label => spansPages ? 'pp. $startPage–$endPage' : 'p. $startPage';

  /// Reads one citation, or null when it does not carry a usable location.
  ///
  /// A citation with no page is dropped rather than shown with the number
  /// guessed or omitted: a chip that goes nowhere is worse than no chip, because
  /// the user only discovers it is broken after tapping.
  static AiCitation? fromJson(Map<String, dynamic> json) {
    final int? start = _intFrom(
      json['start_page_number'] ?? json['startPage'] ?? json['page'],
    );
    if (start == null || start < 1) return null;

    final int end =
        _intFrom(json['end_page_number'] ?? json['endPage']) ?? start;

    return AiCitation(
      quotedText: (json['cited_text'] ?? json['text'] ?? '') is String
          ? ((json['cited_text'] ?? json['text'] ?? '') as String).trim()
          : '',
      startPage: start,
      endPage: end < start ? start : end,
    );
  }

  static int? _intFrom(Object? value) => switch (value) {
    final int n => n,
    final num n => n.toInt(),
    final String s => int.tryParse(s),
    _ => null,
  };

  @override
  List<Object?> get props => <Object?>[quotedText, startPage, endPage];
}

/// Who said it.
enum AiRole { user, assistant }

/// One turn.
@immutable
class AiMessage extends Equatable {
  const AiMessage({
    required this.role,
    required this.text,
    this.citations = const <AiCitation>[],
    this.isStreaming = false,
    this.failure,
    this.refusalReason,
  });

  const AiMessage.user(this.text)
    : role = AiRole.user,
      citations = const <AiCitation>[],
      isStreaming = false,
      failure = null,
      refusalReason = null;

  final AiRole role;
  final String text;

  /// Empty until the answer finishes — citations arrive with their page
  /// locations only once the span they annotate is complete.
  final List<AiCitation> citations;

  /// True while tokens are still arriving for this message.
  final bool isStreaming;

  /// Set when the turn failed. The half-written text is kept alongside it so the
  /// user can see how far it got rather than watching it vanish.
  final Failure? failure;

  /// Set when the model declined rather than failed.
  ///
  /// A distinct state from [failure] on purpose: a refusal is a decision, not a
  /// malfunction, and "try again" is the wrong advice for it. The screen says
  /// what was declined and does not offer a retry button.
  final String? refusalReason;

  bool get isUser => role == AiRole.user;

  bool get wasRefused => refusalReason != null;

  bool get hasFailed => failure != null;

  /// True for an assistant turn with nothing in it — a stream that produced no
  /// tokens before it ended.
  bool get isEmpty => text.trim().isEmpty && !isStreaming;

  AiMessage copyWith({
    String? text,
    List<AiCitation>? citations,
    bool? isStreaming,
    Failure? failure,
    String? refusalReason,
  }) => AiMessage(
    role: role,
    text: text ?? this.text,
    citations: citations ?? this.citations,
    isStreaming: isStreaming ?? this.isStreaming,
    failure: failure ?? this.failure,
    refusalReason: refusalReason ?? this.refusalReason,
  );

  /// Appends a streamed chunk.
  AiMessage appending(String chunk) =>
      copyWith(text: text + chunk, isStreaming: true);

  @override
  List<Object?> get props => <Object?>[
    role,
    text,
    citations,
    isStreaming,
    failure,
    refusalReason,
  ];
}

/// The whole state of a chat session against one document.
@immutable
class AiConversation extends Equatable {
  const AiConversation({
    this.messages = const <AiMessage>[],
    this.isAwaitingReply = false,
    this.failure,
  });

  static const AiConversation empty = AiConversation();

  final List<AiMessage> messages;

  /// True from sending a question until the first token of the answer arrives.
  /// Distinct from a message's own `isStreaming`, which starts once text is
  /// actually coming — the gap between them is where the "thinking" indicator
  /// belongs, and it can be several seconds on a long document.
  final bool isAwaitingReply;

  /// A failure that prevented a turn from starting at all, as opposed to one
  /// that interrupted an answer (which lives on the message).
  final Failure? failure;

  bool get isEmpty => messages.isEmpty;

  bool get isBusy =>
      isAwaitingReply || messages.any((AiMessage m) => m.isStreaming);

  AiMessage? get last => messages.isEmpty ? null : messages.last;

  AiConversation copyWith({
    List<AiMessage>? messages,
    bool? isAwaitingReply,
    Failure? failure,
    bool clearFailure = false,
  }) => AiConversation(
    messages: messages ?? this.messages,
    isAwaitingReply: isAwaitingReply ?? this.isAwaitingReply,
    failure: clearFailure ? null : (failure ?? this.failure),
  );

  AiConversation withAppended(AiMessage message) =>
      copyWith(messages: <AiMessage>[...messages, message]);

  /// Replaces the final message, which is how a streaming answer grows.
  AiConversation withLastReplaced(AiMessage message) {
    if (messages.isEmpty) return withAppended(message);
    return copyWith(
      messages: <AiMessage>[...messages.take(messages.length - 1), message],
    );
  }

  @override
  List<Object?> get props => <Object?>[messages, isAwaitingReply, failure];
}
