# Cash Expense — v1.5.0

Cross-platform **Windows & Android (APK)** glass-effect cash expense ledger built with Flutter, SQLite, and HarfBuzz-shaped Unicode Bangla PDFs (`bangla_pdf_fixer`).

## What's New in v1.5.0
- **App Rename:** Renamed app, window title, Android launcher label, installer, and build artifacts to **Cash Expense**.
- **ধার দেনা (Loans):** Track money lent (**পাওনা / দিলাম**) and borrowed (**দেনা / নিলাম**) with partial repayments, due dates, phone numbers, and settlement status.
- **দোকান বাকি (Shop Credit Customers):** Manage customer due accounts with running balance, credit sales (**বাকি বিক্রি**), collections (**জমা / পরিশোধ**), and per-customer history.
- **সঞ্চয় (Savings):** Track savings goals, targets, progress bars, deposits (**জমা**), and withdrawals (**উত্তোলন**).
- **Custom App Icon:** Bundled `assets/icons/app_icon.png` (1024×1024) and multi-resolution `assets/icons/app_icon.ico` (16–256px) for Windows & Android (`flutter_launcher_icons`).
- **Compact Windows Layout:** Tighter spacing, denser cards/KPIs, `VisualDensity.compact` on desktop, and a smaller default window (`1040×680`, min `680×480`).
- **Android APK Support:** Safe platform guards for desktop-only plugins (`window_manager`, `screen_retriever`, `flutter_acrylic`), native Android SQLite via `sqflite`, responsive phone navigation bar + drawer, and `.github/workflows/build_android_apk.yml`.
- **Database Upgrade (`v1 → v2`):** Existing v1.3 data is preserved automatically via SQLite `onUpgrade`. JSON backup/restore also exports & imports loans, customers, shop credit transactions, and savings.

## Build on GitHub Actions
Upload the contents of this folder to your GitHub repository root (keeping `.github/workflows/`):
- **Windows (`.zip` & Inno Setup `.exe`):** `.github/workflows/build_windows.yml`
- **Android (`.apk`):** `.github/workflows/build_android_apk.yml`

Download finished builds from **Actions → Workflow Run → Artifacts**.

## Build Locally on Windows
- Windows app: `.\scripts\build_windows.ps1`
- Android APK: `.\scripts\build_android.ps1`

## Fonts & License
`Noto Sans Bengali` and `Noto Sans` (Regular, Medium, SemiBold, Bold) are bundled under `assets/fonts/` under the SIL Open Font License (`assets/fonts/OFL-NOTICE.txt`).
