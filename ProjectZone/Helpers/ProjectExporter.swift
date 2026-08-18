//
//  ProjectExporter.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import Foundation
import SwiftData
import ProjectZoneCore

@MainActor
class ProjectExporter {
    static let shared = ProjectExporter()
    
    private init() {}
    
    func exportProjectsToSQL(modelContext: ModelContext, userId: String) -> String {
        var sqlScript = """
-- ProjectZone Real Data Export
-- Generated on: \(Date())
-- User ID: \(userId)

"""
        
        // Fetch all projects
        let projectDescriptor = FetchDescriptor<Project>()
        guard let projects = try? modelContext.fetch(projectDescriptor) else {
            return "-- No projects found"
        }
        
        print("📤 Exporting \(projects.count) projects...")
        
        // Export projects
        sqlScript += "-- Insert Projects\n"
        sqlScript += "INSERT INTO projects (id, name, created_date, ai_summary, icon_image_path, sort_order, is_archived, user_id, created_at, updated_at) VALUES\n"
        
        for (index, project) in projects.enumerated() {
            let aiSummary = project.aiSummary.replacingOccurrences(of: "'", with: "''")
            let iconPath = project.iconImagePath?.replacingOccurrences(of: "'", with: "''") ?? "NULL"
            
            sqlScript += "('\(project.id.uuidString)', '\(project.name.replacingOccurrences(of: "'", with: "''"))', '\(formatDate(project.createdDate))', '\(aiSummary)', \(iconPath == "NULL" ? "NULL" : "'\(iconPath)'"), \(project.sortOrder), \(project.isArchived), '\(userId)', NOW(), NOW())"
            
            if index < projects.count - 1 {
                sqlScript += ",\n"
            } else {
                sqlScript += ";\n\n"
            }
        }
        
        // Export todo items
        sqlScript += "-- Insert Todo Items\n"
        var todoItems: [(TodoItem, String)] = []
        for project in projects {
            for todo in project.todoItems {
                todoItems.append((todo, project.id.uuidString))
            }
        }
        
