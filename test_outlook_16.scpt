-- Test script specifiek voor Outlook 16.100.2
tell application "Microsoft Outlook"
    try
        -- Method 1: Try to activate and sync
        activate
        delay 2
        
        -- Method 2: Check if we can access messages
        set inboxMessages to messages of inbox
        set inboxCount to count of inboxMessages
        display dialog "Inbox berichten: " & inboxCount buttons {"OK"} default button 1
        
        if inboxCount > 0 then
            -- Show first email details
            set firstMsg to item 1 of inboxMessages
            set msgSubject to subject of firstMsg
            set msgSender to name of sender of firstMsg
            set msgEmail to email address of sender of firstMsg
            display dialog "Eerste email:" & return & "Onderwerp: " & msgSubject & return & "Van: " & msgSender & return & "Email: " & msgEmail buttons {"OK"} default button 1
        end if
        
        -- Method 3: Try sent items
        try
            set sentMessages to messages of sent items
            set sentCount to count of sentMessages
            display dialog "Sent Items: " & sentCount buttons {"OK"} default button 1
            
            if sentCount > 0 then
                set firstSentMsg to item 1 of sentMessages
                set sentSubject to subject of firstSentMsg
                display dialog "Eerste sent email: " & sentSubject buttons {"OK"} default button 1
            end if
        on error
            display dialog "Sent Items niet toegankelijk" buttons {"OK"} default button 1
        end try
        
    on error mainError
        display dialog "Error: " & mainError buttons {"OK"} default button 1
    end try
end tell

