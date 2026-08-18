-- Test script om Outlook permissie te triggeren
tell application "Microsoft Outlook"
    try
        set inboxFolder to inbox
        display dialog "✅ Outlook is toegankelijk!" buttons {"OK"} default button 1
    on error errMsg
        display dialog "❌ Fout: " & errMsg buttons {"OK"} default button 1
    end try
end tell

