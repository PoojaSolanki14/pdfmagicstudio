import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Broad grouping used by the Tools tab and the home dashboard sections.
enum ToolCategory {
  organise(
    'Organise',
    AppColors.toolOrganise,
    Icons.dashboard_customize_rounded,
  ),
  convert('Convert', AppColors.toolConvert, Icons.swap_horiz_rounded),
  optimise('Optimise', AppColors.toolOptimise, Icons.compress_rounded),
  edit('Edit & Sign', AppColors.toolEdit, Icons.draw_rounded),
  security('Protect', AppColors.toolSecurity, Icons.shield_rounded),
  capture('Scan & OCR', AppColors.toolScan, Icons.document_scanner_rounded),
  intelligence('AI Tools', AppColors.toolAi, Icons.auto_awesome_rounded),
  cloud('Cloud', AppColors.toolCloud, Icons.cloud_rounded);

  const ToolCategory(this.label, this.accent, this.icon);

  final String label;
  final Color accent;
  final IconData icon;
}

/// What a tool consumes, which decides which picker the host route opens.
enum ToolInput {
  /// Exactly one PDF.
  singlePdf,

  /// Two or more PDFs.
  multiplePdf,

  /// One or more images.
  images,

  /// An Office or text document.
  document,

  /// Nothing — the tool starts from the camera or from scratch.
  none,
}

/// Immutable description of one tool.
///
/// The catalog is the single source of truth: the home grid, the Tools tab,
/// search, analytics event names and the `/tool/:toolId` route all read from
/// it, so adding a tool is a one-entry change rather than a five-file change.
@immutable
class PdfTool {
  const PdfTool({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
    required this.category,
    required this.input,
    required this.availableFromPhase,
    this.isPremium = false,
    this.requiresNetwork = false,
    this.searchTerms = const <String>[],
  });

  /// Stable identifier. Used in routes, analytics and persisted "most used"
  /// counters — never rename one after release.
  final String id;

  final String label;

  /// One line, shown under the label in list layouts. Sentence case, no period.
  final String description;

  final IconData icon;
  final ToolCategory category;
  final ToolInput input;

  /// The build phase that ships this tool's implementation. Until then the host
  /// route renders the "in development" state rather than a broken screen.
  final int availableFromPhase;

  final bool isPremium;

  /// True when the tool cannot run fully on-device.
  final bool requiresNetwork;

  /// Extra keywords matched by tool search ("docx" should find PDF → Word).
  final List<String> searchTerms;

  Color get accent => category.accent;

