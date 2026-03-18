@echo off
echo Building Easy Spend for Google Play Store...
echo.

echo Step 1: Cleaning previous builds...
call flutter clean

echo Step 2: Getting dependencies...
call flutter pub get

echo Step 3: Building App Bundle for Play Store...
call flutter build appbundle --release

echo.
if %ERRORLEVEL% EQU 0 (
    echo ✅ SUCCESS! App Bundle created successfully!
    echo.
    echo 📦 Your App Bundle is located at:
    echo build\app\outputs\bundle\release\app-release.aab
    echo.
    echo 🚀 Next steps:
    echo 1. Upload the .aab file to Google Play Console
    echo 2. Add your app screenshots and descriptions
    echo 3. Set up your privacy policy URL
    echo 4. Submit for review
) else (
    echo ❌ Build failed! Please check the errors above.
)

pause