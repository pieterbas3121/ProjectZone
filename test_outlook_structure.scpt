-- Test script om Outlook structuur te onderzoeken
tell application "Microsoft Outlook"
    try
        -- Test 1: Check accounts
        set accountList to accounts
        set accountCount to count of accountList
        display dialog "Accounts gevonden: " & accountCount buttons {"OK"} default button 1
        
        if accountCount > 0 then
            set firstAccount to item 1 of accountList
            set accountName to name of firstAccount
            display dialog "Eerste account: " & accountName buttons {"OK"} default button 1
            
            -- Test 2: Check folders in account
            try
                set folderList to folders of firstAccount
                set folderCount to count of folderList
                display dialog "Folders in account: " & folderCount buttons {"OK"} default button 1
                
                -- List folder names
                set folderNames to {}
                repeat with folderItem in folderList
                    set folderName to name of folderItem
                    set end of folderNames to folderName
                end repeat
                set folderNamesText to folderNames as string
                display dialog "Folder namen: " & folderNamesText buttons {"OK"} default button 1
                
                -- Test 3: Try to get inbox
                try
                    set inboxFolder to inbox of firstAccount
                    set inboxMessages to messages of inboxFolder
                    set messageCount to count of inboxMessages
                    display dialog "Inbox berichten: " & messageCount buttons {"OK"} default button 1
                on error inboxError
                    display dialog "Inbox error: " & inboxError buttons {"OK"} default button 1
                end try
                
            on error folderError
                display dialog "Folder error: " & folderError buttons {"OK"} default button 1
            end try
        end if
        
    on error mainError
        display dialog "Main error: " & mainError buttons {"OK"} default button 1
    end try
end tell
