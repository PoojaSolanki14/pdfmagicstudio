<div align="center">

<img src="screenshots/app_icon.webp" width="110" alt="PDF Magic Studio icon" />

# PDF Magic Studio

**Every PDF tool in one app — merge, split, compress, convert, scan, sign and protect documents without leaving your phone.**

40+ tools, and everything that can run on your phone does — your documents are not uploaded to do the everyday jobs.

![Flutter](https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/State-Riverpod%203-0B7285)
![Firebase](https://img.shields.io/badge/Firebase-Auth-FFCA28?logo=firebase&logoColor=black)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![Tests](https://img.shields.io/badge/tests-775%2B-success)
![Version](https://img.shields.io/badge/version-1.0.0-blue)
![License](https://img.shields.io/badge/license-All%20rights%20reserved-red)

### [⬇️ Download the APK](apk/PdfMagicStudio-v1.0.0-arm64.apk)

</div>

---

## 📑 Contents

1. [Screenshots](#-screenshots)
2. [Features](#-features)
3. [Download & install the APK](#-download--install-the-apk)
4. [How to use the app](#-how-to-use-the-app)
5. [Free, account and Pro](#-free-account-and-pro)
6. [Tech stack](#-tech-stack)
7. [Build it from source](#-build-it-from-source)
8. [Project structure](#-project-structure)
9. [FAQ & troubleshooting](#-faq--troubleshooting)

---

## 📸 Screenshots

| Welcome | Sign in | Home | Tools — Organise | Tools — Convert |
|:---:|:---:|:---:|:---:|:---:|
| <img src="screenshots/pdf_studio_1.webp" width="160" /> | <img src="screenshots/pdf_studio_2.webp" width="160" /> | <img src="screenshots/pdf_studio_3.webp" width="160" /> | <img src="screenshots/pdf_studio_4.webp" width="160" /> | <img src="screenshots/pdf_studio_5.webp" width="160" /> |
| **Tools — Edit & Sign** | **Tools — Scan & AI** | **Merge PDF** | **PDF reader** | **Files library** |
| <img src="screenshots/pdf_studio_6.webp" width="160" /> | <img src="screenshots/pdf_studio_7.webp" width="160" /> | <img src="screenshots/pdf_studio_8.webp" width="160" /> | <img src="screenshots/pdf_studio_9.webp" width="160" /> | <img src="screenshots/pdf_studio_10.webp" width="160" /> |

---

## ✨ Features

### 📂 Organise
| Tool | What it does |
|---|---|
| **Merge PDF** | Combine several PDFs into one, in any order |
| **Split PDF** | Break one PDF into several by page range or interval |
| **Organise Pages** | Reorder, rotate, duplicate and delete pages visually |
| **Delete / Extract Pages** | Remove pages, or save a selection as a new document |
| **Rotate / Crop** | Turn pages 90°, 180° or 270°, trim margins |
| **Page Numbers / Header & Footer** | Stamp numbering, dates or running text on every page |

### 🔄 Convert
| Tool | What it does |
|---|---|
| **Image to PDF** | Turn photos into a single, page-sized PDF |
| **PDF to Image** | Export every page as JPG or PNG |
| **PDF to Text / Text to PDF** | Pull the text out, or typeset a TXT, RTF or HTML file as a PDF |
| **PDF ↔ Word / Excel / PowerPoint** | Office conversions *(Pro, needs a conversion server — see [limits](#-free-account-and-pro))* |

### ⚡ Optimise
| Tool | What it does |
|---|---|
| **Compress PDF** | Shrink file size with a quality you choose |
| **Repair PDF** | Rebuild a damaged or unreadable document |
| **Edit Metadata** | Set title, author, subject and keywords |
| **Batch Process** | Run one operation across many files at once *(Pro)* |

### ✍️ Edit & Sign
| Tool | What it does |
|---|---|
| **Annotate** | Highlight, underline, draw and add notes |
| **Draw & Shapes** | Freehand ink, arrows, rectangles and circles |
| **Add Text** | Place new text boxes anywhere on a page |
| **Sign PDF** | Draw, scan or reuse a saved signature |
| **Fill Forms** | Complete PDF form fields and save |
| **Watermark** | Stamp text or an image across every page |

### 🔒 Security
| Tool | What it does |
|---|---|
| **Protect PDF** | Encrypt with AES and set a password |
| **Unlock PDF** | Remove a password you already know |
| **Set Permissions** | Control printing, copying and editing *(Pro)* |
| **Redact** | Permanently black out sensitive content *(Pro)* |

### 📷 Scan & capture
| Tool | What it does |
|---|---|
| **Scan Document** | Capture pages with automatic edge detection |
| **OCR** | Make a scanned PDF searchable and selectable (on-device, Latin script) |
| **Extract Images** | Pull every embedded image out of a PDF |

### 🤖 AI tools *(Pro, need an AI server)*
**Chat with PDF**, **Summarise**, **Translate**, **Quiz & Flashcards**, **Extract Tables**

### 📁 Files & reader
- A document **library**: import, search, tag, favourite and rename files, with page thumbnails
- **Recent / Favourites / Scans** filters, grid or list view
- A full-screen **PDF reader** that remembers where you stopped
- **Share** or **open** any result in another app
- **Light & dark theme**, phone and tablet layouts

---

## 📲 Download & install the APK

> **Requirements:** an Android phone running **Android 7.0 (Nougat) or newer** with a **64-bit (arm64) processor** — that is almost every phone sold since 2017.

> The APK is built for arm64 only, because a version for every processor type is over GitHub's 100 MB file limit.

### Step 1 — Download

- Open this repository on your phone and tap **[`apk/PdfMagicStudio-v1.0.0-arm64.apk`](apk/PdfMagicStudio-v1.0.0-arm64.apk)**, then tap **Download** (the ⬇️ "Download raw file" button on the right).
- Or download it on a computer and send it to your phone (USB cable, Google Drive, WhatsApp to yourself, etc.).

### Step 2 — Allow installs from your browser / file manager

Android blocks apps that don't come from the Play Store until you allow it once:

1. Open the downloaded file (from your **notifications** or the **Downloads** folder).
2. If you see *"For your security, your phone is not allowed to install unknown apps from this source"*, tap **Settings**.
3. Turn on **Allow from this source**, then press **Back**.

> On Xiaomi / Redmi / POCO phones this is under **Settings → Privacy protection → Special permissions → Install unknown apps**.
> On Samsung phones: **Settings → Apps → ⋮ → Special access → Install unknown apps**.

### Step 3 — Install

1. Tap **Install**.
2. If **Google Play Protect** shows *"App scanned / unknown developer"*, tap **More details → Install anyway**. This appears for any app that isn't on the Play Store.
3. Tap **Open** — PDF Magic Studio is ready. 🎉

---

## 🧭 How to use the app

### 1. Get started
Swipe through the welcome screens (or tap **Skip**), then choose:
- **Continue with Google** or **Continue with email** — a free account, no daily limit
- **Continue as guest** — start straight away; guests get 5 free operations a day

### 2. Add your documents
Open the **Files** tab and tap **+ Import** to pick PDFs (or images) from your phone. Imported files appear in your library with a thumbnail. Use the **Recent**, **Favourites** and **Scans** chips to filter, and the 🔍 icon to search.

### 3. Read a PDF
Tap any file to open it in the reader. Swipe between pages, tap ⭐ to favourite it, and use the ⋮ menu for more options. The app remembers the page you were on.

### 4. Use a tool
1. Open the **Tools** tab (or a **Quick tool** on the Home tab).
2. Pick a tool — use the category chips (**Organise, Convert, Optimise…**) or type in **Search tools, formats or actions**.
3. Choose the document(s) from your library.
4. Set the options and tap the main button (for example **Merge into one PDF**).
5. The new file is saved in your library — open it, share it, or keep working on it.

**Example — merge two PDFs:** Tools → **Merge PDF** → pick both files → drag the ☰ handles to change the order → **Merge into one PDF**.

### 5. Scan a paper document
Tools → **Scan Document** → point the camera at the page; edges are found automatically. Add more pages, then save. Run **OCR** on the scan to make its text searchable and copyable.

### 6. Sign a document
Tools → **Sign PDF** → choose the file → draw your signature (or reuse a saved one) → place and resize it on the page → save.

### 7. Protect a document
Tools → **Protect PDF** → choose the file → set a password → save. Use **Unlock PDF** later to remove a password you know.

### 8. Settings
The **Settings** tab shows your account, how many free operations you have left today, theme options, and app information.

---

## 💎 Free, account and Pro

| | Guest | Free account |
|---|---|---|
| Everyday tools (merge, split, compress, sign, scan, OCR…) | ✅ 5 operations a day | ✅ No daily limit |
| File size | Up to 25 MB | No limit |
| Batch | Up to 3 files | No limit |
| Pro tools (Batch, Permissions, Redact…) | 🔒 | ✅ Included — Pro comes with a free account |

**Honest limits of this build:**
- **Office conversions** (PDF ↔ Word / Excel / PowerPoint) and the **AI tools** need a separate server. This APK has none set up, so those screens say the tool isn't available rather than pretending to work.
- **Cloud backup** needs Firestore and Cloud Storage, which are not switched on for this build. **Import from Cloud** supports Google Drive only.
- Editing the *existing* text inside a PDF isn't supported — add new text boxes with **Add Text** instead.

---

## 🛠 Tech stack

| Layer | Technology |
|---|---|
| UI | **Flutter 3.44** (Material 3), custom design system, bundled **Inter** font, `flutter_animate` |
| State management | **Riverpod 3** (hand-written providers) |
| Navigation | **go_router** with a stateful 4-tab shell and a tablet navigation rail |
| Local database | **Isar** (`isar_community`) for the document library, tags and history |
| PDF engine | **Syncfusion PDF** (edit, merge, encrypt…), Syncfusion PDF Viewer & Signature Pad, `printing` for rendering |
| Scanner & OCR | `cunning_document_scanner`, **Google ML Kit** text recognition (on-device) |
| Authentication | **Firebase Auth** — Google, email, guest |
| Firebase extras | Firestore & Storage (cloud backup), Analytics, Crashlytics, App Check |
| Other | `file_picker`, `share_plus`, `open_filex`, `flutter_secure_storage`, `local_auth`, `flutter_local_notifications` |
| Quality | Strict lints, **775+ unit & widget tests** and **20 golden tests**, GitHub Actions CI |

Work on big files runs on a background **isolate** with progress updates, so the app never freezes.

---

## 🧑‍💻 Build it from source

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.44+ (Dart 3.12+)
- Android Studio or VS Code with the Flutter extension
- An Android phone (USB debugging on) or an emulator

### Run in debug mode

```bash
git clone https://github.com/PoojaSolanki14/pdfmagicstudio.git
cd pdfmagicstudio
flutter pub get
dart run build_runner build      # generates the Isar schemas
flutter run
```

> `android/app/google-services.json` is not in the repository. Add your own (see below) or the Android build will not find its Firebase configuration. See [docs/firebase_setup.md](docs/firebase_setup.md).

### Useful commands

```bash
flutter analyze --fatal-infos                 # static analysis
flutter test --exclude-tags golden            # unit & widget tests
flutter test --tags golden                    # golden (screenshot) tests
flutter build apk --release --target-platform android-arm64
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.
Release signing is read from `android/key.properties` (git-ignored) — see [docs/release.md](docs/release.md).

### Optional build settings

| `--dart-define` | Effect |
|---|---|
| `FLAVOR=development` | Shows a corner ribbon and turns analytics off |
| `CONVERSION_API_BASE_URL` | Turns on the Office conversions (must be HTTPS in release) |
| `AI_API_BASE_URL` | Turns on the AI tools — the server holds the API key, never the app |

### Using your own Firebase project

1. Create a Firebase project and register an Android app with package name `com.pdfmagicstudio.pdf_magic_studio`.
2. Run `flutterfire configure` and put `google-services.json` in `android/app/`.
3. Enable **Google** and **Email/Password** sign-in and add your signing SHA-1.
4. For cloud backup, enable Firestore and Storage and deploy rules.

Full details — every phase, the architecture rules, dependency decisions and testing — are in **[docs/DEVELOPER_GUIDE.md](docs/DEVELOPER_GUIDE.md)** and **[docs/architecture.md](docs/architecture.md)**.

---

## 📁 Project structure

```
pdfmagicstudio/
├── apk/                      # Ready-to-install release APK (arm64)
├── screenshots/              # Images used in this README
├── lib/
│   ├── main.dart             # Entry point and bootstrap
│   ├── core/                 # Design system, router, error model, services, shared widgets
│   ├── database/             # Isar service and entities
│   └── features/             # One folder per feature (domain / data / providers / presentation)
│       ├── authentication/   ├── files/          ├── viewer/
│       ├── tools/            ├── pdf_operations/ ├── convert/
│       ├── optimise/         ├── annotations/    ├── overlays/
│       ├── security/         ├── scanner/        ├── ocr/
│       ├── intelligence/     ├── cloud/          ├── premium/
│       ├── home/             ├── settings/       └── onboarding/ …
├── assets/fonts/             # Inter font
├── test/                     # Unit, widget and golden tests
├── tool/generate_app_icons.py# Generates every launcher icon from icon.png
├── .github/workflows/ci.yml  # Continuous integration
└── docs/                     # Developer guide, architecture, Firebase setup, release checklist
```

---

## ❓ FAQ & troubleshooting

**"App not installed" or "There was a problem parsing the package"**
Your phone may be 32-bit (this APK is arm64 only), or an older copy signed with a different key is installed — uninstall it first and try again.

**Play Protect warns about the app**
This is normal for apps installed outside the Play Store. Tap **More details → Install anyway**.

**"That is today's free operations used"**
Guests get 5 operations a day, refilled at midnight. Sign in with a free account to remove the limit.

**"That document is password protected"**
Run **Unlock PDF** with the password first, then use the other tool.

**A tool says it isn't available**
The Office conversions and AI tools need a server that this build doesn't have — see [Free, account and Pro](#-free-account-and-pro).

**Where are my output files?**
Every result is added to the **Files** library. Use **Share** to send it or save it somewhere else.

---

## 📜 License

**Copyright © 2026 Pooja Solanki. All rights reserved.**

You are welcome to **view** this code and **install the app** for personal use. You may **not** copy, modify, reuse, publish, sell or submit this project (or any part of it) as your own without written permission. See [LICENSE](LICENSE) for the full terms.

---

<div align="center">

Made with ❤️ using Flutter by **[Pooja Solanki](https://github.com/PoojaSolanki14)**

</div>
