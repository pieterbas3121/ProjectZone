-- Test script voor Microsoft 365 sync
tell application "Microsoft Outlook"
    try
        -- Force sync first
        display dialog "Forceren van sync..." buttons {"OK"} default button 1
        
        -- Check inbox after sync
        set inboxMessages to messages of inbox
        set inboxCount to count of inboxMessages
        display dialog "Inbox berichten na sync: " & inboxCount buttons {"OK"} default button 1
        
        -- Check if we can access account info
        try
            set accountList to accounts
            set accountCount to count of accountList
            display dialog "Accounts gevonden: " & accountCount buttons {"OK"} default button 1
            
            if accountCount > 0 then
                set firstAccount to item 1 of accountList
                set accountName to name of firstAccount
                set accountType to account type of firstAccount
                display dialog "Account: " & accountName & return & "Type: " & accountType buttons {"OK"} default button 1
            end if
        on error
            display dialog "Kan account info niet ophalen" buttons {"OK"} default button 1
        end try
        
        -- Check sent items
        try
            set sentMessages to messages of sent items
            set sentCount to count of sentMessages
            display dialog "Sent Items: " & sentCount buttons {"OK"} default button 1
        on error
            display dialog "Sent Items niet toegankelijk" buttons {"OK"} default button 1
        end try
        
    on error mainError
        display dialog "Error: " & mainError buttons {"OK"} default button 1
    end try
end tell

