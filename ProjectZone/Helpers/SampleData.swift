//
//  SampleData.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import Foundation
import SwiftData
import ProjectZoneCore

@MainActor
class SampleData {
    static func createSampleProjects(modelContext: ModelContext) {
        // Only create sample data if onboarding is complete and we don't have projects yet
        guard AppSettings.shared.hasCompletedOnboarding else { return }
        
        // Check if we already have projects
        let descriptor = FetchDescriptor<Project>()
        let existingProjects = try? modelContext.fetch(descriptor)
        
        if let existingProjects = existingProjects, !existingProjects.isEmpty {
            return // Already have data
        }
        
        // Create sample projects
        _ = AppSettings.shared.createProjectDirectory(for: "Website Redesign")
        let project1 = Project(
            name: "Website Redesign",
            aiSummary: "Project loopt goed. Design fase is afgerond en development is gestart. Team verwacht oplevering binnen 2 weken.",
            sortOrder: 0
        )
        
        // Add some sample todos
        project1.todoItems.append(TodoItem(title: "Homepage design finaliseren"))
        project1.todoItems.append(TodoItem(title: "API integratie testen", isCompleted: true))
        project1.todoItems.append(TodoItem(title: "Performance optimalisatie"))
        
        // Add sample contact moment
        project1.contactMoments.append(ContactMoment(
            date: Date().addingTimeInterval(-86400 * 2),
            title: "Kickoff meeting",
            notes: "Besproken: projectscope, timeline en deliverables",
            participants: "Jan de Vries, Lisa Bakker",
            contactType: .meeting
        ))
        
        // Add sample project moments
        project1.projectMoments.append(ProjectMoment(
            date: Date().addingTimeInterval(86400 * 7),
            title: "Design oplevering",
            notes: "Finale designs moeten zijn goedgekeurd",
            momentType: .milestone
        ))
        project1.projectMoments.append(ProjectMoment(
            date: Date().addingTimeInterval(86400 * 14),
            title: "Go-live deadline",
            notes: "Website moet live gaan",
            momentType: .deadline
        ))
        
        _ = AppSettings.shared.createProjectDirectory(for: "Marketing Campagne Q4")
        let project2 = Project(
            name: "Marketing Campagne Q4",
            aiSummary: "Planning fase. Documenten worden verzameld en strategie wordt bepaald. Eerste meeting gepland voor volgende week.",
            sortOrder: 1
        )
        
        project2.todoItems.append(TodoItem(title: "Budget vaststellen"))
        project2.todoItems.append(TodoItem(title: "Target audience bepalen"))
        
        _ = AppSettings.shared.createProjectDirectory(for: "App Development")
        let project3 = Project(
            name: "App Development",
            aiSummary: "Aandacht nodig. Deadline nadert en er zijn nog enkele kritieke bugs. Extra resources worden ingezet.",
            sortOrder: 2
        )
        
        project3.todoItems.append(TodoItem(title: "Bug fixes priority 1", isCompleted: true))
        project3.todoItems.append(TodoItem(title: "User testing uitvoeren"))
        project3.todoItems.append(TodoItem(title: "App Store assets voorbereiden"))
        
        project3.contactMoments.append(ContactMoment(
            date: Date().addingTimeInterval(-3600),
            title: "Sprint review",
            notes: "Demo gegeven van nieuwe features. Feedback verwerkt.",
            participants: "Development team, Product Owner",
            contactType: .meeting
        ))
        
        // Add sample project moments
        project3.projectMoments.append(ProjectMoment(
            date: Date().addingTimeInterval(86400 * 3),
            title: "Beta release",
            notes: "App beschikbaar voor testers",
            momentType: .delivery
        ))
        project3.projectMoments.append(ProjectMoment(
            date: Date().addingTimeInterval(86400 * 5),
            title: "Final review meeting",
            notes: "Laatste check voor release",
            momentType: .review
        ))
        
        // Insert projects
        modelContext.insert(project1)
        modelContext.insert(project2)
        modelContext.insert(project3)
        
        try? modelContext.save()
    }
}

