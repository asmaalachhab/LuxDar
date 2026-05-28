#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
echo "1) Backend"
cd backend
npm install
npm run db:migrate
cd ..
echo "2) Flutter Android"
cd mobile
flutter clean
flutter pub get
flutter build apk --release
flutter build appbundle --release
echo "APK: mobile/build/app/outputs/flutter-apk/app-release.apk"
echo "AAB: mobile/build/app/outputs/bundle/release/app-release.aab"
