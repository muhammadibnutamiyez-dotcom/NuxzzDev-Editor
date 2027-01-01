# NuxzzDev Editor
![logo](assets/logo.png)

Code editor untuk Android (7.0+), dibuat dengan Flutter dan CodeMirror 6.

## Fitur
Syntax highlighting banyak bahasa, tab, auto save, undo/redo, find & replace, code folding, file/folder (buat, ganti nama, hapus, impor, ekspor file), tema dark/AMOLED/light, terminal shell Android, live preview HTML.

## Screenshots
Belum ada.

## Instalasi
Unduh APK dari halaman Releases, lalu izinkan instalasi dari sumber tersebut.

## Build
GitHub Actions: push ke `main` (tes) atau tag `v1.7.0` (rilis). Isi secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.
Lokal: jalankan langkah yang sama dengan `.github/workflows/android-build.yml`.
Bundel editor: sumber di `js/editor.js`, dibangun dengan esbuild ke `assets/editor/editor.js`.

## Requirements & dependencies
Flutter stable, Java 17; webview_flutter, path_provider, file_picker.

## Arsitektur
`lib/home.dart` (UI, file), `lib/terminal.dart` (shell), `js/editor.js` (engine editor).

## Keterbatasan
- Terminal tanpa PTY: program interaktif (vim, top) tidak jalan. Node, Python, PHP tidak tersedia bawaan.
- Workspace berada di penyimpanan aplikasi. **Uninstall menghapusnya**, jadi ekspor dulu.
- Pawn memakai highlighting C.
- Belum ada: extensions, Git, LSP, project manager, ZIP/RAR/7z, cek update, multi tab terminal, minimap, Save As.

## Roadmap
ZIP impor/ekspor, project manager, cek update, PTY, Git, extensions.

## Kontribusi, lisensi, kredit
Lihat CONTRIBUTING.md. Lisensi MIT. Kredit: Flutter, CodeMirror.