  /// Everything a search query is matched against.
  String get searchIndex =>
      '$label $description ${category.label} ${searchTerms.join(' ')}'
          .toLowerCase();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PdfTool && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// The complete tool inventory of PDF Magic Studio.
abstract final class PdfToolCatalog {
  static const List<PdfTool> all = <PdfTool>[
    // ---------------------------------------------------------------- organise
    PdfTool(
      id: 'merge',
      label: 'Merge PDF',
      description: 'Combine several PDFs into one, in any order',
      icon: Icons.merge_rounded,
      category: ToolCategory.organise,
      input: ToolInput.multiplePdf,
      availableFromPhase: 3,
      searchTerms: <String>['combine', 'join', 'append'],
    ),
    PdfTool(
      id: 'split',
      label: 'Split PDF',
      description: 'Break one PDF into several by range or interval',
      icon: Icons.call_split_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 3,
      searchTerms: <String>['divide', 'separate', 'range'],
    ),
    PdfTool(
      id: 'organise-pages',
      label: 'Organise Pages',
      description: 'Reorder, rotate, duplicate and delete pages visually',
      icon: Icons.grid_view_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 3,
      searchTerms: <String>['rearrange', 'sort', 'move', 'reorder'],
    ),
    PdfTool(
      id: 'delete-pages',
      label: 'Delete Pages',
      description: 'Remove the pages you no longer need',
      icon: Icons.delete_sweep_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 3,
      searchTerms: <String>['remove', 'erase'],
    ),
    PdfTool(
      id: 'extract-pages',
      label: 'Extract Pages',
      description: 'Save a selection of pages as a new document',
      icon: Icons.content_cut_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 3,
      searchTerms: <String>['copy pages', 'subset'],
    ),
    PdfTool(
      id: 'rotate',
      label: 'Rotate PDF',
      description: 'Turn pages 90, 180 or 270 degrees',
      icon: Icons.rotate_90_degrees_cw_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 3,
      searchTerms: <String>['turn', 'landscape', 'portrait'],
    ),
    PdfTool(
      id: 'crop',
      label: 'Crop Pages',
      description: 'Trim margins to a custom rectangle',
      icon: Icons.crop_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 3,
      searchTerms: <String>['trim', 'margins'],
    ),
    PdfTool(
      id: 'page-numbers',
      label: 'Page Numbers',
      description: 'Stamp numbering in any position and format',
      icon: Icons.format_list_numbered_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      searchTerms: <String>['numbering', 'roman', 'folio'],
    ),
    PdfTool(
      id: 'header-footer',
      label: 'Header & Footer',
      description: 'Add running text, dates or page counts',
      icon: Icons.vertical_align_top_rounded,
      category: ToolCategory.organise,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
    ),

    // ----------------------------------------------------------------- convert
    PdfTool(
      id: 'image-to-pdf',
      label: 'Image to PDF',
      description: 'Turn photos into a single, page-sized document',
      icon: Icons.image_rounded,
      category: ToolCategory.convert,
      input: ToolInput.images,
      availableFromPhase: 8,
      searchTerms: <String>['jpg', 'png', 'photo', 'heic', 'picture'],
    ),
    PdfTool(
      id: 'pdf-to-image',
      label: 'PDF to Image',
      description: 'Export every page as a JPG or PNG',
      icon: Icons.photo_library_rounded,
      category: ToolCategory.convert,
      input: ToolInput.singlePdf,
      availableFromPhase: 8,
      searchTerms: <String>['jpg', 'png', 'render', 'export'],
    ),
    PdfTool(
      id: 'pdf-to-text',
      label: 'PDF to Text',
      description: 'Pull the raw text out of a document',
      icon: Icons.text_snippet_rounded,
      category: ToolCategory.convert,
      input: ToolInput.singlePdf,
      availableFromPhase: 8,
      searchTerms: <String>['txt', 'plain text', 'extract text'],
    ),
    PdfTool(
      id: 'text-to-pdf',
      label: 'Text to PDF',
      description: 'Typeset a TXT, RTF or HTML file as a PDF',
      icon: Icons.description_rounded,
      category: ToolCategory.convert,
      input: ToolInput.document,
      availableFromPhase: 8,
      searchTerms: <String>['txt', 'html', 'rtf'],
    ),
    PdfTool(
      id: 'pdf-to-word',
      label: 'PDF to Word',
      description: 'Convert to an editable DOCX with layout retained',
      icon: Icons.article_rounded,
      category: ToolCategory.convert,
      input: ToolInput.singlePdf,
      availableFromPhase: 8,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['docx', 'doc', 'microsoft word', 'editable'],
    ),
    PdfTool(
      id: 'pdf-to-excel',
      label: 'PDF to Excel',
      description: 'Recover tables into a spreadsheet',
      icon: Icons.table_chart_rounded,
      category: ToolCategory.convert,
      input: ToolInput.singlePdf,
      availableFromPhase: 8,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['xlsx', 'xls', 'spreadsheet', 'table'],
    ),
    PdfTool(
      id: 'pdf-to-powerpoint',
      label: 'PDF to PowerPoint',
      description: 'Rebuild slides from a presentation PDF',
      icon: Icons.slideshow_rounded,
      category: ToolCategory.convert,
      input: ToolInput.singlePdf,
      availableFromPhase: 8,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['pptx', 'ppt', 'slides', 'presentation'],
    ),
    PdfTool(
      id: 'office-to-pdf',
      label: 'Office to PDF',
      description: 'Convert Word, Excel or PowerPoint files',
      icon: Icons.upload_file_rounded,
      category: ToolCategory.convert,
      input: ToolInput.document,
      availableFromPhase: 8,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['docx', 'xlsx', 'pptx', 'word', 'excel'],
    ),

    // ---------------------------------------------------------------- optimise
    PdfTool(
      id: 'compress',
      label: 'Compress PDF',
      description: 'Shrink file size with a quality you choose',
      icon: Icons.compress_rounded,
      category: ToolCategory.optimise,
      input: ToolInput.singlePdf,
      availableFromPhase: 7,
      searchTerms: <String>['reduce', 'smaller', 'optimise', 'size'],
    ),
    PdfTool(
      id: 'repair',
      label: 'Repair PDF',
      description: 'Rebuild a damaged or unreadable document',
      icon: Icons.healing_rounded,
      category: ToolCategory.optimise,
      input: ToolInput.singlePdf,
      availableFromPhase: 7,
      searchTerms: <String>['fix', 'corrupt', 'broken'],
    ),
    PdfTool(
      id: 'metadata',
      label: 'Edit Metadata',
      description: 'Set title, author, subject and keywords',
      icon: Icons.info_rounded,
      category: ToolCategory.optimise,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      searchTerms: <String>['properties', 'author', 'title'],
    ),
    PdfTool(
      id: 'batch',
      label: 'Batch Process',
      description: 'Run one operation across many files at once',
      icon: Icons.layers_rounded,
      category: ToolCategory.optimise,
      input: ToolInput.multiplePdf,
      availableFromPhase: 7,
      isPremium: true,
      searchTerms: <String>['bulk', 'multiple', 'queue'],
    ),

    // -------------------------------------------------------------------- edit
    PdfTool(
      id: 'annotate',
      label: 'Annotate',
      description: 'Highlight, underline, draw and add notes',
      icon: Icons.edit_note_rounded,
      category: ToolCategory.edit,
      input: ToolInput.singlePdf,
      availableFromPhase: 5,
      searchTerms: <String>['highlight', 'comment', 'markup', 'note'],
    ),
    PdfTool(
      id: 'draw',
      label: 'Draw & Shapes',
      description: 'Freehand ink, arrows, rectangles and circles',
      icon: Icons.gesture_rounded,
      category: ToolCategory.edit,
      input: ToolInput.singlePdf,
      availableFromPhase: 5,
      searchTerms: <String>['pen', 'ink', 'arrow', 'shape'],
    ),
    PdfTool(
      id: 'add-text',
      label: 'Add Text',
      description: 'Place new text boxes anywhere on a page',
      icon: Icons.title_rounded,
      category: ToolCategory.edit,
      input: ToolInput.singlePdf,
      availableFromPhase: 5,
      searchTerms: <String>['typewriter', 'textbox', 'write'],
    ),
    PdfTool(
      id: 'sign',
      label: 'Sign PDF',
      description: 'Draw, scan or reuse a saved signature',
      icon: Icons.draw_rounded,
      category: ToolCategory.edit,
      input: ToolInput.singlePdf,
      availableFromPhase: 5,
      searchTerms: <String>['signature', 'esign', 'initials'],
    ),
    PdfTool(
      id: 'fill-forms',
      label: 'Fill Forms',
      description: 'Complete AcroForm fields and save',
      icon: Icons.checklist_rounded,
      category: ToolCategory.edit,
      input: ToolInput.singlePdf,
      availableFromPhase: 5,
      searchTerms: <String>['acroform', 'checkbox', 'field'],
    ),
    PdfTool(
      id: 'watermark',
      label: 'Watermark',
      description: 'Stamp text or an image across every page',
      icon: Icons.branding_watermark_rounded,
      category: ToolCategory.edit,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      searchTerms: <String>['stamp', 'draft', 'confidential', 'logo'],
    ),

    // ---------------------------------------------------------------- security
    PdfTool(
      id: 'protect',
      label: 'Protect PDF',
      description: 'Encrypt with AES and set a password',
      icon: Icons.lock_rounded,
      category: ToolCategory.security,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      searchTerms: <String>['password', 'encrypt', 'secure', 'aes'],
    ),
    PdfTool(
      id: 'unlock',
      label: 'Unlock PDF',
      description: 'Remove a password you already know',
      icon: Icons.lock_open_rounded,
      category: ToolCategory.security,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      searchTerms: <String>['decrypt', 'remove password'],
    ),
    PdfTool(
      id: 'permissions',
      label: 'Set Permissions',
      description: 'Control printing, copying and editing rights',
      icon: Icons.admin_panel_settings_rounded,
      category: ToolCategory.security,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      isPremium: true,
      searchTerms: <String>['restrict', 'owner password', 'drm'],
    ),
    PdfTool(
      id: 'redact',
      label: 'Redact',
      description: 'Permanently black out sensitive content',
      icon: Icons.visibility_off_rounded,
      category: ToolCategory.security,
      input: ToolInput.singlePdf,
      availableFromPhase: 6,
      isPremium: true,
      searchTerms: <String>['hide', 'censor', 'black out'],
    ),

    // ----------------------------------------------------------------- capture
    PdfTool(
      id: 'scan',
      label: 'Scan Document',
      description: 'Capture pages with auto edge detection',
      icon: Icons.document_scanner_rounded,
      category: ToolCategory.capture,
      input: ToolInput.none,
      availableFromPhase: 4,
      searchTerms: <String>['camera', 'photo scan', 'receipt', 'id card'],
    ),
    PdfTool(
      id: 'ocr',
      label: 'OCR',
      description: 'Make a scanned PDF searchable and selectable',
      icon: Icons.text_fields_rounded,
      category: ToolCategory.capture,
      input: ToolInput.singlePdf,
      availableFromPhase: 4,
      searchTerms: <String>['recognise text', 'searchable', 'scan to text'],
    ),
    PdfTool(
      id: 'extract-images',
      label: 'Extract Images',
      description: 'Pull every embedded image out of a PDF',
      icon: Icons.collections_rounded,
      category: ToolCategory.capture,
      input: ToolInput.singlePdf,
      availableFromPhase: 8,
      searchTerms: <String>['save images', 'pictures'],
    ),

    // ------------------------------------------------------------ intelligence
    PdfTool(
      id: 'ai-chat',
      label: 'Chat with PDF',
      description: 'Ask questions and get cited answers',
      icon: Icons.forum_rounded,
      category: ToolCategory.intelligence,
      input: ToolInput.singlePdf,
      availableFromPhase: 10,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['ask', 'question', 'assistant'],
    ),
    PdfTool(
      id: 'ai-summarise',
      label: 'Summarise',
      description: 'Get the key points of a long document',
      icon: Icons.summarize_rounded,
      category: ToolCategory.intelligence,
      input: ToolInput.singlePdf,
      availableFromPhase: 10,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['tldr', 'abstract', 'key points'],
    ),
    PdfTool(
      id: 'ai-translate',
      label: 'Translate',
      description: 'Render a document in another language',
      icon: Icons.translate_rounded,
      category: ToolCategory.intelligence,
      input: ToolInput.singlePdf,
      availableFromPhase: 10,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['language', 'localise'],
    ),
    PdfTool(
      id: 'ai-study',
      label: 'Quiz & Flashcards',
      description: 'Generate study material from any document',
      icon: Icons.school_rounded,
      category: ToolCategory.intelligence,
      input: ToolInput.singlePdf,
      availableFromPhase: 10,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['revision', 'notes', 'exam', 'flashcard'],
    ),
    PdfTool(
      id: 'ai-tables',
      label: 'Extract Tables',
      description: 'Recover structured tables as CSV',
      icon: Icons.grid_on_rounded,
      category: ToolCategory.intelligence,
      input: ToolInput.singlePdf,
      availableFromPhase: 10,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['csv', 'data', 'spreadsheet'],
    ),

    // ------------------------------------------------------------------- cloud
    PdfTool(
      id: 'cloud-import',
      label: 'Import from Cloud',
      description: 'Open files from Drive, Dropbox or OneDrive',
      icon: Icons.cloud_download_rounded,
      category: ToolCategory.cloud,
      input: ToolInput.none,
      availableFromPhase: 9,
      requiresNetwork: true,
      searchTerms: <String>['google drive', 'dropbox', 'onedrive', 'box'],
    ),
    PdfTool(
      id: 'cloud-backup',
      label: 'Cloud Backup',
      description: 'Keep your library synced across devices',
      icon: Icons.cloud_sync_rounded,
      category: ToolCategory.cloud,
      input: ToolInput.none,
      availableFromPhase: 9,
      isPremium: true,
      requiresNetwork: true,
      searchTerms: <String>['sync', 'backup', 'restore'],
    ),
  ];

  static final Map<String, PdfTool> _byId = <String, PdfTool>{
    for (final PdfTool tool in all) tool.id: tool,
  };

  /// Returns the tool with [id], or `null` when the id is unknown — which is
  /// how the router detects a stale deep link.
  static PdfTool? byId(String id) => _byId[id];

  static List<PdfTool> byCategory(ToolCategory category) =>
      all.where((PdfTool t) => t.category == category).toList(growable: false);

  /// Categories in display order, each with its tools.
  static Map<ToolCategory, List<PdfTool>> grouped() =>
      <ToolCategory, List<PdfTool>>{
        for (final ToolCategory category in ToolCategory.values)
          category: byCategory(category),
      };

  /// Tools shown in the home dashboard's quick-access row, in order.
  static List<PdfTool> get featured => <String>[
    'merge',
    'split',
    'compress',
    'scan',
    'protect',
    'sign',
    'image-to-pdf',
    'ocr',
  ].map((String id) => _byId[id]!).toList(growable: false);

  /// Free-text search across labels, descriptions and synonyms.
  static List<PdfTool> search(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((PdfTool t) => t.searchIndex.contains(q))
        .toList(growable: false);
  }
}
