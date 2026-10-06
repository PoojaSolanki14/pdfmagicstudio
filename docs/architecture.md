# Architecture — PDF Magic Studio

## Layering

```
Presentation      screens, widgets            (Flutter)
      ↓ watches
Controllers       Notifier / AsyncNotifier    (Riverpod)
      ↓ calls
Repositories      interface + implementation  (returns Result<T>)
      ↓ uses
Services          platform, PDF, network, DB
      ↓
Isar · file system · Firebase · isolates
```

**The rules that make this hold:**

1. **Nothing above the repository layer imports a vendor package.** Controllers
   never see `firebase_auth.User`, `Isar`, or `PdfDocument`. Repositories map
   those to domain types (`AppUser`, `LibraryFile`) at the boundary.
2. **Repositories never throw.** They return `Result<T>` — `Success` or
   `FailureResult`. Because `Result` is `sealed`, the compiler forces callers to
   handle the error branch. `guardAsync` in `core/error/error_mapper.dart` is
   the standard wrapper.
3. **Every exception becomes a `Failure`.** `ErrorMapper` is the one place that
   knows about `FirebaseException`, `IsarError`, `SocketException` and friends.
4. **Heavy work runs off the platform thread.** Any PDF operation on a file over
   `AppConstants.isolateThresholdBytes` goes through `IsolateRunner`.

## Directory map

```
lib/
├── main.dart                 entry point → bootstrap()
├── bootstrap.dart            start-up sequence, error handlers, DI overrides
├── app.dart                  MaterialApp.router, theme wiring, system chrome
│
├── core/
│   ├── config/               flavours, Firebase options, build-phase registry
│   ├── constants/            app constants, storage keys, the tool catalog
│   ├── error/                Failure hierarchy, Result, ErrorMapper
│   ├── extensions/           BuildContext, formatting, iterables
│   ├── logging/              AppLogger, AppProviderObserver
│   ├── providers/            service DI
│   ├── router/               GoRouter, routes, transitions, refresh bridge
│   ├── services/             platform-facing services
│   ├── theme/                colours, type, spacing, ThemeData
│   ├── utils/                debouncer, validators
│   └── widgets/              shared component library
│
├── database/
│   ├── isar_service.dart     single-instance owner
│   └── entities/             Isar collections (+ generated .g.dart)
│
└── features/<feature>/
    ├── domain/               entities and repository interfaces
    ├── data/                 repository implementations
    ├── providers/            controllers and providers
    └── presentation/         screens and feature-local widgets
```

A tool's screen is registered in `ToolHostScreen._screenFor`, keyed by catalog
id. The registry is a `switch` there rather than a builder field on `PdfTool`,
so the catalog stays a data file — putting a widget factory in it would drag
every tool's screen into the dependency graph of anything that reads the
catalog, including the home grid. `test/features/tools/tool_host_registry_test`
asserts that every tool the phase gate declares shipped resolves to a real
screen, so bumping `BuildPhase.current` ahead of the work fails the build rather
than shipping dead buttons.

## The tool catalog

`core/constants/pdf_tool_catalog.dart` is the single source of truth for every
tool. The home grid, the Tools tab, search, the `/tool/:toolId` route, analytics
event names and the phase gate all read from it. Adding a tool is one entry, not
five edits.

`PdfTool.availableFromPhase` is compared against `BuildPhase.current`; a tool
whose phase has not shipped routes to the "in development" screen instead of a
dead button.

## PDF operations

`features/pdf_operations` is where the tools live. Four layers, same rules as
everywhere else, plus one decision worth writing down.

```
domain/     PageSelection · PagePlan · SplitMode · CropInsets · PageLayout
            TextLayerLine · StampMark · DocumentProtection · DocumentProperties
            Watermark · RunningTextSpec · RedactionPlan · CompressionSettings
            repository
data/       seven engines (isolate entry points) · repository impl · raster
            page_flattener.dart, page_compressor.dart
            (platform thread — see Redaction and Compression)
providers/  repository + raster providers, PdfJobController
presentation/  seven tool screens over one ToolScaffold
```

`PageLayout` and `TextLayerLine` live here rather than in the features that use
them — scanning and OCR respectively — so that the dependency points one way.
The engine knows what "an image on a page" and "a line of text at a rectangle"
are; it knows nothing about cameras or ML Kit.

**The engine's two strategies.** Syncfusion's Flutter PDF library has no
page-import API — the .NET `ImportPageRange` has no counterpart — so there are
exactly two ways to produce an output document, and they differ in fidelity:

| Strategy | How | Keeps annotations, links, outlines, form fields |
| --- | --- | --- |
| **Prune** | Load the document, `pages.removeAt` what goes, re-save | Yes |
| **Rebuild** | New document, each page copied as a form XObject | No |

`PagePlan.isLossless` decides. A plan whose kept pages stay in ascending source
order with no duplicates takes the prune path; anything that reorders or
duplicates cannot, because there is no move-page API to prune with. That covers
delete, extract, rotate and split losslessly — four of the seven tools — and
leaves merge, crop and reordering-organise on the rebuild path. The organise
screen tells the user the first time a gesture forces it.