        if !todoItems.isEmpty {
            sqlScript += "INSERT INTO todo_items (id, title, is_completed, created_date, project_id, user_id, created_at, updated_at) VALUES\n"
            
            for (index, (todo, projectId)) in todoItems.enumerated() {
                sqlScript += "('\(todo.id.uuidString)', '\(todo.title.replacingOccurrences(of: "'", with: "''"))', \(todo.isCompleted), '\(formatDate(todo.createdDate))', '\(projectId)', '\(userId)', NOW(), NOW())"
                
                if index < todoItems.count - 1 {
                    sqlScript += ",\n"
                } else {
                    sqlScript += ";\n\n"
                }
            }
        }
        
        // Export contact moments
        sqlScript += "-- Insert Contact Moments\n"
        var contactMoments: [(ContactMoment, String)] = []
        for project in projects {
            for moment in project.contactMoments {
                contactMoments.append((moment, project.id.uuidString))
            }
        }
        
        if !contactMoments.isEmpty {
            sqlScript += "INSERT INTO contact_moments (id, date, title, notes, participants, contact_type, project_id, user_id, created_at, updated_at) VALUES\n"
            
            for (index, (moment, projectId)) in contactMoments.enumerated() {
                let notes = moment.notes.replacingOccurrences(of: "'", with: "''")
                let participants = moment.participants.replacingOccurrences(of: "'", with: "''")
                
                sqlScript += "('\(moment.id.uuidString)', '\(formatDate(moment.date))', '\(moment.title.replacingOccurrences(of: "'", with: "''"))', '\(notes)', '\(participants)', '\(moment.contactType.rawValue)', '\(projectId)', '\(userId)', NOW(), NOW())"
                
                if index < contactMoments.count - 1 {
                    sqlScript += ",\n"
                } else {
                    sqlScript += ";\n\n"
                }
            }
        }
        
        // Export project moments
        sqlScript += "-- Insert Project Moments\n"
        var projectMoments: [(ProjectMoment, String)] = []
        for project in projects {
            for moment in project.projectMoments {
                projectMoments.append((moment, project.id.uuidString))
            }
        }
        
        if !projectMoments.isEmpty {
            sqlScript += "INSERT INTO project_moments (id, date, title, notes, moment_type, project_id, user_id, created_at, updated_at) VALUES\n"
            
            for (index, (moment, projectId)) in projectMoments.enumerated() {
                let notes = moment.notes.replacingOccurrences(of: "'", with: "''")
                
                sqlScript += "('\(moment.id.uuidString)', '\(formatDate(moment.date))', '\(moment.title.replacingOccurrences(of: "'", with: "''"))', '\(notes)', '\(moment.momentType.rawValue)', '\(projectId)', '\(userId)', NOW(), NOW())"
                
                if index < projectMoments.count - 1 {
                    sqlScript += ",\n"
                } else {
                    sqlScript += ";\n\n"
                }
            }
        }
        
        // Export contacts
        sqlScript += "-- Insert Contacts\n"
        var contacts: [(Contact, String)] = []
        for project in projects {
            for contact in project.contacts {
                contacts.append((contact, project.id.uuidString))
            }
        }
        
        if !contacts.isEmpty {
            sqlScript += "INSERT INTO contacts (id, full_name, email, phone, photo_path, notes, created_date, project_id, user_id, created_at, updated_at) VALUES\n"
            
            for (index, (contact, projectId)) in contacts.enumerated() {
                let notes = contact.notes.replacingOccurrences(of: "'", with: "''")
                let photoPath = contact.photoPath?.replacingOccurrences(of: "'", with: "''") ?? "NULL"
                
                sqlScript += "('\(contact.id.uuidString)', '\(contact.fullName.replacingOccurrences(of: "'", with: "''"))', '\(contact.email.replacingOccurrences(of: "'", with: "''"))', '\(contact.phone.replacingOccurrences(of: "'", with: "''"))', \(photoPath == "NULL" ? "NULL" : "'\(photoPath)'"), '\(notes)', '\(formatDate(contact.createdDate))', '\(projectId)', '\(userId)', NOW(), NOW())"
                
                if index < contacts.count - 1 {
                    sqlScript += ",\n"
                } else {
                    sqlScript += ";\n\n"
                }
            }
        }
        
        // Export documents
        sqlScript += "-- Insert Documents\n"
        var documents: [(Document, String)] = []
        for project in projects {
            for document in project.documents {
                documents.append((document, project.id.uuidString))
            }
        }
        
        if !documents.isEmpty {
            sqlScript += "INSERT INTO documents (id, name, file_url, added_date, category, file_type, project_id, user_id, created_at, updated_at) VALUES\n"
            
            for (index, (document, projectId)) in documents.enumerated() {
                sqlScript += "('\(document.id.uuidString)', '\(document.name.replacingOccurrences(of: "'", with: "''"))', '\(document.fileURL.path.replacingOccurrences(of: "'", with: "''"))', '\(formatDate(document.addedDate))', '\(document.category.rawValue)', '\(document.fileType)', '\(projectId)', '\(userId)', NOW(), NOW())"
                
                if index < documents.count - 1 {
                    sqlScript += ",\n"
                } else {
                    sqlScript += ";\n\n"
                }
            }
        }
        
        sqlScript += """
-- Verification query
SELECT 'Projects exported:' as info, COUNT(*) as count FROM projects WHERE user_id = '\(userId)'
UNION ALL
SELECT 'Todo items exported:', COUNT(*) FROM todo_items WHERE user_id = '\(userId)'
UNION ALL
SELECT 'Contact moments exported:', COUNT(*) FROM contact_moments WHERE user_id = '\(userId)'
UNION ALL
SELECT 'Project moments exported:', COUNT(*) FROM project_moments WHERE user_id = '\(userId)'
UNION ALL
SELECT 'Contacts exported:', COUNT(*) FROM contacts WHERE user_id = '\(userId)'
UNION ALL
SELECT 'Documents exported:', COUNT(*) FROM documents WHERE user_id = '\(userId)';
"""
        
        return sqlScript
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: date) + "+00"
    }
}
