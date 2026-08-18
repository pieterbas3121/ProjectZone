# ProjectZone Supabase Setup Instructions

## 🚀 Quick Setup Guide

### 1. Create Supabase Project
1. Go to [supabase.com](https://supabase.com)
2. Sign up/Login
3. Click "New Project"
4. Name: `ProjectZone`
5. Choose region closest to you
6. Set a strong database password (save it!)
7. Click "Create new project"

### 2. Set Up Database Schema
1. In your Supabase dashboard, go to **SQL Editor**
2. Copy the entire contents of `supabase_schema.sql`
3. Paste it into the SQL Editor
4. Click **"Run"** to execute

### 3. Get Your Credentials
1. Go to **Settings → API** in your Supabase dashboard
2. Copy these values:
   - **Project URL**: `https://your-project-id.supabase.co`
   - **Anon/Public Key**: `eyJ...` (long string)

### 4. Update App Configuration
Once you have your credentials, update these files:

#### Update `HybridSupabaseManager.swift`:
```swift
private let supabaseURL = "YOUR_PROJECT_URL_HERE"
private let supabaseKey = "YOUR_ANON_KEY_HERE"
```

#### Example:
```swift
private let supabaseURL = "https://abcdefghijklmnop.supabase.co"
private let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
```

### 5. Test the Setup
1. Build and run your app
2. Try logging in with email/password
3. Create a test project
4. Check if it appears in your Supabase dashboard under **Table Editor → projects**

## 🔧 Troubleshooting

### If you see "Offline modus" in the app:
- Check that your Supabase URL and key are correct
- Make sure your Supabase project is active (not paused)
- Check your internet connection

### If projects don't sync:
- Verify the database schema was created successfully
- Check the Supabase logs in the dashboard
- Make sure Row Level Security policies are enabled

## 🎯 What This Enables

✅ **Cross-Device Sync** - Projects sync between different Macs
✅ **Cross-Account Sync** - Same projects on different Mac user accounts  
✅ **Real-Time Updates** - Changes sync instantly
✅ **Secure Storage** - Your data is encrypted and secure
✅ **Backup** - Your projects are safely stored in the cloud

## 📱 Next Steps

After setup:
1. Your existing local projects will be uploaded to the cloud
2. New projects will sync automatically
3. You can access your projects from any Mac with the app installed
4. All your project data (documents, todos, contacts) will sync

---

**Need help?** Check the Supabase documentation or contact support.
