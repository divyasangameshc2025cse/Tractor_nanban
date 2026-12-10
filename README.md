# Tractor Nanban

**Version:** `1.2.5`  
An offline-first Flutter application for tractor owners to track agricultural implement hours and trailer trips, generate PDF invoices with UPI QR/payment links, reconcile payments, and back up data across devices.

---

## Features

- **Home Dashboard**
  - Live summary cards for **Received Amount**, **Pending Amount**, and **Total Run Time** (implement hours; trailer trips are tracked separately).
  - Interactive **Day / Week / Month** run-time & earnings charts.
- **Implements Management**
  - Add and edit agricultural implements with hourly rates.
  - Price snapshots preserve historical work and invoice amounts when rates change.
- **Party & Work Tracking**
  - Manage customer (party) records with reference/location details.
  - Collapsible **+ Add Work** panel supporting both **Implements** (hours & minutes) and **Trailer** (purpose, trip count, price per trip).
  - Sortable party work history (defaulting to newest added, plus work date, amount, name, and billed/unbilled status).
- **Invoicing, History Report & Tally**
  - **Party Bill**: Generate bills for all unbilled works or custom-selected entries with optional rupee discounts and double-billing prevention.
  - **PDF Invoices**: Print, download, and share PDFs with optional profile header details (name, company, photo), embedded UPI QR code, and clickable payment link (`https://tractornanban.github.io/TN-Payment-Gateway/`).
  - **History Report**: Date-range filterable report with two sections:
    - **Invoice Report**: Invoices with per-work implement/timing breakdown.
    - **Work Report**: Dedicated work log showing party name, work name, timings/trips, amount, and date, sortable by added order, date, amount, or party.
  - **Tally**: Review billed works per party and record **Cash** or **UPI** payments (full or partial).
- **More, Localization & Backup**
  - **English & Tamil** UI and PDF localization (defaults to English).
  - **Payment Status**, **Notifications**, **Profile**, **Settings** (date/24-hour time format, UPI ID, language), and **About Us**.
  - **Backup & Restore (`.tnbackup`)**: Export and import full encrypted (AES-256) or unencrypted backups offline, plus internal SHA-256 crash-recovery snapshots.

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.14.0`)
- **State Management:** `provider`
- **Local Storage:** `sqflite`, `shared_preferences`, `path_provider`
- **PDF & Printing:** `pdf`, `printing`, `share_plus`
- **Charts:** `fl_chart`
- **Backup & Security:** `archive`, `crypto`, `cryptography`, `file_picker`

---

## Project Structure

```text
lib/
├── core/
│   ├── constants/      # App colors, constants, and keys
│   ├── l10n/           # English & Tamil strings (AppStrings)
│   ├── theme/          # AppTheme configuration
│   └── utils/          # Date, time, duration, and currency formatters
├── models/             # Data models (Party, Implement, Work, Invoice, Payment, Backup, Notification)
├── providers/          # AppProvider state & business logic
├── screens/
│   ├── home/           # Dashboard & charts
│   ├── implements/     # Implement management
│   ├── party/          # Party list & party work entry/history
│   ├── invoice/        # Party Bill, Select Work, Invoice Detail, History Report, Tally
│   ├── more/           # Payment Status, Notifications, Profile, Settings, About
│   └── backup_restore/ # .tnbackup export & import UI
├── services/           # SQLite DB, PDF/UPI generator, Backup/Restore, Crash Recovery, Settings
└── widgets/            # Shared AppBar, BottomNavigation, ConfirmationDialog
web_redirect/           # Static HTTPS UPI payment redirect page (index.html)
test/                   # Business logic & widget tests
```

---

## Getting Started

```powershell
flutter pub get
flutter run
```

### Running Tests

```powershell
flutter test
```