Rotation is always written as `/Rotate` on the page dictionary, never baked into
a graphics transform. `/Rotate` has one unambiguous meaning in the spec, whereas
a rotate-then-translate on a content stream has to agree with the library's idea
of which way is clockwise — and a sign error there is a bug nobody notices until
a user rotates a page the wrong way.

**There are seven engine files, sharing one set of primitives.**
`pdf_engine.dart` holds the page-level operations; `stamp_engine.dart` holds
drawing; `document_engine.dart` holds encryption, permissions and document
properties; `overlay_engine.dart` holds watermarks and running text;
`redaction_engine.dart` rebuilds pages from pixels; `compression_engine.dart`
restructures or rebuilds a whole document; `repair_engine.dart` salvages one
that will not parse. They share the document plumbing — `openPdf`,
`openPdfBytes`, `writeLoadedPdf`, `writeBuiltPdf`, `classifyPdfError`,
`PdfEngineException` — plus `copyPageInto`, `addFullBleedPage` and
`clearPageMargins` for the rebuild path, `pdfColourOf` and `pdfStandardFont` for
drawing, and `displaySizeOf` / `enterDisplaySpace` for rotation. Everything
around those stays private to its own file.

A feature outside `pdf_operations` may own a tool's *screens* — annotations and
security both do — but never its engine. The engines all sit on the same
document plumbing, and splitting them across features would mean copying it.

**Errors cross the isolate boundary as values.** The entry points in
`pdf_engine.dart` return an `EngineOutcome` carrying an `EngineError` rather
than throwing. An uncaught throw in an isolate arrives at the parent as
`[error.toString(), stack.toString()]` — two strings — which would collapse
"wrong password" and "no disk space" into the same unknown failure. The
repository maps the code back to a `Failure`.

**Nothing is edited in place.** Every operation writes a new file into the
output directory with a collision-suffixed name. These tools are destructive by
nature and there is no undo once a job has run, so the original always survives.

## Scanning and recognition

`features/scanner` and `features/ocr`, both leaning on `pdf_operations` to
write their output.

**Capture is not ours.** The scanner wraps ML Kit Document Scanner on Android
and VisionKit on iOS. Writing edge detection against a raw camera preview in
Dart would be a large amount of code producing a visibly worse result than what
both platforms already ship. The cost is a Play Services dependency on Android
— already required here by Firebase and Google sign-in — and no control over
the capture UI. `ScanController.capture` funnels every failure into state
rather than throwing, because the screen opens the camera as it mounts and an
unavailable scanner must not take down the first frame.

**Filters render from the original, every time.** `ScannedPage` keeps
`originalPath` untouched and writes each filtered render to a new file.
Greyscale → document → greyscale therefore lands back where it started, instead
of stacking contrast adjustments until the page is unreadable. Rotation is
baked into the rendered pixels rather than carried as page metadata, so the
thumbnail the user approved is the page that gets written.

**OCR cannot use `IsolateRunner`.** ML Kit is a platform channel, and a Dart
isolate has no access to one. This is the only long operation in the app that
does not run in an isolate; it stays responsive because both the rasteriser and
the recogniser do their work on native background threads. The practical
consequence is that recognition is not cancellable mid-page.

**Results are cached by content hash, not by file id.** A document that has
been renamed or moved keeps its result; one a tool has rewritten re-runs. OCR
over forty pages is tens of seconds, and paying it twice for the same bytes
would be the most obvious avoidable cost in the app.

**Geometry is normalised at the boundary.** ML Kit returns pixel rectangles in
the raster it was given. Those are divided by the raster's dimensions on the
way in, so a stored result stays valid at any zoom, any render resolution, and
against a page measured in points rather than pixels.

### The searchable text layer

Recognised lines are drawn back over the page invisibly, which is what makes
the output searchable in readers other than this one. Two deviations worth
knowing:

- PDF has a text rendering mode 3 — neither fill nor stroke — which is what a
  purpose-built OCR writer uses. Syncfusion's Flutter API does not expose it:
  `drawString` substitutes a black brush when given neither pen nor brush. The
  engine draws at zero alpha instead. Equally invisible, equally extractable.
- The layer is written with a standard PDF font, which cannot encode
  non-Latin scripts. The OCR screen warns before saving in that case; the
  recognised text itself is unaffected.

Lines, not blocks, are the unit stored and drawn. An ML Kit block can span a
whole column, and a text layer at block granularity would put one long string
across the page — selectable, but selecting it would highlight the wrong region
and copying it would lose the line breaks.

## Annotations and signatures

`features/annotations`. The phase's defining decision is that there are **two
ways to put a mark on a page**, they produce genuinely different artefacts, and
each tool uses the one that suits it.

| | Annotate · Fill Forms | Draw · Add Text · Sign |
| --- | --- | --- |
| Mechanism | `SfPdfViewer` annotation and form APIs | `stamp_engine.dart` |
| Produces | Real PDF annotation objects and field values | Page content |
| Editable afterwards | Yes, in any reader | No, anywhere |
| Needs a text layer | Yes, for markup | No |
| Saved by | `controller.saveDocument()` on the platform thread | An isolate job |

