# Cephalo

Cephalo is a Flutter desktop application for patient records, lateral
cephalometric analysis, longitudinal session comparison, and report export.
It is a research and education tool, not a medical device or a substitute for
professional clinical review.

# 🎥 App Video Demo and Prototype and technical docs

**[Open the Google Drive folder](https://drive.google.com/drive/folders/1gyAQcYXdeG55oEM6entHmm_mzJUZKcRk?usp=drive_link)** to see the app video demo and prototype.

## Quick start

The project uses the Dart SDK constraint `^3.11.0` from `pubspec.yaml`.
From the repository root:

```powershell
flutter pub get
flutter run -d windows
```

The sanitized GitHub copy excludes the local demo radiograph even though the
Flutter manifest references it. A fresh clone needs an approved replacement
at `assets/images/radiograph.png` (or a manifest/code update) before building.
The ONNX model assets use Git LFS; install Git LFS before cloning to retrieve
them.

The AI model files are bundled under `assets/models`; in-app landmark
inference runs through the Flutter ONNX Runtime plugin. A separate Python
inference server is not required to run an analysis.

## Features

- **Patient Archive:** create, search, update, and remove patient records;
  review sessions, measurements, findings, and source images.
- **AI Analysis:** select a radiograph, detect 29 landmarks with the bundled
  ONNX model, review calculated angles and geometry warnings, and save a
  session. The default model is `md29b` with a fixed 768 x 768 model input.
- **Session comparison:** align stable cranial-base landmarks and summarize
  changes between sessions. Distances are in pixels unless image calibration
  is available.
- **Reports:** preview saved reports and export a local PDF copy.
- **Reference assistants:** deterministic summaries are produced from the
  structured analysis data. A standalone thesis Q&A widget/client is also
  present, but is not currently mounted in the main UI. When wired in, it
  expects a local RAG service at `127.0.0.1:8001` and three configured PDF
  references, with source/page information in responses.

The Aariz/CEPHA29 research dataset contains 1,000 lateral cephalograms from
seven imaging devices, with expert annotations for 29 landmarks and cervical
vertebral maturation (CVM) stages. This app uses the landmark task; it does
not implement CVM-stage classification or claim validation on the full Aariz
dataset. See [the LaTeX technical report](docs/technical_report.tex) for the
repository scope, architecture, limitations, and references.

## Architecture

| Location | Responsibility |
| --- | --- |
| `lib/core/` | Shared theme/constants, SQLite setup, file storage, app state, and widgets |
| `lib/features/ai_analysis/` | Image selection/preprocessing, ONNX inference, landmark and angle review, RAG clients, and session comparison |
| `lib/features/patient_archive/` | Patient, session, and comparison screens and data repositories |
| `lib/features/reports/` | Report preview, repository, and PDF generation |
| `assets/images/` | App logo and bundled demonstration radiograph |
| `assets/models/` | Bundled cephalometric ONNX model variants |
| `test/` | Database, widget, image/landmark parity, comparison, and report tests |
| `tool/parity/` | Development script for generating cross-language reference fixtures |
| `transform/` | Python compatibility, angle-audit, benchmark, and comparison utilities |
| `docs/technical_report.tex` | LaTeX technical report and bibliography |
| `android/`, `ios/`, `linux/`, `macos/`, `web/`, `windows/` | Flutter platform host projects |

SQLite is initialized for desktop through `sqflite_common_ffi`. The database
and managed radiograph files are kept under the platform application-support
directory. PDF exports are written under the application-documents directory
in `odf_ai_reports/`. See the technical report for persistence and data-flow
details.

## Development checks

```powershell
flutter test
flutter analyze
```

## Platform and research limitations

- Native image selection is implemented for Windows, macOS, and Linux. The
  web fallback does not support image selection or model analysis. Android and
  iOS host projects are present, but this repository does not claim those
  targets are fully supported.
- The default ONNX model expects 768 x 768 input. Other input shapes require a
  separately exported or trained compatible model.
- The bundled model metadata identifies the Hugging Face model repository and
  a pinned revision; the code labels the model license as CC BY 4.0.
- Angle ranges are advisory metadata. Calibration and geometry warnings must
  be reviewed by a qualified professional.
- The thesis Q&A widget is not currently connected to the main page. Its
  optional service requires a separate local RAG setup and Gemini credentials;
  that companion project and the reference PDFs are not included in this
  sanitized GitHub snapshot. Do not commit API keys or patient/reference data.
- This snapshot omits the local demonstration radiograph and parity fixture
  data. Restore approved, non-identifying assets before running demo-image or
  image-parity workflows; the model and logo assets remain included. The
  image-parity tests need their local fixture files.

## References

- Aariz dataset and CEPHA29 papers, dataset source, and challenge code are
  listed with full citations in [the technical report](docs/technical_report.tex).
- Bundled model source: [MuhammadNabeelSh/cephalometry-landmarks](https://huggingface.co/MuhammadNabeelSh/cephalometry-landmarks).
