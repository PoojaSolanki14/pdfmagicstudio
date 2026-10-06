# PDF Magic Studio

Smart PDF tools for Android and iOS — merge, split, compress, convert, scan,
sign and protect documents, with everything that can run on-device doing so.

Built with Flutter 3.44 · Riverpod 3 · GoRouter · Isar · Firebase · Material 3.

---

## Status

**Phase 12 of 12 — complete.**

| # | Phase | State |
| --- | --- | --- |
| 1 | Foundation & architecture | ✅ Shipped |
| 2 | File manager & PDF viewer | ✅ Shipped |
| 3 | Core PDF operations | ✅ Shipped |
| 4 | Scanner & OCR | ✅ Shipped |
| 5 | Annotations & signatures | ✅ Shipped |
| 6 | Security & watermarks | ✅ Shipped |
| 7 | Compression engine | ✅ Shipped |
| 8 | Conversion engine | ✅ Shipped |
| 9 | Cloud integration | ✅ Shipped |
| 10 | AI tools | ✅ Shipped |
| 11 | Premium & notifications | ✅ Shipped |
| 12 | Hardening & release | ✅ Shipped |

Every tool in the catalog is now reachable. The gate that routed an unshipped
tool to an "in development" screen naming its phase is still there —
`BuildPhase.current` in `lib/core/config/build_phase.dart` — and with the plan
finished it no longer sends anything to it. The About row stops naming the phase
at the same point, rather than reading "12 of 12" forever.

### What Phase 1 delivers

- Complete project structure, strict analysis rules, and CI.
- Material 3 design system — colour, type, spacing, motion, light and dark.
- `GoRouter` with a single redirect gate, four-tab stateful shell, and a
  tablet `NavigationRail`.
- Riverpod 3 DI with bootstrap-time service injection.
- `Result` / `Failure` error model with total exception mapping.
- Isar database with five collections and generated schemas.
- Authentication: Google, Apple, email, anonymous, plus a local guest fallback.
- Splash, onboarding, sign-in, home, files, tools and settings screens.
- Shared widget library: buttons, empty/error/loading states, feedback, cards.
- Background-work harness (`IsolateRunner`) with progress streaming.

### What Phase 2 delivers

- The document library: import, catalogue, search, tag, favourite and rename.
- Disk reconciliation, so a file deleted outside the app is shown as missing
  rather than silently failing when opened.
- First-page thumbnails, rendered natively and cached by content hash.
- The full-screen PDF reader with a remembered reading position.

### What Phase 3 delivers

Seven tools — merge, split, organise, delete, extract, rotate and crop — on a
shared foundation:

- `PageSelection` and `PageExpression`: one page-range grammar for the whole
  app. Open bounds (`8-`), keywords (`odd`), typographic dashes, and a typed
  reason for every rejection.
- `PagePlan`: organise, delete, extract and rotate are the same operation with
  different shapes, so they share one engine path and one set of tests.
- A page-picker grid backed by `PageRasterService`, which coalesces a scroll's
  worth of tile requests into a single native render call.
- `ToolScaffold`: the chrome, progress overlay and result handling every tool
  from here on reuses.

**Fidelity.** Delete, extract, rotate and split edit the loaded document and
re-save it, so annotations, links, outlines and form fields survive. Merge,
crop, and any organise that reorders or duplicates pages have to rebuild the
document — Syncfusion's Flutter library has no page-import API — which does not
carry those across. The organise screen says so the first time you drag a page,
rather than losing your highlights quietly.

### What Phase 4 delivers

**Scan Document.** Capture goes to the platform's own scanner — ML Kit Document
Scanner on Android, VisionKit on iOS — so edge detection, perspective
correction and auto-capture are the ones users already know from Drive and
Notes. Everything after the shutter is ours: review, reorder by dragging,
rotate, drop a page, rename, and four filters (original, greyscale, document,
black & white). Filters always render from the untouched capture, so switching
between them never compounds.

The black & white filter thresholds against a *local* mean rather than a global
one. A page photographed under a room light is brighter on one side, and a
single threshold turns everything past the fold solid black. A summed-area
table makes the local version cost one extra pass rather than one per window.

**OCR.** ML Kit text recognition over pages rasterised at 200dpi, in five
scripts. Two distinct outputs, and the screen says which is which: the
recognised text, to read, copy and share; and a *searchable copy* of the PDF
that looks identical but can be searched in any reader. Results are cached
against the document's content hash, so re-opening a scan is instant and an
edited document re-runs.

**Honest limits.**

- The searchable text layer is drawn at zero alpha rather than with PDF's
  "invisible" text rendering mode, which Syncfusion's Flutter API does not
  expose. Equally invisible, equally extractable.
- That layer uses a standard PDF font, so it only carries Latin text. Chinese,
  Devanagari, Japanese and Korean are recognised and readable in-app, but the
  screen warns before saving a searchable copy that the embedded layer may not
  survive. Embedding a font is a Phase 8 problem.