Neither is better. A highlight should be a `/Highlight` — selectable,
re-colourable, carrying the text beneath it. A signature should be ink on the
page that nobody can drag off. Offering only one mechanism would make one of
those two tools wrong.

The consequence users meet is that markup needs selectable text, so a scan must
be OCR'd first. The annotate screen says exactly that instead of letting a drag
select nothing. Phase 4 is what makes the answer actionable.

### The editor

`PlacedElement` is to drawing what `PagePlan` is to page operations: ink,
shapes, text boxes and signature stamps are four things to *draw* and one thing
to *manage*. One sealed family gives the editor one selection model, one hit
test and one undo stack, and gives the engine one loop.

`AnnotationSession` keeps history beside the layer rather than inside it, so a
snapshot of the document's state stays a plain value. It draws a distinction the
UI depends on:

- **`commit`** records history — a new mark, a deletion, a finished gesture.
- **`amend`** does not — the per-frame updates *within* a drag.

Without that split a single drag would take sixty taps to undo.

Geometry is normalised 0–1 against the page as displayed, everywhere: in the
model, in the painter, and on the wire to the engine. Pixels belong to the
canvas and points belong to the PDF, and neither number is allowed into the
middle. `element_painter.dart` and `stamp_engine.dart` are deliberate twins —
same stroke-width rule, same arrowhead geometry — because what the user
positions has to be what lands in the file.

Text is the one thing that cannot match exactly: the editor paints with the
app's font and the engine writes Helvetica, so lines can break differently. The
editor therefore shows the *box* as well as the glyphs, and the box is what the
engine honours.

### Where signatures live

In the app's `Signatures` directory, not the library. They are not documents,
they should not appear in the Files tab, and they must not be swept with the
temporaries a scan leaves behind. Captures are trimmed to their ink before
saving — a signature positioned by a mostly-transparent bounding box sits
visibly high and left of where it was dropped.

## Security, watermarks and running text

Phase 6's screens live in `features/security` (protect, unlock, permissions,
redact) and `features/overlays` (watermark, page numbers, header and footer).
The metadata editor lives in `features/files`, because it writes the same
`PdfMetadata` that feature already reads off a document, stores on a library row
and searches against — it is the write half of something that feature owns the
read half of. All five engines stay in `pdf_operations/data`, as above.

### Full rewrite, not incremental update

Syncfusion saves a loaded document by appending an incremental update: the
original bytes stay at the front of the file and the changes go on the end. For
every tool before this phase that is a harmless implementation detail. Here it
is a defect with a security label on it, so `document_engine.dart` sets
`fileStructure.incrementalUpdate = false`:

| Without it | What the output would contain |
| --- | --- |
| Unlock | the encrypted original, inside the "unlocked" copy |
| Protect | the *unencrypted* original, inside the protected copy |
| Metadata | the author's name someone just removed |

Removing encryption also means clearing the permission flags, not only the two
passwords. Syncfusion decides whether to write `/Encrypt` from the passwords
*and* the flag set, so a document whose flags survive stays encrypted with an
empty password — which opens without prompting and is not what "unlock" claims.

### Display space

A page's content stream knows nothing about `/Rotate`; the viewer applies it
when rendering. A footer written straight into the content of a page carrying
`/Rotate 90` therefore lands along what the reader sees as the left edge,
reading sideways.

`enterDisplaySpace` transforms the graphics state so that drawing coordinates
are read as the page *as displayed* — origin top left, extents `displaySizeOf`.
The matrices come from the same mapping the OCR text layer uses in reverse, so a
rectangle placed by an overlay and a rectangle mapped by the text writer land in
the same place. Two rules make them readable, and both are written down at the
function: Syncfusion negates y at write time over a base matrix at the top of
the page, so these compose in PDF's own y-up frame; and `cm` concatenates, so
the transform written *last* applies to a coordinate *first*.

`OverlayAnchor.place`, `PageNumbering.numberFor` and `PageNumberStyle.format`
live in the domain and are called by both the engine and the preview. That is
what makes the preview a promise rather than an illustration — position, size
and angle are exact. Only the typeface cannot match: the engine writes Helvetica
and the preview paints the app's font, the same trade Phase 5's text boxes make.

### Redaction

The only operation in the app that cannot run in one place.

```
platform thread          isolate
─────────────────        ─────────────────
PageFlattener            runRedactJob
  Printing.raster          fill the marked rects in the pixels (image package)
  → PNG per page           rebuild those pages from the result
                           copy every other page as a template
```

The split is forced: the rasteriser is a platform channel, so an isolate cannot
reach it — the same constraint OCR works under. What that buys is the only
honest implementation. A black rectangle drawn over a paragraph leaves the
paragraph in the file for anyone to select out; replacing the page's pixels does
not.

Two consequences the screen states before anything is marked: redacted pages
become images, and the output is a rebuild, so annotations, links and outlines
do not survive — the limit merge and crop already carry.

