@echo off
echo 🚀 Starting Orbix deployment build...

REM Clean previous builds
echo 🧹 Cleaning previous builds...
if exist dist rmdir /s /q dist
if exist node_modules\.vite rmdir /s /q node_modules\.vite

REM Install dependencies with legacy peer deps flag
echo 📦 Installing dependencies...
npm install --legacy-peer-deps

REM Build the project
echo 🏗️ Building project...
npm run build

REM Check if build was successful
if exist dist (
    echo ✅ Build successful! dist folder created.
    echo 📁 Build files:
    dir dist
    echo.
    echo 🌐 Ready for Vercel deployment!
    echo    - Run: vercel --prod
    echo    - Or connect your GitHub repo to Vercel dashboard
    echo.
    echo 📋 Don't forget to set your environment variables in Vercel:
    echo    - VITE_GEMINI_API_KEY
    echo    - VITE_SUPABASE_URL
    echo    - VITE_SUPABASE_ANON_KEY
) else (
    echo ❌ Build failed! Please check the errors above.
    exit /b 1
)