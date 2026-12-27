# 🛒 DOKANI | دكاني — Mobile POS & Retail Billing App

**DOKANI** is a fast, offline-first Point of Sale (POS) and retail management mobile application built with **Flutter**. Designed for everyday retail businesses (cosmetics & perfume shops, grocery stores / *épiceries*, stationery shops, mini-markets), it turns any smartphone into a complete cash register with smart barcode scanning, loose-weight selling, Bluetooth thermal printing, and visual profit analytics.

---

## ✨ Key Features

### ⚡ Fast Checkout & Smart Selling
- **Instant Barcode Scanning**: Powered by `mobile_scanner` with retail-format filtering (`EAN-13`, `EAN-8`, `UPC`, `Code128`, `Code39`, `QR`), restricted scan window, **2-frame consensus filtering** to prevent blurry misreads, torch toggle, and `1x / 1.5x / 2x` camera zoom.
- **Weight (`kg`) & Loose Items (No Barcode Required)**: Sell items by **piece** or **kilogram** with a dual **Weight / Money calculator** (e.g., enter `5 DH` of flour at `10 DH/kg` → automatically adds `0.5 kg` and deducts it from stock).
- **Smart Quick Bar**: Instant 1-tap selling combining free-amount **Quick Sales**, manually **Pinned Items**, and **Auto Top-Sellers** dynamically learned from your sales history.
- **Checkout Tools**: Built-in **Discount (`Remise`)** in `DH` or `%`, plus a live **Change Calculator** with quick cash bill buttons (`10 / 20 / 50 / 100 / 200 DH`).

### 📊 Sales History & Executive Profit Analytics
- **Period Filters**: Today, Last 7 Days, This Month, and All Time — with automatic growth comparison against the previous period.
- **Interactive Charts**: Hourly/daily Revenue & Net Profit bar charts, Profit Margin donut ring, Peak Hours & Quiet Hours detection, and Morning / Afternoon / Evening activity split.
- **Product & Stock Intelligence**: Track **Top Sellers**, **Most Profitable** products, and **Slow/Zero-Sale** items, alongside live retail/cost inventory valuation and low-stock / out-of-stock alerts.
- **Invoice Management**: Sequential invoice numbering, full itemized receipt history, and one-tap **Invoice Cancellation** with automatic stock restoration.

### 📓 Credit Book (*Carnet de Crédit* / دفتر الكريدي)
- Track customer debts, partial advance payments at checkout, and full/partial repayments with a complete per-customer ledger history.
- Live summary of total outstanding debt, active debtors count, and daily collections.

### 🧾 Immutable Audit & Activity Log (سجل العمليات والفواتير)
- Automatically logs every cash sale, credit sale, invoice cancellation, debt repayment, manual debt, and product price/stock edit with exact timestamps (`HH:mm:ss`).
- Includes category filters, search, manual reconciliation totals, and one-tap clipboard text export.

### 🖨️ Bluetooth Thermal Printing (Arabic & French)
- Direct ESC/POS Bluetooth printing (`print_bluetooth_thermal`) using **1-bit raster bitmap rendering (`GS v 0`)**, ensuring crisp **Arabic (RTL with proper ligatures)** and **French** receipts on both **58mm** and **80mm** thermal printers.
- Dedicated printer picker, live connection status, and localized test print.

### 🌍 Bilingual & Customizable
- Full **Arabic (RTL)** and **French (LTR)** localization with live switching.
- Customizable brand theme colors and editable shop header/footer details.
- **100% Offline-First** powered by `Hive` local storage (also supports Flutter Web preview).

---

## 🛠 Tech Stack & Architecture

Built using **Feature-First Clean Architecture**:

- **Framework**: Flutter (Dart SDK `>=3.1.0`)
- **State Management**: `flutter_bloc` & `equatable`
- **Dependency Injection**: `get_it`
- **Routing**: `go_router`
- **Local Storage**: `hive` & `hive_flutter`
- **Functional Error Handling**: `fpdart` (`Either<Failure, T>`)
- **Hardware**: `mobile_scanner`, `print_bluetooth_thermal`, `permission_handler`, `vibration`

```text
lib/
├── config/routes/             # GoRouter configuration
├── core/
│   ├── bloc/                  # AppPreferencesCubit (language & theme color)
│   ├── data/                  # HiveDatabase initialization & boxes
│   ├── error/                 # Typed Failure classes
│   ├── localization/          # Arabic & French AppLocalizations
│   ├── theme/                 # Material 3 theming & color palette
│   ├── utils/                 # PrinterHelper (ESC/POS raster), AppValidators
│   └── service_locator.dart   # GetIt dependency injection
└── features/
    ├── audit_log/             # Immutable invoice, credit & product audit journal
    ├── billing/               # Live scanner, Smart Quick Bar, cart, checkout, Remise
    ├── credit/                # Customer credit book (Carnet de Crédit) & repayments
    ├── product/               # Inventory CRUD (piece/kg, optional barcode, cost price)
    ├── sales/                 # Invoice persistence, profit analytics, custom charts
    ├── settings/              # Bluetooth printer picker, paper width, preferences
    └── shop/                  # Shop details & receipt header/footer
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (`stable`)
- Chrome/Edge (for desktop Web preview) or Android Studio / SDK (for Android APK builds)

### Run Locally
```bash
# 1. Clone the repository
git clone https://github.com/CHERGUI1/Dokani.git
cd Dokani

# 2. Install dependencies
flutter pub get

# 3. Run in Chrome (Web preview)
flutter run -d chrome

# 4. Or run on a connected Android device
flutter run
```

### Build Android APK
Configure `android/key.properties` with your release keystore, then run:
```bash
flutter build apk --release
```

---

## 📄 License

Open-source project by **CHERGUI1**. Contributions, bug reports, and feature ideas are welcome!
