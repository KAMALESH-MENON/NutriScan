# NutriScan

NutriScan is a modern Flutter nutrition tracker that scans barcodes and logs calories/macros automatically.

## Features

- Barcode scanning with camera using `mobile_scanner`
- Product lookup from Open Food Facts API
- Home dashboard with calories, protein, carbs, and fat progress
- Daily log with swipe to delete
- Date-wise history support
- Pull-to-refresh on key screens
- Local persistence and offline fallback via Hive cache
- Weekly analytics (trend + macro pie chart)
- Water intake tracker
- Goal settings (calories/macros/water)
- Material 3 UI with dark mode support
- AI suggestion placeholder card

## Tech Stack

- Flutter (latest stable)
- Riverpod for state management
- `http` for API calls
- `mobile_scanner` for barcode scanning
- Hive for local storage
- Material 3 theming

## Project Structure

```
lib/
 ├── models/
 ├── screens/
 ├── services/
 ├── providers/
 ├── widgets/
 ├── utils/
 └── main.dart
```

## API Used

Open Food Facts product endpoint:

```
https://world.openfoodfacts.org/api/v0/product/{barcode}.json
```

## Setup Instructions

1. Install Flutter stable and verify:

	```bash
	flutter --version
	flutter doctor
	```

2. Install packages:

	```bash
	flutter pub get
	```

3. Run on a device/emulator:

	```bash
	flutter run
	```

4. Run static analysis and tests:

	```bash
	flutter analyze
	flutter test
	```

## Notes

- Camera permission is required to scan products.
- If network lookup fails, NutriScan tries to use cached product data.
- You can load sample mock entries from the Home empty state.
