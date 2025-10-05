# 🚀 Orbix Deployment Guide (Vercel)

## Why Vercel?

- ✅ Perfect for Vite + React apps
- ✅ Handles large bundles better (your app has 5MB+ chunks)
- ✅ Automatic optimizations for Aptos SDK
- ✅ Easy environment variable management
- ✅ Excellent performance with edge functions

## 🔧 Pre-Deployment Checklist

### 1. Build Test (Run this first!)

```bash
npm run build
```

If this fails, fix errors before deploying.

### 2. Required Environment Variables

You need these in Vercel dashboard:

- `VITE_GEMINI_API_KEY` - Your Google Gemini API key
- `VITE_SUPABASE_URL` - Your Supabase project URL
- `VITE_SUPABASE_ANON_KEY` - Your Supabase anonymous key

## 🌐 Deployment Methods

### Method 1: GitHub Integration (Recommended)

1. **Push to GitHub**:

   ```bash
   git add .
   git commit -m "Deploy to Vercel"
   git push origin main
   ```

2. **Connect to Vercel**:

   - Go to [vercel.com/dashboard](https://vercel.com/dashboard)
   - Click "Add New..." → "Project"
   - Import your `Orbix` repository
   - Vercel auto-detects Vite configuration ✨

3. **Configure Environment Variables**:

   - In Vercel dashboard → Project Settings → Environment Variables
   - Add all your `VITE_*` variables

4. **Deploy**:
   - Click "Deploy"
   - Vercel handles everything automatically!

### Method 2: Vercel CLI

```bash
# Install Vercel CLI
npm install -g vercel

# Deploy
vercel --prod
```

## 🐛 Troubleshooting White Screen

### Common Causes:

1. **Missing Environment Variables** → Check Vercel dashboard
2. **Build Errors** → Run `npm run build` locally first
3. **Aptos SDK Issues** → Our `vercel.json` handles this

### Debug Steps:

1. Check Vercel deployment logs
2. Open browser dev tools → Console tab
3. Look for JavaScript errors
4. Verify environment variables are set

## 📁 Files Created for Deployment:

- ✅ `vercel.json` - Vercel configuration
- ✅ `.env.example` - Environment variables template
- ✅ `deploy-build.bat` - Build script for Windows

## 🎯 Expected Result:

- ✅ Fast loading (~2-3 seconds)
- ✅ Aptos wallet connection works
- ✅ AI assistant functional (if API keys set)
- ✅ All routes work (SPA routing configured)

## 🆘 If Deployment Fails:

1. Check this guide: [Vite deployment issues](https://vitejs.dev/guide/static-deploy.html)
2. Verify your `vercel.json` configuration
3. Test build locally first: `npm run build && npm run preview`

---

**Need Help?** Check Vercel deployment logs for specific error messages!
