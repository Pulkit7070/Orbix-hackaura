#!/bin/bash

# Build script for Orbix deployment
echo "🚀 Starting Orbix deployment build..."

# Clean previous builds
echo "🧹 Cleaning previous builds..."
rm -rf dist
rm -rf node_modules/.vite

# Install dependencies with legacy peer deps flag
echo "📦 Installing dependencies..."
npm install --legacy-peer-deps

# Build the project
echo "🏗️ Building project..."
npm run build

# Check if build was successful
if [ -d "dist" ]; then
    echo "✅ Build successful! dist folder created."
    echo "📁 Build files:"
    ls -la dist/
    echo ""
    echo "🌐 Ready for deployment!"
    echo "   - Vercel: Use the vercel.json configuration"
    echo "   - Netlify: Use the netlify.toml configuration"
    echo ""
    echo "📋 Don't forget to set your environment variables:"
    echo "   - VITE_GEMINI_API_KEY"
    echo "   - VITE_SUPABASE_URL"
    echo "   - VITE_SUPABASE_ANON_KEY"
else
    echo "❌ Build failed! Please check the errors above."
    exit 1
fi