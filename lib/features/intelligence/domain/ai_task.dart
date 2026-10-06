import 'package:flutter/foundation.dart';

/// How a task's answer comes back, and why the two cannot be combined.
///
/// This is not an implementation detail leaking upwards — it is a real
/// constraint the user can feel, so the screens name it. A cited answer is
/// prose with spans of it attributed to places in the document; a structured
/// answer is JSON validated against a schema. **A request cannot ask for both.**
/// Citations attach to positions in free text, and a schema-constrained response
/// has no free text to attach them to.
///
/// So the split is per tool rather than per request: Chat and Summarise cite,
/// because "where did that come from" is the question users actually have about
/// them. Tables and Flashcards are structured, because a CSV with a missing
/// column or a card with no answer is not a partial success — it is unusable.
enum AiResponseShape {
  /// Prose, with spans attributed to page ranges.
  cited,

  /// JSON validated against a schema before it is shown.
  structured,
}

/// The five tools that go through the AI gateway.
///
/// One descriptor per tool, in the same spirit as `OfficeConversion`: the four
/// things that differ between them — what the endpoint is called, what the
/// answer looks like, what it is for, and what it costs the user to be wrong —
/// live here rather than in four near-identical screens.
enum AiTask {
  chat(
    toolId: 'ai-chat',
    endpoint: 'chat',
    label: 'Chat with PDF',
    shape: AiResponseShape.cited,
    isConversational: true,
    detail:
        'Ask questions about the document and get answers with the passages '
        'they came from. Tap a citation to jump to that page.',
    limitation:
        'Answers are grounded in this document and nothing else. If the '
        'document does not say, the answer should be that it does not say — '
        'not a plausible guess from general knowledge.',
  ),

  summarise(
    toolId: 'ai-summarise',
    endpoint: 'summarise',
    label: 'Summarise',
    shape: AiResponseShape.cited,
    detail:
        'The key points of a long document, each attributed to the pages it '
        'came from.',
    limitation:
        'A summary is a lossy rewrite by definition. Every point carries its '
        'source pages so the original is one tap away — read those before '
        'acting on anything that matters.',
  ),

  translate(
    toolId: 'ai-translate',
    endpoint: 'translate',
    label: 'Translate',
    shape: AiResponseShape.cited,
    detail: 'The document rendered in another language.',
    limitation:
        'This translates the words, not the document. You get readable text, '
        'not a PDF that looks like the original with different words in it — '
        'layout, tables and figures do not survive.',
  ),

  study(
    toolId: 'ai-study',
    endpoint: 'study',
    label: 'Quiz & Flashcards',
    shape: AiResponseShape.structured,
    detail: 'Questions and flashcards generated from the document.',
    limitation:
        'Generated from what the document says, which is not the same as what '
        'is true or what an examiner will ask. Useful for recall practice; not '
        'a syllabus.',
  ),

  tables(
    toolId: 'ai-tables',
    endpoint: 'tables',
    label: 'Extract Tables',
    shape: AiResponseShape.structured,
    detail: 'Tables recovered from the document as CSV.',
    limitation:
        'A PDF table is lines and positioned text, not a table — recovering '
        'the grid is inference. Merged cells, multi-line rows and tables split '
        'across a page break are where it goes wrong, so check the output '
        'against the page before you build on it.',
  );

  const AiTask({
    required this.toolId,
    required this.endpoint,
    required this.label,
    required this.shape,
    required this.detail,
    required this.limitation,
    this.isConversational = false,
  });

  /// The `PdfToolCatalog` id this task backs.
  final String toolId;

  /// Path segment under the gateway's base URL.
  final String endpoint;

  final String label;

  final AiResponseShape shape;

  /// One line describing what the tool produces.
  final String detail;

  /// The honest limit, shown before the tool runs rather than after. Every one
  /// of these is a thing the output cannot do, stated in the terms that decide
  /// whether someone should rely on it.
  final String limitation;

  /// True for the tool that holds a conversation rather than answering once.
  /// Only chat streams token by token; the rest produce one document-length
  /// answer where a half-written result would be worse than a wait.
  final bool isConversational;

  bool get isCited => shape == AiResponseShape.cited;

  bool get isStructured => shape == AiResponseShape.structured;

  /// Whether the output is a file the result sheet hands to the OS rather than
  /// text shown in the app.
  bool get producesFile => this == AiTask.tables;

  static AiTask? forToolId(String toolId) {
    for (final AiTask task in AiTask.values) {
      if (task.toolId == toolId) return task;
    }
    return null;
  }
}

/// The languages Translate offers.
///
/// A closed list rather than a free-text field. A text box invites "Old English"
/// and "pirate", and the honest answer to those is a refusal the user would read
/// as a bug. These are the languages the app can also *display* — the reader
/// renders them, and offering a translation into a script the app cannot show
/// would be producing an unreadable file.
enum TranslationLanguage {
  spanish('Spanish', 'es'),
  french('French', 'fr'),
  german('German', 'de'),
  italian('Italian', 'it'),
  portuguese('Portuguese', 'pt'),
  dutch('Dutch', 'nl'),
  polish('Polish', 'pl'),
  english('English', 'en');

  const TranslationLanguage(this.label, this.code);

  final String label;

  /// ISO 639-1, sent to the gateway.
  final String code;
}

/// How long a summary should be.
enum SummaryLength {
  brief('Brief', 'A paragraph — the single thing the document is for'),
  standard('Key points', 'A handful of points, each with its source pages'),
  detailed('Detailed', 'Section by section, for a document you must not skim');

  const SummaryLength(this.label, this.detail);

  final String label;
  final String detail;
}

/// What a run of one non-conversational task was asked for.
///
/// One object rather than a parameter per task so the repository takes a single
/// request and the screens differ only in which fields they set.
@immutable
class AiTaskRequest {
  const AiTaskRequest({
    required this.task,
    this.summaryLength = SummaryLength.standard,
    this.language = TranslationLanguage.spanish,
    this.cardCount = 20,
  });

  final AiTask task;
  final SummaryLength summaryLength;
  final TranslationLanguage language;

  /// How many questions or flashcards to generate.
  final int cardCount;

  /// The options this task actually uses, as the gateway receives them.
  ///
  /// Deliberately omits the fields a task ignores. Sending `language` on a
  /// summarise request would be harmless but misleading in a service log, and
  /// the log is where somebody eventually debugs this.
  Map<String, String> get options => switch (task) {
    AiTask.summarise => <String, String>{'length': summaryLength.name},
    AiTask.translate => <String, String>{'language': language.code},
    AiTask.study => <String, String>{'count': '$cardCount'},
    AiTask.tables || AiTask.chat => const <String, String>{},
  };
}
