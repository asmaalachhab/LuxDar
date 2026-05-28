# LuxDar — package final Windows PowerShell
Write-Host "1) Backend syntax"
cd backend
npm install
npm run db:migrate
cd ..
Write-Host "2) Flutter Android"
cd mobile
flutter clean
flutter pub get
flutter build apk --release
flutter build appbundle --release
cd ..
Write-Host "APK: mobile/build/app/outputs/flutter-apk/app-release.apk"
Write-Host "AAB: mobile/build/app/outputs/bundle/release/app-release.aab"
