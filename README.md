# Expenses Tracker

A Flutter app with a FastAPI backend and PostgreSQL database. The backend reads its connection settings from `backend/.env` (kept out of Git).

## Start the backend

```powershell
cd backend
python -m pip install -r requirements.txt
$env:HOST = "0.0.0.0" # Needed for a phone on your Wi-Fi
python run.py
```

## Build the Android APK

Install Flutter, a JDK, and the Android SDK first. Then run:

```powershell
cd frontend
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.20:8000
```

Replace `192.168.1.20` with your computer's LAN IP. The APK is at `frontend/build/app/outputs/flutter-apk/app-release.apk`. For an Android emulator, omit `--dart-define`; the app uses `10.0.2.2:8000` by default.
