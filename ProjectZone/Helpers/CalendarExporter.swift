//
//  CalendarExporter.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import Foundation
import AppKit
import UniformTypeIdentifiers
import ProjectZoneCore

struct CalendarExporter {
    
    static func exportToICS(projectMoments: [ProjectMoment], projectName: String) -> String {
        var icsContent = """
        BEGIN:VCALENDAR
        VERSION:2.0
        PRODID:-//ProjectZone//NL
        CALSCALE:GREGORIAN
        METHOD:PUBLISH
        X-WR-CALNAME:\(projectName) - Projectmomenten
        X-WR-TIMEZONE:Europe/Amsterdam
        X-WR-CALDESC:Projectmomenten voor \(projectName)
        
        """
        
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "Europe/Amsterdam")
        
        for moment in projectMoments {
            let uid = moment.id.uuidString
            let timestamp = dateFormatter.string(from: Date())
            let startDate = formatICSDate(moment.date)
            
            // Create alarm 1 day before for deadlines and deliveries
            let hasAlarm = moment.momentType == .deadline || moment.momentType == .delivery
            
            icsContent += """
            BEGIN:VEVENT
            UID:\(uid)
            DTSTAMP:\(timestamp)
            DTSTART;VALUE=DATE:\(startDate)
            SUMMARY:\(escapeICSText(moment.title))
            DESCRIPTION:\(escapeICSText(moment.notes))
            CATEGORIES:\(moment.momentType.rawValue)
            STATUS:CONFIRMED
            TRANSP:TRANSPARENT
            
            """
            
            if hasAlarm {
                icsContent += """
                BEGIN:VALARM
                TRIGGER:-P1D
                DESCRIPTION:Herinnering: \(escapeICSText(moment.title))
                ACTION:DISPLAY
                END:VALARM
                
                """
            }
            
            icsContent += "END:VEVENT\n"
        }
        
        icsContent += "END:VCALENDAR"
        
        return icsContent
    }
    
    private static func formatICSDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        formatter.timeZone = TimeZone(identifier: "Europe/Amsterdam")
        return formatter.string(from: date)
    }
    
    private static func escapeICSText(_ text: String) -> String {
        return text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: ",", with: "\\,")
            .replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: "\n", with: "\\n")
    }
    
    static func saveICSFile(content: String, projectName: String) -> URL? {
        let fileName = "\(projectName.replacingOccurrences(of: " ", with: "_"))_Projectmomenten.ics"
        
        let savePanel = NSSavePanel()
        // Use UTType for plain text as fallback, with .ics extension
        savePanel.allowedContentTypes = [UTType(filenameExtension: "ics") ?? .plainText]
        savePanel.nameFieldStringValue = fileName
        savePanel.title = "Exporteer naar Calendar"
        savePanel.message = "Kies waar je het .ics bestand wilt opslaan"
        savePanel.allowsOtherFileTypes = false
        
        guard savePanel.runModal() == .OK, let url = savePanel.url else {
            return nil
        }
        
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            print("Error saving ICS file: \(error)")
            return nil
        }
    }
}

