-- Eenvoudig script om emails te checken
tell application "Microsoft Outlook"
    try
        -- Check inbox
        set inboxMessages to messages of inbox
        set inboxCount to count of inboxMessages
        display dialog "Inbox berichten: " & inboxCount buttons {"OK"} default button 1
        
        if inboxCount > 0 then
            -- Show first email details
            set firstMsg to item 1 of inboxMessages
            set msgSubject to subject of firstMsg
            set msgSender to name of sender of firstMsg
            display dialog "Eerste email:" & return & "Onderwerp: " & msgSubject & return & "Van: " & msgSender buttons {"OK"} default button 1
        end if
        
        -- Check sent items
        try
            set sentMessages to messages of sent items
            set sentCount to count of sentMessages
            display dialog "Sent Items berichten: " & sentCount buttons {"OK"} default button 1
            
            if sentCount > 0 then
                -- Show first sent email details
                set firstSentMsg to item 1 of sentMessages
                set sentSubject to subject of firstSentMsg
                display dialog "Eerste sent email:" & return & "Onderwerp: " & sentSubject buttons {"OK"} default button 1
            end if
        on error
            display dialog "Sent Items niet toegankelijk" buttons {"OK"} default button 1
        end try
        
    on error mainError
        display dialog "Error: " & mainError buttons {"OK"} default button 1
    end try
end tell