One rule is not negotiable and is enforced in the repository:
**`FlattenResult.isComplete` must hold**. A page that failed to render would
otherwise be copied through with its content intact, producing a document that
looks redacted and is not. The renders themselves are the unredacted pixels, so
the scratch directory is deleted in a `finally`.

## Compression, repair and batch

### Two mechanisms behind one button

`compress` is a single repository method over a hard split, chosen by
`CompressionLevel.isLossy`:

| Path | What it does | Keeps text, links, annotations |
| --- | --- | --- |
| **Restructure** | Re-serialise with `incrementalUpdate = false`, a cross-reference stream and `compressionLevel = best` | Yes |
| **Rebuild** | Every page rendered, JPEG-encoded and written back as an image | No |

They are one operation because the user is asking one question — make this
smaller — and two tools would make them learn PDF internals to pick one. The
level picker names the mechanism rather than only the strength, and the three
rebuilding levels sit below a divider that says what they do.

Most of the lossless saving comes from `incrementalUpdate = false` rather than
from the compressor: Syncfusion appends changes to the end of a loaded file, so
a form saved a dozen times carries twelve copies of itself.

**Nothing is written unless it is smaller.** Both paths can produce a larger
file — the lossless one on an already-tight document, the lossy one on plain
text, where a photograph of a paragraph is bigger than the paragraph. Output
that did not beat the source by at least one percent is deleted and the job
returns `EngineError.nothingGained`, which the repository reports as an answer
rather than as a fault.

### Why compression has its own rasteriser

`page_compressor.dart` and `page_flattener.dart` both render pages on the
platform thread, and both exist because the alternative does not fit:

```
                  PageFlattener (redaction)     PageCompressor (compression)
pages rendered    only the marked ones          every one
kept as           PNG on disk                   JPEG on disk
peak scratch      a few pages                   one page's pixels at a time
encode runs       in the job's isolate          in a per-page compute()
```

A 300-page document at 150 dpi is roughly 3 GB of PNG if renders are kept as
renders, so each page is encoded before the next is drawn and only the JPEG is
written. The encode moves to its own short-lived isolate because doing three
hundred of them on the platform thread would drop frames for the whole run.

An encrypted document cannot take the lossy path at all: the rasterisers accept
bytes and no password. The repository refuses before any work starts and names
Unlock, rather than rendering forty pages and then failing.

### What repair actually repairs

Three fixable kinds of damage, cheapest first: a broken index over intact
content (fixed by a clean single-revision rewrite), rubbish wrapped around the
document (fixed by `salvagePdfExtent`, which trims to the first `%PDF-` and the
*last* `%%EOF` — cutting at the first would roll an incrementally-updated file
back several saves), and a few unreadable pages in a sound document (fixed by
copying page by page and leaving out the ones that throw).

Only the third loses anything, so it is the last thing tried, and what it lost
is reported: `EngineOutcome.skippedPages` becomes `OperationOutput.note`, which
the result sheet shows. Beyond that the tool fails and says so — content that
has been overwritten cannot be recovered by any tool on any device.

Repair is also the one tool that cannot use `SourcePickerSheet`, which needs a
page count and returns nothing without one. Its input is by definition a file
nothing else in the app can read, so it picks by path.

### Batch

`features/optimise` owns the batch queue: a `BatchOperation` sealed hierarchy
whose variants apply themselves against the repository, and a `BatchController`
that walks the queue one document at a time. Two rules shape it:

* **Sequential.** Each document already occupies a CPU-bound isolate. Four at
  once on a phone would contend for the same cores and quadruple peak memory.
* **A failure does not stop the run.** Someone who queues fourteen documents and
  finds it abandoned at the third has the worst of both worlds. Every document
  is attempted and the failures are reported beside the successes.

It is the one tool that does not use `ToolScaffold`. The shared chrome owns a
modal progress overlay and a single result sheet, and a batch has an outcome per
document — that list *is* the result, so it stays on screen and becomes the
report. Stopping is honoured after the in-flight document finishes; there is no
way to abort a PDF mid-write that does not leave a truncated file for the
library to catalogue as a real one.

An operation only belongs in a batch if its settings mean the same thing for
every document. "Turn every page 90° right" does. "Keep pages 3–7" does not —
against a 40-page report and a 3-page receipt that is two different requests
wearing one set of numbers.

### Passwords

`SourcePickerSheet` prompts when a document will not open, retries three times,
and hands the working password to the tool on the `SourceDocument`. It lives
there rather than in the security feature because any tool can be pointed at an
encrypted document, and "that file could not be read" is a poor answer for a
user who knows the password. Passwords are held for the life of the operation
and never written to disk.

## State management

Riverpod 3, written manually (see the pubspec note on why codegen is off).

| Need | Use |
| --- | --- |
| A service or derived value | `Provider` |
| One-shot async read | `FutureProvider` |
| Continuous async source | `StreamProvider` |
| Mutable synchronous state | `Notifier` + `NotifierProvider` |
| Mutable async state | `AsyncNotifier` + `AsyncNotifierProvider` |

