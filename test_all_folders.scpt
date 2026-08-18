-- Test script om alle Outlook folders te onderzoeken
tell application "Microsoft Outlook"
    try
        -- Test 1: Check inbox
        set inboxMessages to messages of inbox
        set inboxCount to count of inboxMessages
        display dialog "Inbox berichten: " & inboxCount buttons {"OK"} default button 1
        
        -- Test 2: Check sent items
        try
            set sentMessages to messages of sent items
            set sentCount to count of sentMessages
            display dialog "Sent Items berichten: " & sentCount buttons {"OK"} default button 1
        on error
            display dialog "Sent Items niet toegankelijk" buttons {"OK"} default button 1
        end try
        
        -- Test 3: Check drafts
        try
            set draftMessages to messages of drafts
            set draftCount to count of draftMessages
            display dialog "Drafts berichten: " & draftCount buttons {"OK"} default button 1
        on error
            display dialog "Drafts niet toegankelijk" buttons {"OK"} default button 1
        end try
        
        -- Test 4: Check all folders
        try
            set allFolders to folders
            set folderCount to count of allFolders
            display dialog "Totaal folders: " & folderCount buttons {"OK"} default button 1
            
            -- List folder names and message counts
            set folderInfo to {}
            repeat with folderItem in allFolders
                try
                    set folderName to name of folderItem
                    set folderMessages to messages of folderItem
                    set messageCount to count of folderMessages
                    set folderText to folderName & ": " & messageCount & " berichten"
                    set end of folderInfo to folderText
                on error
                    set folderText to name of folderItem & ": niet toegankelijk"
                    set end of folderInfo to folderText
                end try
            end repeat
            
            set folderInfoText to folderInfo as string
            display dialog "Folder details:" & return & folderInfoText buttons {"OK"} default button 1
            
        on error folderError
            display dialog "Folders error: " & folderError buttons {"OK"} default button 1
        end try
        
    on error mainError
        display dialog "Main error: " & mainError buttons {"OK"} default button 1
    end try
end tell
