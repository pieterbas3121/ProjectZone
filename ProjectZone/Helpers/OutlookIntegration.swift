//
//  OutlookIntegration.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import Foundation
import AppKit

/// Represents an email fetched from Outlook
struct OutlookEmail: Identifiable {
    let id: String // Outlook message ID
    let subject: String
    let sender: String
    let senderEmail: String
    let receivedDate: Date
    let body: String
    let attachments: [OutlookAttachment]
}

/// Represents an email attachment
struct OutlookAttachment: Identifiable {
    let id: String
    let name: String
    let size: Int
    let tempPath: String // Temporary file path where attachment is saved
}

/// Handles integration with Microsoft Outlook via AppleScript
class OutlookIntegration {
    
    static let shared = OutlookIntegration()
    
    private init() {}
    
    /// Check if Outlook is installed and running
    func isOutlookAvailable() -> Bool {
        // Try multiple methods to detect Outlook
        
        // Method 1: Check if the application is running via System Events
        let script1 = """
        tell application "System Events"
            set outlookRunning to false
            set processList to name of every process
            repeat with processName in processList
                if processName contains "Outlook" then
                    set outlookRunning to true
                    exit repeat
                end if
            end repeat
            return outlookRunning
        end tell
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script1) {
            let output = scriptObject.executeAndReturnError(&error)
            if error == nil && output.booleanValue {
                return true
            }
        }
        
        // Method 2: Try to directly access Outlook application
        let script2 = """
        tell application "Microsoft Outlook"
            return true
        end tell
        """
        
        error = nil
        if let scriptObject = NSAppleScript(source: script2) {
            let output = scriptObject.executeAndReturnError(&error)
            if error == nil {
                return output.booleanValue
            }
        }
        
        return false
    }
    
    /// Get detailed error information about Outlook availability
    func getOutlookStatus() -> (available: Bool, message: String) {
        // Check running processes
        let runningApps = NSWorkspace.shared.runningApplications
        let outlookApps = runningApps.filter { app in
            app.bundleIdentifier?.contains("outlook") == true ||
            app.localizedName?.lowercased().contains("outlook") == true
        }
        
        if outlookApps.isEmpty {
            return (false, "Microsoft Outlook is niet geopend. Open Outlook en probeer opnieuw.")
        }
        
        // Try a simple communication test with Outlook
        let script = """
        tell application "Microsoft Outlook"
            try
                set inboxMessages to messages of inbox
                return count of inboxMessages
            on error
                return -1
            end try
        end tell
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            let output = scriptObject.executeAndReturnError(&error)
            
            if let error = error {
                let errorNumber = error["NSAppleScriptErrorNumber"] as? Int ?? 0
                let errorMessage = error["NSAppleScriptErrorMessage"] as? String ?? "Onbekende fout"
                
                print("AppleScript Error Number: \(errorNumber)")
                print("AppleScript Error Message: \(errorMessage)")
                
                if errorNumber == -1743 {
                    return (false, "Outlook is geopend, maar deze app heeft geen toegang. Ga naar Systeeminstellingen > Privacy & Beveiliging > Automatisering en sta ProjectZone toe om Outlook te besturen.")
                } else if errorNumber == -1728 {
                    return (false, "Kan geen verbinding maken met Outlook. Probeer Outlook opnieuw te starten.")
                } else if errorNumber == -10000 {
                    return (false, "AppleEvent timeout - Outlook reageert niet. Probeer Outlook opnieuw te starten.")
                } else if errorNumber == -10004 {
                    // Privilege violation - try to provide helpful guidance
                    return (false, "Sandbox privilege violation. Voor development: schakel de app sandbox tijdelijk uit in de entitlements of test buiten Xcode. De functionaliteit werkt wel in een geïnstalleerde app.")
                } else {
                    return (false, "Fout bij verbinden met Outlook (Error \(errorNumber)): \(errorMessage)")
                }
            }
            
            // Check if we got a valid response
            let messageCount = output.int32Value
            if messageCount >= 0 {
                return (true, "Outlook is beschikbaar (\(messageCount) berichten in inbox)")
            } else {
                return (false, "Outlook is geopend, maar inbox is niet toegankelijk. Controleer je email accounts in Outlook.")
            }
        }
        