Services that need async construction (`PreferencesService`, `IsarService`,
`FileSystemService`) are created in `bootstrap()` and injected via
`ProviderScope.overrides`. Their providers throw if read before that, which is
deliberate: it turns a lifecycle bug into a loud failure instead of a silent
`AsyncLoading` that no widget can resolve.

## Navigation

All gating lives in the single `redirect` in `app_router.dart`:

```
auth still loading → /splash
onboarding not done → /onboarding
signed out → /sign-in
signed in but on a pre-app screen → /home
```

Screens never navigate on their own behalf as a result of a state change — they
change state, and the redirect reacts. That is what keeps a cold-start deep link
into `/tool/merge` passing through the same checks as a warm one.

The four tabs use `StatefulShellRoute.indexedStack`, so each keeps its own stack
and scroll position. The tool host sits on the *root* navigator so it covers the
bottom bar: a tool is a focused task, not a fifth tab.

## Error handling

```
throw
  ↓ ErrorMapper.map
Failure  ──→ Result.failure  ──→ controller  ──→ AppFeedback.failure(context, f)
  └─────────→ CrashReportingService.recordFailure  (unless expected)
```

Expected failures — cancelled pickers, denied permissions, wrong PDF passwords —
are **not** reported to Crashlytics. Recording them would bury real defects under
thousands of normal events.

Three handlers are installed in `bootstrap()` before anything that can throw:
`FlutterError.onError`, `PlatformDispatcher.instance.onError`, and the
`runZonedGuarded` callback. A failure during start-up itself surfaces
`StartupFailureApp`, which has no Riverpod and no router — because whatever broke
may have been one of those.

Page-range parsing lives in `PageExpression`, not in `Validators`. It moved
there in Phase 3 when it needed open bounds, keywords and a typed rejection
reason; the two implementations that briefly coexisted were removed rather than
left to drift, because two parsers disagreeing about what `1-3, 5` means is a
bug that would never be found.

## Cloud

`features/cloud` covers two features that share a folder and almost nothing else:
importing documents *from* someone's storage provider, and backing the library
*up* to this app's own. They are kept apart down to the repository interface.

```
domain/     CloudEntry · CloudListing · CloudProviderInfo · CloudBrowserState
            BackupItem · BackupMetadata · BackupPlan · BackupRun
            cloud_storage_repository · backup_repository
data/       GoogleDriveClient (REST) · GoogleDriveRepository (session + cache)
            CloudCacheStore (Isar) · FirebaseBackupRepository
providers/  CloudBrowserController · BackupController
presentation/  the browser · the backup screen
```

**Why Drive is REST rather than `googleapis`.** That package brings a generated
client for every Google API and a second auth stack (`googleapis_auth`) alongside
the `google_sign_in` the app already ships for Firebase. What is needed is three
endpoints — list, get, export — and a token already in hand. The same reasoning
kept `dio` out in Phase 8.

**Authentication and authorisation are separate.** Signing in with Google says
who someone is; reading their Drive is a second grant with its own consent
prompt. `google_sign_in` 7.x models this exactly — `authenticate()` for the
first, `authorizationClient` for the second — and the app keeps them apart
because it must work for someone who signs in with Google and never wants it near
their Drive.

**The cache is never the answer.** `CloudCacheStore` exists so a folder paints
instantly and reads offline; every row is replaced by the next successful
listing. One departure from the provider's data is load-bearing: a row's
`parentRemoteId` is set to the folder id the app *asked for*, not the parent the
provider reported. Listing Drive's root queries `'root' in parents` and every
file comes back naming the account's real root folder id, which nothing ever asks
for again — keying on it would write rows that could never be found.

**Downloading is not importing.** `CloudStorageRepository.download` puts bytes on
disk and stops. A remote file becomes a library document by going through
`LibraryRepository.import` like any other file, which is what gets it the same
page-count read, encryption check and thumbnail. The download lands in a scratch
file first, so a transfer that fails partway leaves nothing for the library to
catalogue as a real document.

### Backup: why there is nothing to resolve

The content hash is the identity — not the name, not the path. Two devices name
the same report differently and store it in different directories; the bytes are
the only thing they agree on.

That choice also removes the hard problem. **No tool in this app edits a document
in place** — every one writes a new file — so two devices can never hold
different bytes under one identity, and there is no content conflict to
arbitrate. What remains is three fields that legitimately differ: favourite,
tags, reading position. Those *merge* rather than overwrite, because
last-write-wins needs a clock and the only clocks available are `lastOpenedAt`
(which merely opening a file bumps) and the server's write time (which says when
a device last synced, not when the user last changed their mind). The merge is
commutative and idempotent, so running it on both devices in either order reaches
the same answer. Its cost is stated in the UI rather than hidden: un-favouriting
and removing a tag stay local.

`BackupPlan.between` is pure and total — two lists in, a decision per document
out, throwing nothing and touching nothing. That is what lets the screen show
exactly what is about to move, and how many megabytes, *before* the user commits
to it on a metered connection. It is also what makes the interesting half of the
feature testable without Firebase.

Two ordering rules in `FirebaseBackupRepository` are worth not undoing:

