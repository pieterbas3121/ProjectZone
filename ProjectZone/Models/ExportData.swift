//
//  ExportData.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import Foundation
import ProjectZoneCore

// MARK: - Export Data Models

struct ProjectZoneExportData: Codable {
    let version: String
    let exportDate: Date
    let projects: [ProjectExportData]
    let metadata: ExportMetadata
    
    init(projects: [ProjectExportData]) {
        self.version = "1.0"
        self.exportDate = Date()
        self.projects = projects
        self.metadata = ExportMetadata(
            totalProjects: projects.count,
            totalDocuments: projects.reduce(0) { $0 + $1.documents.count },
            totalContacts: projects.reduce(0) { $0 + $1.contacts.count },
            totalContactMoments: projects.reduce(0) { $0 + $1.contactMoments.count },
            totalProjectMoments: projects.reduce(0) { $0 + $1.projectMoments.count },
            totalTodoItems: projects.reduce(0) { $0 + $1.todoItems.count }
        )
    }
}

struct ExportMetadata: Codable {
    let totalProjects: Int
    let totalDocuments: Int
    let totalContacts: Int
    let totalContactMoments: Int
    let totalProjectMoments: Int
    let totalTodoItems: Int
}

struct ProjectExportData: Codable {
    let id: String
    let name: String
    let createdDate: Date
    let aiSummary: String
    let iconImagePath: String?
    let sortOrder: Int
    let isArchived: Bool
    
    let documents: [DocumentExportData]
    let todoItems: [TodoItemExportData]
    let contactMoments: [ContactMomentExportData]
    let projectMoments: [ProjectMomentExportData]
    let contacts: [ContactExportData]
    
    init(from project: Project) {
        self.id = project.id.uuidString
        self.name = project.name
        self.createdDate = project.createdDate
        self.aiSummary = project.aiSummary
        self.iconImagePath = project.iconImagePath
        self.sortOrder = project.sortOrder
        self.isArchived = project.isArchived
        
        self.documents = project.documents.map { DocumentExportData(from: $0) }
        self.todoItems = project.todoItems.map { TodoItemExportData(from: $0) }
        self.contactMoments = project.contactMoments.map { ContactMomentExportData(from: $0) }
        self.projectMoments = project.projectMoments.map { ProjectMomentExportData(from: $0) }
        self.contacts = project.contacts.map { ContactExportData(from: $0) }
    }
}

struct DocumentExportData: Codable {
    let id: String
    let name: String
    let fileURL: String // Relative path from project directory
    let addedDate: Date
    let category: String
    let fileType: String
    
    init(from document: Document) {
        self.id = document.id.uuidString
        self.name = document.name
        self.fileURL = document.fileURL.lastPathComponent // Only store filename
        self.addedDate = document.addedDate
        self.category = document.category.rawValue
        self.fileType = document.fileType
    }
}

struct TodoItemExportData: Codable {
    let id: String
    let title: String
    let isCompleted: Bool
    let createdDate: Date
    
    init(from todoItem: TodoItem) {
        self.id = todoItem.id.uuidString
        self.title = todoItem.title
        self.isCompleted = todoItem.isCompleted
        self.createdDate = todoItem.createdDate
    }
}

struct ContactMomentExportData: Codable {
    let id: String
    let date: Date
    let title: String
    let notes: String
    let participants: String
    let contactType: String
    
    init(from contactMoment: ContactMoment) {
        self.id = contactMoment.id.uuidString
        self.date = contactMoment.date
        self.title = contactMoment.title
        self.notes = contactMoment.notes
        self.participants = contactMoment.participants
        self.contactType = contactMoment.contactType.rawValue
    }
}

struct ProjectMomentExportData: Codable {
    let id: String
    let date: Date
    let title: String
    let notes: String
    let momentType: String
    
    init(from projectMoment: ProjectMoment) {
        self.id = projectMoment.id.uuidString
        self.date = projectMoment.date
        self.title = projectMoment.title
        self.notes = projectMoment.notes
        self.momentType = projectMoment.momentType.rawValue
    }
}

struct ContactExportData: Codable {
    let id: String
    let fullName: String
    let email: String
    let phone: String
    let photoPath: String?
    let notes: String
    let createdDate: Date
    
    init(from contact: Contact) {
        self.id = contact.id.uuidString
        self.fullName = contact.fullName
        self.email = contact.email
        self.phone = contact.phone
        self.photoPath = contact.photoPath
        self.notes = contact.notes
        self.createdDate = contact.createdDate
    }
}