        return (false, "Kan AppleScript niet initialiseren")
    }
    
    /// Fetch emails from Outlook inbox based on contact email addresses
    func fetchEmails(forContactEmails emails: [String], limit: Int = 50) async throws -> [OutlookEmail] {
        guard !emails.isEmpty else { return [] }
        
        // Create email filter for AppleScript
        let emailFilter = emails.map { "\"\($0)\"" }.joined(separator: ", ")
        
        let script = """
        tell application "Microsoft Outlook"
            set contactEmails to {\(emailFilter)}
            set matchedMessages to {}
            
            try
                -- Outlook 16.100.2 specific approach
                -- First, try to get any messages at all
                set allMessages to {}
                
                -- Try multiple methods to access messages
                try
                    -- Method 1: Direct inbox
                    set inboxMessages to messages of inbox
                    set inboxCount to count of inboxMessages
                    if inboxCount > 0 then
                        repeat with msg in inboxMessages
                            set end of allMessages to msg
                        end repeat
                    end if
                on error
                    -- Method 2: Try to force sync and retry
                    try
                        activate
                        delay 3
                        set inboxMessages to messages of inbox
                        set inboxCount to count of inboxMessages
                        if inboxCount > 0 then
                            repeat with msg in inboxMessages
                                set end of allMessages to msg
                            end repeat
                        end if
                    on error
                        -- Method 3: Try sent items only
                        try
                            set sentMessages to messages of sent items
                            set sentCount to count of sentMessages
                            if sentCount > 0 then
                                repeat with msg in sentMessages
                                    set end of allMessages to msg
                                end repeat
                            end if
                        end try
                    end try
                end try
                
                set totalMessages to count of allMessages
                
                -- If still no messages, try a different approach
                if totalMessages is 0 then
                    -- Try to access messages by date range
                    try
                        set currentDate to current date
                        set startDate to currentDate - (30 * days)
                        
                        -- Try to get messages from last 30 days
                        set recentMessages to messages of inbox whose time received is greater than startDate
                        set recentCount to count of recentMessages
                        
                        if recentCount > 0 then
                            repeat with msg in recentMessages
                                set end of allMessages to msg
                            end repeat
                        end if
                    end try
                end if
                
                set totalMessages to count of allMessages
                
                -- If no messages, return empty list
                if totalMessages is 0 then
                    return {}
                end if
                
                -- Process messages one by one
                set processedCount to 0
                repeat with msg in allMessages
                    if processedCount >= \(limit) then
                        exit repeat
                    end if
                    
                    try
                        set senderAddress to email address of sender of msg
                        
                        -- Check if sender is in our contact list
                        repeat with contactEmail in contactEmails
                            if senderAddress contains contactEmail then
                                try
                                    set msgID to id of msg as string
                                    set msgSubject to subject of msg
                                    set msgSender to name of sender of msg
                                    set msgDate to time received of msg
                                    set msgBody to plain text content of msg
                                    
                                    set msgData to {¬
                                        msgid:msgID, ¬
                                        msgsubject:msgSubject, ¬
                                        msgsender:msgSender, ¬
                                        msgemail:senderAddress, ¬
                                        msgdate:msgDate, ¬
                                        msgbody:msgBody, ¬
                                        msghasatt:false}
                                    
                                    set end of matchedMessages to msgData
                                end try
                                exit repeat
                            end if
                        end repeat
                        
                        set processedCount to processedCount + 1
                    end try
                end repeat
            end try
            
            return matchedMessages
        end tell
        """
        
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var error: NSDictionary?
                guard let scriptObject = NSAppleScript(source: script) else {
                    continuation.resume(throwing: OutlookError.scriptCreationFailed)
                    return
                }
                
                let output = scriptObject.executeAndReturnError(&error)
                
                if let error = error {
                    print("AppleScript error: \(error)")
                    continuation.resume(throwing: OutlookError.scriptExecutionFailed(error.description))
                    return
                }
                
                // Parse the result
                let emails = self.parseEmailList(from: output)
                continuation.resume(returning: emails)
            }
        }
    }
    
    /// Fetch attachments for a specific email
    func fetchAttachments(forEmailID emailID: String) async throws -> [OutlookAttachment] {
        let script = """
        tell application "Microsoft Outlook"
            try
                set targetMessage to first message whose id is \(emailID)
                set msgAttachments to attachments of targetMessage
                set attachmentList to {}
                
                repeat with att in msgAttachments
                    try
                        set attData to {¬
                            attname:name of att, ¬
                            attsize:size of att}
                        set end of attachmentList to attData
                    end try
                end repeat
                
                return attachmentList
            on error errMsg
                return {}
            end try
        end tell
        """
        
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var error: NSDictionary?
                guard let scriptObject = NSAppleScript(source: script) else {
                    continuation.resume(throwing: OutlookError.scriptCreationFailed)
                    return
                }
                
                let output = scriptObject.executeAndReturnError(&error)
                
                if let error = error {
                    continuation.resume(throwing: OutlookError.scriptExecutionFailed(error.description))
                    return
                }
                
                let attachments = self.parseAttachmentList(from: output, emailID: emailID)
                continuation.resume(returning: attachments)
            }
        }
    }
    
    /// Save an attachment to a temporary location
    func saveAttachment(emailID: String, attachmentName: String, to destinationURL: URL) async throws {
        let script = """
        tell application "Microsoft Outlook"
            set targetMessage to first message whose id is \(emailID)
            set msgAttachments to attachments of targetMessage
            
            repeat with att in msgAttachments
                if name of att is "\(attachmentName)" then
                    save att in "\(destinationURL.path)"
                    return true
                end if
            end repeat
            
            return false
        end tell
        """
        
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            DispatchQueue.global(qos: .userInitiated).async {
                var error: NSDictionary?
                guard let scriptObject = NSAppleScript(source: script) else {
                    continuation.resume(throwing: OutlookError.scriptCreationFailed)
                    return
                }
                
                let output = scriptObject.executeAndReturnError(&error)
                
                if let error = error {
                    continuation.resume(throwing: OutlookError.scriptExecutionFailed(error.description))
                    return
                }
                
                if output.booleanValue {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: OutlookError.attachmentNotFound)
                }
            }
        }
    }
    
    // MARK: - Parsing Helpers
    
    private func parseEmailList(from descriptor: NSAppleEventDescriptor) -> [OutlookEmail] {
        var emails: [OutlookEmail] = []
        
        // Safely handle the descriptor
        let itemCount = descriptor.numberOfItems
        print("Parsing email list with \(itemCount) items")
        
        // Only process if we have items
        if itemCount > 0 {
            for i in 1...itemCount {
                guard let item = descriptor.atIndex(i) else { 
                    print("Failed to get item at index \(i)")
                    continue 
                }
                
                if let email = parseEmail(from: item) {
                    emails.append(email)
                    print("Successfully parsed email: \(email.subject)")
                } else {
                    print("Failed to parse email at index \(i)")
                }
            }
        }
        
        print("Total emails parsed: \(emails.count)")
        return emails
    }
    
    private func parseEmail(from descriptor: NSAppleEventDescriptor) -> OutlookEmail? {
        // Updated to use new key names from AppleScript
        guard let id = descriptor.forKeyword(AEKeyword(stringLiteral: "msgid"))?.stringValue,
              let subject = descriptor.forKeyword(AEKeyword(stringLiteral: "msgsubject"))?.stringValue,
              let sender = descriptor.forKeyword(AEKeyword(stringLiteral: "msgsender"))?.stringValue,
              let senderEmail = descriptor.forKeyword(AEKeyword(stringLiteral: "msgemail"))?.stringValue,
              let body = descriptor.forKeyword(AEKeyword(stringLiteral: "msgbody"))?.stringValue else {
            print("Failed to parse email descriptor - missing required fields")
            return nil
        }
        
        // Parse date
        let dateDesc = descriptor.forKeyword(AEKeyword(stringLiteral: "msgdate"))
        let date = dateDesc?.dateValue ?? Date()
        
        return OutlookEmail(
            id: id,
            subject: subject,
            sender: sender,
            senderEmail: senderEmail,
            receivedDate: date,
            body: body,
            attachments: []
        )
    }
    
    private func parseAttachmentList(from descriptor: NSAppleEventDescriptor, emailID: String) -> [OutlookAttachment] {
        var attachments: [OutlookAttachment] = []
        
        // Safely handle the descriptor
        let itemCount = descriptor.numberOfItems
        print("Parsing attachment list with \(itemCount) items for email \(emailID)")
        
        // Handle empty list
        if itemCount == 0 {
            return attachments
        }
        
        // Only process if we have items
        for i in 1...itemCount {
            guard let item = descriptor.atIndex(i) else { 
                print("Failed to get attachment item at index \(i)")
                continue 
            }
            
            // Updated to use new key names from AppleScript
            guard let name = item.forKeyword(AEKeyword(stringLiteral: "attname"))?.stringValue,
                  let size = item.forKeyword(AEKeyword(stringLiteral: "attsize"))?.int32Value else {
                print("Failed to parse attachment at index \(i)")
                continue
            }
            
            let attachment = OutlookAttachment(
                id: "\(emailID)-\(i)",
                name: name,
                size: Int(size),
                tempPath: ""
            )
            attachments.append(attachment)
            print("Successfully parsed attachment: \(name)")
        }
        
        print("Total attachments parsed: \(attachments.count)")
        return attachments
    }
}

// MARK: - Errors

enum OutlookError: LocalizedError {
    case notInstalled
    case scriptCreationFailed
    case scriptExecutionFailed(String)
    case attachmentNotFound
    
    var errorDescription: String? {
        switch self {
        case .notInstalled:
            return "Microsoft Outlook is niet geïnstalleerd of niet actief"
        case .scriptCreationFailed:
            return "Kan geen verbinding maken met Outlook"
        case .scriptExecutionFailed(let details):
            return "Fout bij ophalen van Outlook data: \(details)"
        case .attachmentNotFound:
            return "Bijlage niet gevonden"
        }
    }
}

// MARK: - Helper Extensions

extension AEKeyword: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self = AEKeyword(value.fourCharCode ?? 0)
    }
}

extension String {
    var fourCharCode: FourCharCode? {
        guard count == 4 else { return nil }
        var result: FourCharCode = 0
        for char in utf8 {
            result = (result << 8) + FourCharCode(char)
        }
        return result
    }
}