- **The Firestore row is written after the bytes land, never before.** A row
  without an object is a restore list offering a document that is not there,
  which is worse than a document that is visibly not backed up.
  `BackupItem.hasBytes` carries that distinction upwards.
- **Storage objects are deleted before their rows.** The reverse leaks an object
  nothing can ever find or delete, which the account owner pays for.

A sync pass never deletes anything, in either direction. A document missing from
one device is far more often a device that has not synced than a deliberate
removal; deletion is its own button.

## Intelligence

`features/intelligence` holds the five AI tools. They share a gateway and split
into two shapes — one that converses and four that answer once.

```
domain/     AiTask · AiTaskRequest · AiDocument · AiCitation · AiMessage
            AiConversation · AiChunk (sealed) · ai_repository
data/       AiApiClient (HTTP + SSE) · GatewayAiRepository (extraction + join)
providers/  AiChatController · AiTaskController
presentation/  the chat thread · one screen for the other four
```

**Why a gateway rather than the model API.** A model API key in a mobile binary
is a key in everyone's hands, and it would also make the premium gate
client-side, which is to say not a gate. The app holds no key; the service
decides what is asked and who may ask it.

**Extraction is on-device, and that is a privacy property, not an optimisation.**
`GatewayAiRepository` runs the Phase 8 `runExtractTextJob` before anything is
sent, so the gateway receives the document's words rather than the document. An
embedded photograph or a scanned signature never leaves the phone. Page markers
are requested during extraction because they are what make a citation possible
at all — without them the gateway has one undifferentiated wall of text and no
way to say which page an answer came from.

**No chunking, deliberately.** Current models take a million tokens of context.
Splitting a document up and retrieving pieces would build a worse search engine
than handing over the whole thing, and would add a failure mode — the right
passage not retrieved — that does not otherwise exist. The client also estimates
no token counts: every client-side estimator uses a different tokeniser than the
model, and a wrong estimate that blocks a request is worse than no estimate.
`AiDocument.characterCount` is a rough pre-flight guard and says so; the service
is authoritative.

**Prepare once, ask many.** `AiDocument` is a handle, not a payload. The obvious
design sends the document with every question and pays to re-upload and re-read
it each time; a stable handle lets the service serve a follow-up against a warm
prompt cache. The cost is the handle's expiry, which the screen surfaces rather
than failing on the user's next question.

**Two protocols, because there are two shapes of work.** Chat is streamed —
the first token lands in about a second and the last can be a minute later, and a
spinner across that gap is indistinguishable from a hang. The other four are
awaited, because a half-written summary is not something to look at.
`AiChunk` is sealed so the controller's handling is exhaustive: a stream event
the UI silently ignored is how a refusal ends up looking like an answer that
stopped early.

**Citations XOR structured output.** Citations attach to spans of free text, and
a schema-constrained response has no free text to attach them to — the request
cannot ask for both. So the split is per tool: Chat and Summarise cite, Quiz and
Extract Tables parse. `AiTask.shape` carries it and the screens state it.

**Refusal is a distinct terminal state.** Not a `Failure`: a refusal is a
decision, retrying costs the user's allowance to be told no twice, and painting
it in the error colour would tell them something broke. `AiMessage.refusalReason`
sits beside `AiMessage.failure` rather than inside it.

## Premium & notifications

`features/premium` owns one question — may this run happen — and the surfaces
that answer it when the answer is no.

```
domain/     Entitlement · DailyQuota · EntitlementBlock · PremiumProduct
            PremiumOffer · PurchaseOutcome (sealed) · purchase_repository
data/       StorePurchaseRepository (Play Billing + StoreKit)
providers/  EntitlementController · PaywallController
presentation/  the paywall · UpgradeSheet
```

**`Entitlement.blockFor` is the gate, and there is only one of it.** Pure and
total: facts in, a reason out. `ToolHostScreen`, `ToolScaffold` and the paywall
all call it, so they cannot disagree — which is precisely how a tool ends up free
on the home grid and paid at the point of use. Its precedence is deliberate: a
paid tool outranks a spent allowance (otherwise the user is told to come back
tomorrow to be refused again), and size and batch limits are checked before the
counter (so a document that could never go through does not also cost an
operation to discover that).

**Where each block is enforced follows what it depends on.** The paid-tool gate
runs in `ToolHostScreen`, before the screen is built, because it depends only on
the tool. Quota, size and batch depend on what the user picks inside the tool, so
they are enforced in `ToolScaffold`'s action bar — wrapped there once rather than
in each of the twenty-odd tool screens, where the seventh would eventually forget.

**The allowance is spent on delivery.** `PdfJobController` decrements only after
a terminal success. Decrementing at the point of intent is the easy mistake and
it charges for failures.

**`DailyQuota` stores the date with the count.** The reset then happens by
noticing the day turned over, rather than by a scheduled job that never runs
while the app is closed. Local midnight, not UTC — a quota rolling over at 1am
because the device is east of Greenwich is a bug nobody can reproduce.

### Purchases