- The Android scanner is delivered by Play Services. On a device without it the
  tool says so and points at photo import, rather than failing silently.

### What Phase 5 delivers

Five tools over **two deliberately different mechanisms**, and the app is
explicit about which one a tool uses because the results differ in a way users
can feel.

**Real annotations** — Annotate and Fill Forms go through the PDF viewer and
produce genuine PDF objects. A highlight is a `/Highlight` that any reader can
select, re-colour or delete, and a filled field stays a field. The catch is
that markup needs text to attach to, so a scan has to be OCR'd first — the
screen says so rather than letting you drag across a page and wonder why
nothing selects.

**Painted marks** — Draw, Add Text and Sign paint into the page's content
stream. The marks are permanent, render identically everywhere, and cannot be
selected away. That is what you want on a signed form and the wrong choice for
a study highlight.

Draw, Add Text and Sign are one screen with different starting tools: they
share a canvas, a selection model, an undo stack and a save path. Splitting
them would have tripled the surface area of the gesture handling — the hardest
part of the phase to get right — for no user benefit.

Signatures are drawn on a pad, trimmed to the ink (so a signature dragged onto
a form's line sits *on* the line rather than floating above it), saved for
reuse, and stamped at a locked aspect ratio — a stretched signature looks
forged.

**Honest limits.**

- Painted marks are page content, not annotation objects. They cannot be
  edited after saving, by this app or any other.
- Text is written in a standard PDF font, so the editor's preview and the saved
  page can break lines differently. The editor shows the box, and the box is
  what the engine honours.
- Drawn marks cannot be resized after they are placed — only moved and deleted.

### What Phase 6 delivers

Eight tools over three engines, and one improvement every earlier tool gets for
free: **an encrypted document now asks for its password** wherever it is picked,
instead of reporting that it could not be read.

**Security.** Protect encrypts with AES-256 (or AES-128 and RC4 for older
readers). Unlock writes an unencrypted copy of a document you can already open.
Set Permissions decides what a reader may print, copy, edit or annotate.

Both screens say the thing that matters and most apps leave out: an open
password is real encryption, and permission flags are *not*. The PDF format
gives a reader no obligation to honour them and any tool that opens the document
can strip them. They stop a colleague printing a draft by accident; they stop
nobody who means it.

Every one of these writes a **full rewrite rather than an incremental update**.
That distinction has a security label on it here: Syncfusion's default is to
append changes to the end of a loaded file, which would leave the encrypted
original inside an "unlocked" copy, and the unencrypted original inside a
protected one.

**Redact** removes content rather than covering it. Drawing a black rectangle
over a paragraph leaves the paragraph in the file, selectable by anyone —
newspapers have been embarrassed by exactly that. So the marked pages are
re-rendered, the boxes are filled in the *pixels*, and those pages are rebuilt
from the result. What was underneath is gone.

**Watermarks, numbering and running text.** One engine, three tools. A watermark
is text or an image at any of nine positions, sized, angled and made translucent
against a live preview of a real page. Page numbers and headers/footers are the
same thing — running text in a margin slot — with tokens (`{n}`, `{total}`,
`{date}`, `{title}`, `{name}`) resolved per page. Numbering can start from a
page other than the first and from a number other than one, because title pages
and continued chapters exist.

Overlays are positioned in **display space**: on a page carrying `/Rotate`, the
engine transforms into the orientation a reader sees, so a footer sits along the
bottom of the page as viewed rather than along the edge of the unrotated content
box, reading sideways.

**Edit Metadata** rewrites title, author, subject and keywords, writing empty
fields as empty — so it strips an author's name as readily as it sets one.
Producer and creator are shown but left alone: they record what made the file,
and overwriting them would be a small lie in a field people use to work out
where a document came from.

**Honest limits.**

- A watermark is drawn *over* the page, never behind it. Syncfusion's Flutter
  API appends to a loaded page's content stream and cannot prepend to it. The
  opacity control is what makes the page readable through the mark.
- Redacted pages become images: their text stops being selectable and
  searchable, and the file grows. Pages with nothing marked keep their text.
  The redacted document is a rebuild, so annotations, links and outlines do not
  survive it — the same limit merge and crop carry.
- A page that cannot be rendered fails the whole redaction rather than being
  copied through. A document that looks redacted and is not would be worse than
  no output at all.
- A forgotten password cannot be recovered, by this app or any other. The
  protect screen says so before you save.
- Overlay text is written in a standard PDF font, so the preview and the page
  can break a long line differently. Position, size and angle are exact.

### What Phase 7 delivers

Three tools, and the first one in the app that can decline to do what it was
asked because doing it would leave the user worse off.

**Compress** offers four levels across one hard line, and names the mechanism
rather than only the strength — because "high" with no explanation is how
someone ends up with a contract they can no longer search.

*Lossless* re-serialises the file and changes no page: text stays text, links
stay live, annotations survive. Most of what it saves comes not from the
compressor but from dropping earlier revisions — Syncfusion appends changes to
the end of a loaded file, so a form saved a dozen times is carrying twelve
copies of itself.

*Balanced, Strong and Smallest* render every page and write it back as a JPEG at
150, 120 or 96 dpi. That is what actually takes a 40 MB scan to 3 MB, and it
costs the document every word of selectable text along with its links, outline
and annotations. The screen says exactly that before a level is chosen, not
after.

**Nothing is written unless it is smaller.** Both paths can produce a bigger
file — the lossless one on a document already tightly packed, the lossy one on
plain text, where a photograph of a paragraph is larger than the paragraph. That
output is deleted and the tool reports that there was nothing to gain, which is
a better answer than a file that is worse in both size and fidelity.

**Repair** handles the three kinds of damage that are genuinely fixable: an
index that no longer matches content which is still there; rubbish wrapped
around the document, like an error page saved under a `.pdf` name or bytes left
on the end by a bad download; and a few unreadable pages in an otherwise sound
file. Only the last loses anything, so it is tried last, and the result says how
many pages did not come back.

It is also the one tool that cannot use the shared document picker — that picker
needs a page count and returns nothing without one, and a file nothing else in
the app can read is precisely what this tool is for. It picks by path, listing
the unreadable documents first.

**Batch Process** runs one operation — compress, rotate, watermark, protect or
unlock — across as many documents as you like. Sequentially, because each
document already occupies a CPU-bound background isolate and four at once on a
phone would contend for the same cores. A document that fails does not stop the
run: every one is attempted, and the queue turns into a report saying which
worked, which did not and why.

An operation is only offered here if its settings mean the same thing for every
document. "Turn every page 90° right" does. "Keep pages 3–7" does not — against
a 40-page report and a 3-page receipt that is two different requests wearing one
set of numbers.

**Honest limits.**

- The lossy levels cannot run on a password-protected document, even one you
  have unlocked in the app. The platform rasterisers take bytes and no password.
  The screen disables those levels and points at Unlock rather than failing
  after rendering half the document.
- Lossless compression may achieve very little on a document that was already
  written efficiently. There is no way to know without trying, so the levels say
  what they typically achieve rather than predicting a size.
- Embedded images are not re-encoded individually — Syncfusion's Flutter API
  exposes no way to reach them. Shrinking a scan means rebuilding whole pages,
  which is why that path costs the text.
- Repair cannot recover content that is genuinely gone. If the bytes describing
  a page have been overwritten, no tool on any device can put them back, and one
  that claims to is guessing.
- Stopping a batch takes effect after the document in flight finishes. There is
  no way to abort a PDF mid-write that does not leave a truncated file behind.

- 360 unit and widget tests.

### What Phase 8 delivers

Nine tools across the boundary of the PDF format, and the first phase in which
one tool cannot run on this device.

**Five run on-device, like everything before them.**

*PDF to Image* renders each page as a JPEG or PNG at 96, 150 or 300 dpi. The
resolutions are named for what they are for and each says what an A4 page comes
out as in pixels, because the usual way to discover that forty pages at print
resolution is most of a gigabyte is a share sheet that fails.

*PDF to Text* reads the text a document contains. It says plainly, before it
runs, that a scan contains none — a photographed page holds a picture of words
and no words — and when the document turns out to have been a scan it says so
again on the result and names OCR. That single sentence is the difference between
this tool looking broken and looking honest.

*Text to PDF* typesets TXT, HTML and RTF onto A4, paginating as far as the text
goes. Line breaking is Syncfusion's own, so it is the same measurement that draws
the page and nothing overflows the margin. There is a Courier option, because a
plain-text file is very often a log or a config whose alignment carries meaning
and a proportional font destroys all of it.

*Image to PDF* binds photographs into a document. It is a second caller of the
same `imagesToPdf` the scanner has used since Phase 4, not a second
implementation — so the two cannot drift apart on how a page is sized. What it
adds is a reorderable list, because a file picker hands images back
alphabetically and that puts image 10 before image 9.

*Extract Images* recovers the pictures embedded inside a document, at the
resolution the author embedded them — the photograph in the report, not a render
of the page it sits on. Syncfusion's Flutter API cannot reach embedded images at
all, which is the same gap Phase 7 documented from the other side, so the image
streams are parsed out of the raw bytes. JPEG streams are written byte-for-byte,
so nothing is re-compressed; deflate streams are inflated, un-predicted and
re-encoded as PNG losslessly.

**Four need a conversion service.** PDF to Word, Excel and PowerPoint, and Office
to PDF. Turning a page of positioned glyphs back into an editable document is the
reverse of rendering, and the engines that do it well are large native ones that
do not run inside a phone app. The client is complete — multipart upload, polled
status, streamed download, typed failures — and points at
`AppConfig.conversionApiBaseUrl`. A build with no service configured shows a
screen saying so and naming the on-device tool that comes closest, rather than a
button that spends ten seconds failing to resolve a host.

**Non-PDF output stays out of the library.** A `.jpg`, a `.txt` and a `.docx` all
go to the output folder rather than the Files tab, which is a PDF library — forty
page renders would bury the documents it exists to show. The result sheet names
what it actually produced and hands it to the OS.

**Honest limits.**

- Rendering a page needs unencrypted bytes. The platform rasterisers take no
  password, so PDF to Image refuses an encrypted document and points at Unlock
  rather than failing part-way through. Extract Images refuses for a stronger
  reason: the image streams are ciphertext, and a JPEG passthrough would write
  files full of noise.
- Extract Images reads JPEG and deflate streams. JPEG 2000, CCITT fax, JBIG2,
  LZW, indexed palettes and unrecognised predictors are counted and reported, not
  guessed at — an image built from misread samples looks plausible and is wrong.
  Images under 8px on an edge are rules and spacers rather than pictures, and are
  skipped.
- HTML and RTF lose their formatting. Headings, bold, colour, tables and images
  become plain body text; the words, their order and their paragraphs survive
  exactly. Rendering HTML faithfully means implementing CSS, which is a browser,
  and a library that claimed otherwise would mangle it quietly instead of saying
  so.
- PDF to Text extracts text objects, not pixels. There is no OCR in this tool by
  design — that is a separate tool with a separate cost.
- The four service-backed conversions upload your file. Every other tool in the
  app runs on this device, and these four say on screen that they are the
  exception and why.
- A conversion that times out is not retried automatically. A document that
  defeated the service will defeat it again, and three attempts only means
  waiting three times as long to hear so.

- 130 further unit and widget tests, 499 in total.

### What Phase 9 delivers

Two tools that both talk to a network, and are otherwise nothing alike: one
brings documents *in* from somebody's storage provider, the other sends the
library *out* to this app's own. They share a folder and no code below the UI.

**Import from Cloud** browses Google Drive and downloads what you choose. It is
read-only — the permission requested cannot rename, move or delete anything, so
a bug in this app cannot damage a Drive. Google Docs, Sheets, Slides and Drawings
have no bytes to fetch, so they are exported as PDF, which is what printing them
would produce; a Form, a Site and a shortcut share that mime prefix, have no
printable rendering, and are shown as unsupported rather than offered as buttons
that fail.

A folder paints from a local cache the moment it is opened and says it is doing
so, then refreshes from the server. If the refresh fails with rows already
showing, the rows stay and the error appears above them — replacing a usable list
with a full-screen error takes something away from someone who has just lost
signal.

**Downloading is not importing.** A file lands in a scratch location, is copied
into app storage, and then goes through the same `LibraryRepository.import` as a
locally-picked file — same page-count read, same encryption check, same
thumbnail. A transfer that dies partway leaves nothing behind for the library to
catalogue as a real document.

**Cloud Backup** keeps the library on Firestore and Cloud Storage, and shows what
it is about to do before it does it: how many files, how many megabytes, and what
is being left out and why. Most sync screens make you press the button and find
out; the plan here is pure arithmetic over two lists, so there is no reason not
to show it.

Documents are identified by their contents, not their names. That is what lets
two devices agree about one report they have filed differently — and it is also
why there is nothing to resolve: no tool in this app edits a document in place,
so two copies can never hold different bytes under one identity. The three things
that *can* differ — favourite, tags, reading position — merge rather than
overwrite, and the screen states the cost of that rather than hiding it.

A pass never deletes anything, here or in the cloud. Deleting is a separate
button that says exactly what it does.

**Automatic backup** is a setting, and it now does something: on opening or
resuming the app, on Wi-Fi, at most every six hours, it sends up what is new. It
only ever sends — waking a phone up and pulling forty documents onto it would be
a surprise, not a feature — and it never puts a dialog in front of anyone.

**Honest limits.**

- Only Google Drive is implemented. Dropbox, OneDrive, Box and WebDAV are in the
  provider list, greyed out, saying whether the gap is a missing credential or a
  missing implementation — a user who knows the app advertises Dropbox should be
  told where it is, not left to conclude they missed it.
- iCloud Drive is not a gap credentials would close. Apple exposes no browse API
  to a third-party app; it appears inside the system file picker, which the
  ordinary Import button already opens.
- Drive's search matches whole words from the start, so "port" does not find
  "report". That is the server's behaviour and cannot be improved from here. The
  search field says so rather than leaving someone to conclude their file is
  gone.
- Shared drives are not listed. They need a second browse mode with its own
  picker, and shipping half of it would be worse than saying it is not there.
- An import is a copy, not a link. A change made in the cloud afterwards does not
  appear here.
- Drive read access is one of Google's *restricted* scopes: a public listing
  needs app verification and, past an install count, an annual security
  assessment. The narrow alternative only ever sees files this app itself
  created, which for an import browser is an empty folder — so there is no
  cheaper option, only a useless one.
- Backup refuses an anonymous or guest session. That uid is real but disposable
  — it does not survive a reinstall — so backing up to it would promise a restore
  that cannot happen, and the screen says so before anything is uploaded.
- Un-favouriting and removing a tag stay on the device that did them. There is no
  way to tell those apart from a device that has simply never heard of the
  change, and inventing a clock to guess would lose real edits.
- Stopping a pass takes effect after the document in flight finishes. The row
  that marks a document as backed up is written only once its bytes land, so a
  hard stop would leave an object in storage that nothing could find.
- Documents above the per-file ceiling (100 MB by default,
  `--dart-define=BACKUP_MAX_FILE_MB`) are named and left out rather than allowed
  to consume a whole allowance on one scan. Only PDFs are backed up.
- Automatic backup is opportunistic, not scheduled. It fires when the app comes
  to the front, so a phone that never opens the app never backs up. A real
  background scheduler is a native integration with its own permissions and its
  own failure mode on every OEM's battery saver, and it belongs in a phase with
  room for it.

- 99 further unit and widget tests, 605 in total.

### What Phase 10 delivers

Five tools over one gateway: Chat with PDF, Summarise, Translate, Quiz &
Flashcards, and Extract Tables.

**Nothing here holds a model API key.** An APK is a zip, and a key extracted
from one spends the developer's money until somebody notices. It would also make
the premium gate client-side, which is to say not a gate. So the app talks to a
service, and the service decides both what the model is asked and whether this
user may ask it. A build with no `AI_API_BASE_URL` shows the same honest "not in
this build" screen the Office conversions and the cloud tools use.

**The words go up; the PDF does not.** Text extraction runs on this device with
the Phase 8 engine, so what leaves the phone is the document's words — not its
fonts, not its layout tables, and not the scanned signature on page one.

**Upload once, ask many.** The obvious design sends the document with every
question, and it is wrong twice over: the user re-uploads a report on every
follow-up, and the service re-reads it. Instead the document is prepared once
and every turn refers to a handle, so a second question runs against a warm
cache for a fraction of the first. The cost is stated rather than hidden — a
handle expires, and a conversation resumed the next morning re-prepares.

**Citations are destinations.** An answer's sources come back as page ranges, so
a chip under a reply opens the reader *at that page*. That is what makes "chat
with a PDF" worth building in a PDF app rather than in a chat app: the user can
check the answer instead of trusting it. The viewer gained an
`initialPage` for exactly this.

**A refusal is not a failure.** When the model declines, the turn ends with the
reason stated and no retry button — pressing "try again" on a refusal only spends
the user's allowance to be told no twice. A failure that interrupts an answer is
different and looks different: the half-written text stays on screen with the
error beneath it, rather than vanishing into a snackbar.

**Honest limits.**

- **No document is chunked, and that is deliberate.** Current models take a
  million tokens of context; a three-hundred-page report fits several times over.
  Splitting it up and retrieving pieces would build a worse search engine than
  simply handing over the whole document, and would introduce a failure mode —
  the right passage not retrieved — that does not otherwise exist.
- Answers cite or they parse, never both. Citations attach to spans of free
  text, and a schema-constrained answer has no free text to attach them to, so
  the request cannot ask for both. Chat and Summarise cite; Quiz and Extract
  Tables are validated against a schema. The split is per tool and the screens
  say which they are.
- A scan has nothing to ask about. A photographed page holds a picture of words,
  so these tools report that and name OCR rather than letting a model be asked
  about an empty document and answer confidently.
- The app estimates no token counts. Every client-side estimator uses a
  different tokeniser than the model, so an estimate is wrong by an unknown
  margin — and a wrong estimate that *blocks* a request is worse than none. The
  service decides what it can take.
- Translate produces text, not a translated PDF. Layout, tables and figures do
  not survive; the words, their order and their paragraphs do.
- Extract Tables is inference. A PDF table is lines and positioned text, not a
  table, and merged cells, multi-line rows and tables split across a page break
  are where it goes wrong — check the CSV against the page before building on it.
- Chat answers only from the document. Where it does not say, the answer should
  be that it does not say. That is a property of how the service prompts the
  model, not something the app can enforce.

- 79 further unit and widget tests, 684 in total.

### What Phase 11 delivers

The 14 tools flagged `isPremium` since Phase 1 finally mean something, and the
three free-tier ceilings defined in `AppConstants` are finally read.

**One gate, asked in one place.** `Entitlement.blockFor` takes the facts and
returns a reason. It is pure and total, so the tool host, the action bar and the
paywall all ask the same question and cannot disagree about the answer — which
is exactly how a tool ends up free on the grid and paid at the point of use.

**Four blocks, four different screens.** A paid tool, a spent daily allowance, an
oversized document and an oversized batch are not the same problem, and only one
of them is solved by paying. Collapsing them into "upgrade to Pro" would put a
paywall in front of a limit the user could have worked around — so the size and
batch blocks name the workaround (split it, run smaller groups) and the quota
block says when it comes back.

**The paid-tool gate runs before the screen is built.** Letting someone pick a
document, set six options and press Go before saying the tool is paid wastes
their time to make the same point.

**The allowance is spent on delivery, not intent.** `PdfJobController`
decrements only after a run succeeds. Charging for work that failed — or that
the gate refused — is the kind of thing that shows up in reviews.

**The quota resets by noticing, not by a timer.** The date is stored with the
count, so the rollover happens whether or not the app was open at midnight, and
it is local midnight because "resets tomorrow" has to mean the user's tomorrow.

**Prices come from the store, never from the app.** Currency, symbol placement,
tax inclusion and digit grouping differ by storefront; a price this app formats
is a price that is wrong in somebody's country. Restore sits beside Buy rather
than buried, because it is what someone reaches for after changing phone.

**Notifications are local and are about your work.** One notification: the long
job you walked away from has finished. It fires only when notifications are on,
the app is in the background, and the job ran long enough that leaving was
plausible — a banner for something already on screen is what gets an app's
notifications turned off wholesale. The permission is requested at the toggle,
not at start-up, because Android asks once and an unexplained prompt on first
launch is the one everyone denies.

**Honest limits.**

- Receipts are verified on-device. There is no server to validate against, so a
  rooted phone can defeat the check. What that unlocks is tools that already run
  locally — the capabilities that cost real money per use (the conversion
  service, the AI gateway, cloud backup) are gated by their own backends, which
  do not trust this client.
- Pro unlocks tools, not services. A build with no `AI_API_BASE_URL` still shows
  "not in this build" for the AI tools whether or not you have paid, and the
  paywall says so before you buy rather than after.
- Entitlement does not sync across platforms. A purchase made on Android
  restores on Android; buying on iOS is a separate transaction. Cross-platform
  entitlement needs a server, which this app deliberately does not have.
- Subscriptions are managed in the store, not in the app — cancelling and
  refunding both happen there, and the paywall says so.
- Push notifications are not implemented. Only local job notifications ship
  here, and Phase 12 removed the unused `firebase_messaging` dependency that
  was standing in for the idea.

- 48 further unit and widget tests, 732 in total.

### What Phase 12 delivers

Nothing new to press. What this phase changed is what the binary contains, what
it sends, and what the test suite is able to see.

**The type face is in the binary.** `google_fonts` fetched Inter over the
network on first launch and fell back to the platform font while it did, so the
first screens a new user saw were laid out with the wrong metrics and re-laid
out a moment later — on the connection some of those users do not have. The four
weights are bundled, runtime fetching is off, and a weight requested but not
bundled is now a test failure rather than a fallback face nobody notices.

**Ten dependencies left.** Two renderers for artwork that was never drawn, a
second file picker, an image codec nothing called, a network image cache in an
app that loads no network images, and three Firebase SDKs — Messaging, Remote
Config, Performance — declared through earlier phases and never used. An unused
dependency is not free: it is download size, plugin registration on every cold
start, and on Android a merged manifest that grows entries nobody wrote down.
`test/core/dependency_hygiene_test.dart` fails when a declared package stops
being imported, so the list cannot quietly grow back.

Two of them turned out not to be unused, and only a release build said so:
`isar_community_flutter_libs` is what puts libisar in the bundle, and
`cupertino_icons` supplies a font the Cupertino widgets the theme pulls in
reference. Both are back, with the reason written beside them.

**The app no longer backs itself up.** Android's Auto Backup was on by default,
which meant every document a user had imported or produced was being copied into
their Google Drive, against their personal quota, with nothing in the app saying
so — while the app has its own backup feature that names what it uploads and
asks first. It is off on every API level, and the platform's copy would have
been broken anyway: it carries the encrypted secure-storage blob, whose key
lives in the device's keystore and does not travel.

**Cleartext is refused.** Both gateway base URLs are `--dart-define`s, so the
transport is chosen by whoever types the build command, and an `http://` one
copied from a service's getting-started page works well enough that nothing
surfaces it — while every page uploaded for conversion crosses the network
readable. A release build now treats a non-HTTPS gateway as unconfigured, and
Android's network security config refuses it below that. Debug builds may still
reach a gateway on a development machine, scoped to loopback.

**Two contrast defects, found by measuring rather than looking.** White on the
end of the premium gradient was 3.15:1, on the purchase button. The light
theme's error red was 3.9:1 in both directions — as error text on a surface and
as the fill behind white text in an error snackbar. Neither is visible in a
colour pair anyone reviews: one is a gradient, and the other only fails once you
check both roles. Both are fixed and both ratios are recomputed by a test.

Flutter's `textContrastGuideline` is *not* what checks them. It averages the
pixels inside each text node, so a short line of small text is dominated by its
antialiased edges — it reports 1.94:1 for a pairing that is really 6.3:1, and
passes the same pairing when the string is long enough to wrap. Taking it at
face value means either ignoring its failures, which is how a real one gets
through, or lightening a colour that was never the problem. The tap-target and
labelling guidelines are exact and are used; contrast is computed from the
tokens.

**Goldens, per component and per breakpoint.** 20 of them, in both brightnesses,
at a phone and a tablet width, rendering the real Inter and the real icon font.
This app has already shipped the defect they exist for: `ListTile` titles
painted white on white, so every tool name was a blank row, with every widget
test passing because finding text by its string does not care what colour it is
painted. They are tagged `golden` and verified by their own CI job on Windows,
since text rasterises differently per platform and a golden is only meaningful
against the machine that recorded it.

**The release build was run, not assumed**, and three times it caught something
no other check could. An XML comment in the new network security config
contained a literal `--dart-define`, which XML forbids inside a comment: nothing
in `flutter analyze` or the test suite reads those files, so the first report was
AAPT2 sixteen minutes into a Gradle build, naming an intermediate file in
`build/`. Removing `cupertino_icons` produced a font warning rather than an
error, which is how it was established that the package is not unused. Both now
have a test in `test/release/` that fails in a second instead.

The third is the one that cost a deliverable. An `integration_test` suite was
written against `bootstrap` — the start-up check every other suite is
structurally unable to make, since they all replace the platform with a fake —
and adding the dependency breaks `flutter build appbundle --release`: the
generated plugin registrant references a dev-dependency plugin that the release
variant correctly excludes from its classpath. Flutter has the filter for it and
does not apply it on this path in 3.44.8. A build that ships outranks a test that
runs, so the dependency and the suite are both out, and
[`docs/release.md`](docs/release.md) records what to check by hand instead and
what to try on a later Flutter.

**Honest limits.**

- **Nothing automatically checks that the app starts.** Every suite here runs
  against a fake platform. The one that would not is above, and it is out.
  Installing the artefact on a clean device is the last line of the release
  checklist and it is a person doing it.
- The goldens cover components, not screens. A screen needs the whole provider
  graph stood up; what it lays out is covered by its widget tests or by nothing.
- The privacy manifest and the data-safety answers are written from what the
  code does. Nothing verifies that claim automatically — a test checks the file
  is well formed and reaches the app bundle, which is a different question.
- Receipts are still verified on-device, and the entitlement still does not sync
  across platforms. Neither is a hardening problem; both need a server.
- Searching the library does not look inside a scan, and a comment in
  `IsarLibraryRepository` said it did. The comment is corrected rather than the
  behaviour: `contentKeywords` is indexed and nothing writes to it, and
  connecting the two collections is a feature decision rather than a release
  one. `OcrRepository.fileIdsMatching` is the half of it that exists.

- 63 further tests — 43 unit and widget, 20 golden — for 795 in total.

---

## Running it

```bash
flutter pub get
dart run build_runner build      # generates the Isar schemas
flutter run
```

Firebase is optional. Without it the app runs with a local guest session and no
telemetry — see [`docs/firebase_setup.md`](docs/firebase_setup.md) to enable
accounts, sync and crash reporting.

### Windows: project and pub cache on different drives

`android/gradle.properties` sets `kotlin.incremental=false`. The Kotlin
incremental compiler stores cache paths relative to the module root and throws
`this and base files have different roots` when a plugin's Kotlin source sits
under `C:\Users\…\Pub\Cache` while the project lives on `D:\`. Delete that line
if both are on the same drive — incremental Kotlin builds are noticeably faster.

### Flavours

```bash
flutter run --dart-define=FLAVOR=development
flutter build apk --release --dart-define=FLAVOR=production
```

Non-production builds show a corner ribbon and suppress analytics.

### Build-time configuration

Everything below is optional; a build that defines none of it says so on the
screens concerned rather than offering buttons that cannot work.

| Define | Effect |
| --- | --- |
| `CONVERSION_API_BASE_URL` | Lights up the four Office conversions |
| `AI_API_BASE_URL` | Lights up the five AI tools. No model API key goes in the app — the service holds it |
| `BACKUP_MAX_FILE_MB` | Per-file backup ceiling; defaults to 100 |
| `DROPBOX_CLIENT_ID`, `ONEDRIVE_CLIENT_ID`, `BOX_CLIENT_ID`, `WEBDAV_BASE_URL` | Credentials for backends the app does not implement yet — recorded so the provider list can say which of the two things is missing |

**Both gateway URLs must be HTTPS in a release build.** The transport is chosen
by whoever types the build command, and an `http://` URL taken from a service's
own getting-started page works well enough that nothing surfaces it — while
every page uploaded for conversion crosses the network readable. A release build
treats a non-HTTPS gateway as unconfigured; a debug build accepts one, so a
gateway running on a development machine can be worked against.

Pro is sold through the platform stores and needs no define — the products are
configured in Play Console and App Store Connect under the ids in
`PremiumProduct`. A build whose store has none shows the paywall's honest
unavailable state.

Google Drive and cloud backup have no define of their own: both ride on the
credentials a configured Firebase project already carries, so making them
separate switches would only let the two disagree. See
[`docs/firebase_setup.md`](docs/firebase_setup.md) — Drive additionally needs its
API enabled and its scope added to the OAuth consent screen.

Signing, store configuration, the data-safety answers and the pre-flight
checklist are in [`docs/release.md`](docs/release.md).

### App icons

`icon.png` at the repository root is the source for every launcher and
notification icon on both platforms. Replace it and run:

```bash
python tool/generate_app_icons.py
```

The script is not a resizer — it fills the artwork's corners so iOS's mask has
no white to expose, insets the Android adaptive foreground to 68dp so a circular
mask cannot crop the wordmark, builds a background layer that matches the
artwork's own edge colours, and draws the separate monochrome glyph Android
needs for the status bar. `test/release/app_icons_test.dart` checks the output.

---

## Project layout

See [`docs/architecture.md`](docs/architecture.md) for the full map and the
rules that keep the layering honest. In short:

```
lib/core/       design system, error model, router, services, DI, widgets
lib/database/   Isar service and entities
lib/features/   one folder per feature: domain / data / providers / presentation
```

---

## Notable dependency decisions

Four deviations from the obvious choice, each forced by a real conflict rather
than preference:

- **`isar_community` instead of `isar`.** Upstream Isar 3.1.0 is abandoned and
  its generator pins `analyzer <7`, which cannot resolve against Dart 3.12. The
  community fork is API-compatible.
- **No Riverpod codegen.** `riverpod_generator` and `riverpod_lint` currently
  pin `riverpod <=3.1.0` and need an analyzer range that conflicts with
  `isar_community_generator`. Providers are written by hand; Riverpod's manual
  API is fully supported and nothing is lost but the shorthand.
- **`file_picker` on the 12.x beta.** Versions 8.3.3–11.x require `win32 ^5.9`,
  which cannot coexist with the `win32 ^6` that `share_plus` and
  `package_info_plus` depend on. Only the unused Windows implementation is
  affected on a mobile target.
- **`google_fonts` with fetching turned off.** Kept for its type scale and
  metrics, used purely as a loader for the four Inter files under
  `assets/fonts/`. The package is normally chosen for the opposite reason — not
  shipping the font — and here that is the property being removed.

Every other dependency is imported by something in `lib/`, and
`test/core/dependency_hygiene_test.dart` fails when that stops being true. The
two that cannot be imported — `isar_community_flutter_libs`, which ships
libisar, and `cupertino_icons`, which ships a font the Cupertino widgets the
theme pulls in reference — are named there with the reason. Both were found by
removing them: one broke at run time, the other produced a build warning, and
neither showed up in `flutter analyze`.

---

## Honest limits

Some things cannot be done well entirely on-device in Flutter. They are marked
in the tool catalog with `requiresNetwork: true` and will be implemented against
a conversion service rather than pretended:

| Feature | Reality |
| --- | --- |
| Merge, split, rotate, organise, crop, watermark, protect, redact, sign | Fully on-device |
| Scan | On-device, via each platform's own document scanner |
| OCR | On-device via ML Kit; the searchable text layer is Latin-only for now |
| Searching *inside* a scan from the library | Not wired up. OCR text is stored and is searchable in the viewer, but the Files tab searches names, titles, authors and tags only — the library filter is synchronous and the recognised text lives in another collection. `OcrRepository.fileIdsMatching` is the half of it that exists |
| Compress, repair, batch | On-device; shrinking a scan means rebuilding pages as images, which costs the text |
| PDF → Word / Excel / PowerPoint | Needs a server-side engine or a commercial SDK for acceptable fidelity |
| Cloud import | Google Drive only; the other providers need their own app registration and an implementation |
| Cloud backup | Firestore and Cloud Storage, scoped to a durable account — a guest session has nowhere to restore from |
| Chat, summarise, translate, quiz, extract tables | Need a model. The app sends the document's text to a gateway and holds no API key of its own |
| Editing existing PDF *text* | Not practical with open libraries; requires Apryse or PSPDFKit |

---

## Testing

```bash
flutter test --exclude-tags golden    # 775 unit and widget tests
flutter test --tags golden            # 20 goldens
flutter test --coverage --exclude-tags golden
flutter analyze --fatal-infos
```

Goldens are separated because they are platform-specific artefacts. Text
rasterises differently on Linux and Windows, so a file recorded on one fails on
the other for reasons that have nothing to do with the change being reviewed —
these were recorded on Windows and CI verifies them in a `windows-latest` job.
After an intended visual change:

```bash
flutter test --tags golden --update-goldens
```

The images live in `test/golden/goldens/` and are committed. `flutter test`
writes the actual render, the expected file and a masked difference into
`test/golden/failures/` for every mismatch; that directory is ignored.

Nothing here starts the real app. Every suite above replaces the platform with
a fake, which is what makes them fast and what makes them unable to see a native
library missing from the bundle, an Isar schema that will not open on the
device's file system, or a plugin whose registration throws — each of which is a
crash on first launch. Installing a release artefact on a clean device is the
check for those, and it is a manual one; see
[`docs/release.md`](docs/release.md).
