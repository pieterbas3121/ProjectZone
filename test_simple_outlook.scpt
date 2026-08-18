-- Eenvoudige test om Outlook inbox te benaderen
tell application "Microsoft Outlook"
    try
        -- Test 1: Direct inbox access
        set inboxMessages to messages of inbox
        set messageCount to count of inboxMessages
        display dialog "Direct inbox berichten: " & messageCount buttons {"OK"} default button 1
        
        if messageCount > 0 then
            -- Test 2: Get first message details
            set firstMessage to item 1 of inboxMessages
            set messageSubject to subject of firstMessage
            set messageSender to name of sender of firstMessage
            set messageEmail to email address of sender of firstMessage
            
            display dialog "Eerste bericht:" & return & "Onderwerp: " & messageSubject & return & "Afzender: " & messageSender & return & "Email: " & messageEmail buttons {"OK"} default button 1
        end if
        
    on error errorMsg
        display dialog "Error: " & errorMsg buttons {"OK"} default button 1
    end try
end tell