**The purchase stream is the source of truth, not the `buy` call.** Both stores
return from `buyNonConsumable` the moment the sheet opens and deliver the outcome
asynchronously — minutes later for a pending payment method, or on a different
app launch entirely if the process was killed while the sheet was up. So `buy`
awaits a `Completer` that `InAppPurchase.purchaseStream` resolves. Treating the
`buy` future as the answer is the classic way an app takes money and does not
unlock.

**Every purchase is completed, including the failed ones.** An uncompleted
purchase is redelivered on every launch forever on iOS and auto-refunded after
three days on Android. `completePurchase` runs on the error path too — the
transaction needs finishing either way; only the entitlement differs.

**Cancelled and nothing-to-restore are outcomes, not failures.** Backing out is
what the user meant to do, and "you have not bought this on this account" is a
valid answer to "restore my purchase". Neither gets an error treatment.

**Verification is on-device, and that is a stated limit rather than an
oversight.** There is no server to validate a receipt against, so a rooted phone
can defeat it. What a defeated check unlocks is tools that already run locally;
the capabilities that cost money per use are gated by their own backends, which
do not trust this client. The same reasoning put the AI key behind a gateway in
Phase 10.

### Notifications

Local only. `NotificationService` posts one thing: the long job you walked away
from has finished. `shouldNotify` requires all three of enabled, backgrounded,
and a job long enough that leaving was plausible — a banner for something already
on screen is the behaviour that gets an app's notifications disabled wholesale.

Permission is requested at the settings toggle, not during bootstrap. Android
asks once, so an unexplained prompt on first launch does not merely annoy — it
loses the capability permanently.

`firebase_messaging` remains a declared dependency with no code behind it. Push
needs something worth sending, and there is nothing yet.

## Offline-first

Every PDF tool runs on-device except nine. Network is required for cloud sync,
the five AI tools, and the four Office conversions — each flagged with
`PdfTool.requiresNetwork`.

Firebase is initialised on a best-effort basis. Without credentials, or when it
fails, the app falls back to `GuestAuthRepository` and local-only telemetry.
Accounts buy sync; they are not the price of entry.

### The one exception, and why it is one

Phase 8 added `features/convert`, and with it the app's only direct HTTP client.
Five of its nine tools are on-device like everything else. The four Office
conversions — PDF to Word, Excel and PowerPoint, and Office to PDF — go through
`ConversionApiClient` to the service at `AppConfig.conversionApiBaseUrl`.

That is a technical constraint rather than a product decision. Rendering a PDF is
a solved problem on a phone; reconstructing an editable document *from* one is the
inverse, a layout-inference problem whose good implementations are large native
engines. A local version would produce a file the user had to rebuild by hand,
which is not a conversion.

Three consequences are worth knowing before touching that code:

- **`conversionServiceAvailableProvider` depends on the client, not the
  repository.** The repository needs `fileSystemServiceProvider`, which only
  exists after bootstrap, so routing the question through it would make merely
  *rendering* one of those four screens require a fully booted app — and it broke
  the tool-host registry test, which pumps screens under a bare `ProviderScope`.
  The answer comes from compile-time configuration and should cost nothing to ask.
  `backupAvailableProvider`, `browsableCloudProvidersProvider` and
  `aiServiceAvailableProvider` are shaped the same way for the same reason: "is
  this capability in this build" must be answerable before any service exists.
- **An unconfigured build is a first-class state.** `--dart-define` can leave the
  base URL empty, and those screens then say the capability is not part of this
  build and name the nearest on-device tool. Not a disabled button.
- **The protocol is polled, not blocking.** Upload, poll, download. A single
  request held open until the file is ready dies on every mobile network's idle
  timeout for a document large enough to matter.

### Conversion output is not library output

`PdfJobController.run` takes `saveToLibrary`, and Phase 8 is the first phase to
pass `false`. A `.jpg`, a `.txt` and a `.docx` go to the output directory and no
further: the Files tab is a PDF library, the in-app viewer cannot open any of
them, and a forty-page image export would bury the documents that tab exists to
show. `OperationResultSheet` names the output by its extension and hands it to the
OS instead of the viewer.

### Why `features/convert` has its own repository

`ConversionRepository` is separate from `PdfOperationsRepository` rather than more
methods on it. Everything there takes a PDF and returns a PDF with a page count
that means something. Half of what is here returns something that is not a PDF,
one method does not run on the device, and several jobs return their own outcome
type wrapping an `EngineOutcome` because the extra counts — pages that held no
text, images in an encoding that cannot be read — are what the result sheet's note
is composed from.

One thing deliberately did *not* move: assembling images into a PDF stays on
`PdfOperationsRepository.imagesToPdf`, which the scanner has used since Phase 4.
The image-to-PDF tool is a second caller, not a second implementation, so the two
cannot disagree about how a page gets sized.

### Reading image streams out of raw bytes

`data/pdf_image_streams.dart` parses image XObjects directly out of the file.
That is not a preference. Syncfusion's Flutter API has no image-export
counterpart to .NET's `PdfPage.ExtractImages`, which is the same gap the Phase 7
compression notes describe from the other side — embedded images cannot be
reached, which is why shrinking a scan means rebuilding whole pages.

