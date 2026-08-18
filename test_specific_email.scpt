-- Test script om specifieke email te zoeken
tell application "Microsoft Outlook"
    try
        -- Check inbox
        set inboxMessages to messages of inbox
        set inboxCount to count of inboxMessages
        display dialog "Inbox berichten: " & inboxCount buttons {"OK"} default button 1
        
        if inboxCount > 0 then
            -- List all email subjects and senders
            set emailList to {}
            repeat with msg in inboxMessages
                try
                    set msgSubject to subject of msg
                    set msgSender to name of sender of msg
                    set msgEmail to email address of sender of msg
                    set emailText to "Onderwerp: " & msgSubject & " | Van: " & msgSender & " (" & msgEmail & ")"
                    set end of emailList to emailText
                end try
            end repeat
            
            if (count of emailList) > 0 then
                set emailListText to emailList as string
                display dialog "Inbox emails:" & return & emailListText buttons {"OK"} default button 1
            end if
        end if
        
        -- Check sent items
        try
            set sentMessages to messages of sent items
            set sentCount to count of sentMessages
            display dialog "Sent Items berichten: " & sentCount buttons {"OK"} default button 1
            
            if sentCount > 0 then
                -- List all sent email subjects and recipients
                set sentList to {}
                repeat with msg in sentMessages
                    try
                        set msgSubject to subject of msg
                        set msgRecipients to recipient of msg
                        set recipientEmail to email address of msgRecipients
                        set recipientText to recipientEmail
                        set sentText to "Onderwerp: " & msgSubject & " | Naar: " & recipientText
                        set end of sentList to sentText
                    end try
                end repeat
                
                if (count of sentList) > 0 then
                    set sentListText to sentList as string
                    display dialog "Sent emails:" & return & sentListText buttons {"OK"} default button 1
                end if
            end if
        end try
        
    on error mainError
        display dialog "Error: " & mainError buttons {"OK"} default button 1
    end try
end tell