It is built so every case it does not fully understand is skipped and counted:
JPEG streams pass through byte-for-byte, deflate streams are inflated,
un-predicted and re-encoded as PNG, and JPEG 2000, fax, JBIG2, LZW, indexed
palettes and unknown predictors are reported as unsupported. An image assembled
from misread samples looks plausible and is wrong, which is the failure mode the
whole file is shaped around — the same reasoning that makes redaction fail rather
than produce partial output.

Its functions are pure over `Uint8List` and tested directly, which matters more
than usual: this is offset arithmetic over a binary format, and exercising it only
through a PDF writer would prove almost nothing.

## What the platform is told

Three decisions live in the manifests rather than in Dart, and each one is a
default that would have been wrong. They are checked by
`test/release/platform_manifests_test.dart`, which exists because every failure
here is invisible until a release build or an App Review.

**Auto Backup is off.** Left at its default, Android copies the app's private
directory — every document the user has imported or produced — into their Google
Drive, silently, against their personal quota. The app has its own backup
feature that names what it uploads and asks first, and the platform's copy is
not a quieter version of it: that copy also carries the encrypted secure-storage
blob, whose key lives in the device's keystore and does not travel, so restoring
it produces credentials that cannot be decrypted. `allowBackup` answers below
API 31 and `dataExtractionRules` answers at and above it, where cloud backup and
device transfer became separate questions. An *absent* rules block is not
"nothing is backed up" — it is the default set, which is everything.

**Cleartext is refused, in two places.** Both gateway base URLs are
`--dart-define`s, so the transport is chosen at build time by whoever runs the
command. `AppConfig.isAcceptableGatewayUrl` treats a non-HTTPS URL as an absent
one in release builds, which turns a mistyped define into the screen that says
the capability is not in this build rather than a silent plaintext upload; the
network security config refuses it underneath, so neither is load-bearing alone.
Debug builds relax it for loopback and the emulator's view of the host, and that
relaxation lives in the debug source set — absent from the release manifest
rather than switched off inside it.

**The iOS privacy manifest is a build artefact, not a file.** `PrivacyInfo
.xcprivacy` has to be in the Resources build phase to reach the archive.
Committed but unregistered, it is present in Xcode's file list, absent from the
app, and the first report is a rejection — so the test asserts the Xcode
project references it, not merely that the file exists.

## Testing

| Layer | Approach |
| --- | --- |
| Pure logic | Plain unit tests — no mocks needed |
| Repositories | Fake the service, assert the `Result` branch |
| Controllers | `ProviderContainer` with overrides |
| Widgets | `testWidgets` against the real theme |
| Golden | `test/golden/`, per component and per breakpoint, both brightnesses |
| Accessibility | Flutter's tap-target and labelling guidelines; contrast computed from the tokens |
| Platform config | `test/release/`, over the two manifests and the Xcode project |
| Start-up | Not automated. Installing a release build on a clean device is the check, and `docs/release.md` says why |

### What the golden suite is for, and what it costs

Goldens exist here because of a defect this app shipped: `ListTile` titles
painted white on white in the light theme, so every tool name was a blank row.
Nothing threw, and the widget tests passed, because finding text by its string
does not care what colour it is painted.

Three properties make them worth keeping and are easy to lose:

- **They render the real fonts.** `flutter_test` uses a placeholder face unless
  something loads one, and a golden of boxes cannot catch a wrong weight or a
  line that wraps in the wrong place. `test/support/app_fonts.dart` registers
  the bundled Inter faces plus everything in `FontManifest.json`, which is how
  the icon font arrives.
- **They set the view, not the surface.** `setSurfaceSize` resizes what gets
  laid out while `MediaQuery` goes on reporting the view's size, so widgets pick
  a three-column grid for a 390-point phone and then overflow inside it.
  `expectGolden` sets `tester.view` instead.
- **They settle rather than pump a fixed duration.** The entrance animations are
  `flutter_animate`'s, which start from a delayed callback that `pump(duration)`
  does not run — pumping leaves a fade-in at zero, and the recorded file is a
  photograph of an empty screen. The two cases with an animation that never ends
  opt out explicitly.

The cost is that a golden is only meaningful against the platform that recorded
it. These were recorded on Windows and are verified by a Windows CI job; the
Linux job excludes the tag.

### Why contrast is computed rather than asserted

`textContrastGuideline` samples the pixels inside each text node and averages
them, so a short line of small text is dominated by its antialiased edges. It
reports 1.94:1 for `onSurfaceVariant` on `surface` — which is really 6.3:1 — and
passes the same pairing when the string is long enough to wrap.

That is worse than no check. Taking it at face value means either ignoring its
failures, which is how a real one gets through, or lightening a colour that was
never the problem. `test/core/accessibility_test.dart` computes the WCAG ratio
from the colour tokens directly, and uses Flutter's guidelines only for the
structural questions they answer exactly: tap target size and semantic
labelling.

It found two real defects that no colour pair in the theme would have shown:
white on the end stop of the premium gradient at 3.15:1 — on the purchase
button, and a gradient has no single background colour to review — and the light
theme's error red at 3.9:1 in *both* directions, as text on a surface and as the
fill behind white text.
