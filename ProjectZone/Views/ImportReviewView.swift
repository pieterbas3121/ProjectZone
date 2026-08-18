//
//  ImportReviewView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 17/10/2025.
//

import SwiftUI
import SwiftData
import ProjectZoneCore

struct ImportReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @Bindable var project: Project
    @Query private var allPendingImports: [PendingImport]
    
    @State private var isProcessing = false
    @State private var processingMessage = ""
    
    var pendingImports: [PendingImport] {
        allPendingImports.filter { $0.project?.id == project.id && !$0.isApproved && !$0.isRejected }
    }
    
    var contactMoments: [PendingImport] {
        pendingImports.filter { $0.type == .contactMoment }
    }
    
    var documents: [PendingImport] {
        pendingImports.filter { $0.type == .document }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Geïmporteerd uit Outlook")
                        .font(.title2.bold())
                    Text("\(pendingImports.count) item(s) wachten op goedkeuring")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            .background(.ultraThinMaterial)
            
            Divider()
            
            if pendingImports.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 24) {
                        // Contact Moments Section
                        if !contactMoments.isEmpty {
                            sectionHeader(title: "Contactmomenten", count: contactMoments.count, icon: "envelope.fill")
                            
                            ForEach(contactMoments) { importItem in
                                ContactMomentImportCard(
                                    importItem: importItem,
                                    onApprove: { approveContactMoment(importItem) },
                                    onReject: { rejectImport(importItem) }
                                )
                            }
                        }
                        
                        // Documents Section
                        if !documents.isEmpty {
                            sectionHeader(title: "Documenten", count: documents.count, icon: "doc.fill")
                            
                            ForEach(documents) { importItem in
                                DocumentImportCard(
                                    importItem: importItem,
                                    onApprove: { approveDocument(importItem) },
                                    onReject: { rejectImport(importItem) }
                                )
                            }
                        }
                    }
                    .padding(20)
                }
            }
            
            // Processing overlay
            if isProcessing {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(processingMessage)
                        .font(.caption)
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(12)
            }
        }
        .frame(width: 800, height: 600)
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.green)
            
            Text("Geen items om te beoordelen")
                .font(.title3.bold())
            
            Text("Alle geïmporteerde items zijn verwerkt")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func sectionHeader(title: String, count: Int, icon: String) -> some View {
        HStack {
            Label(title, systemImage: icon)
                .font(.headline)
            
            Text("(\(count))")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
        .padding(.horizontal, 12)
    }
    
    private func approveContactMoment(_ importItem: PendingImport) {
        guard let subject = importItem.emailSubject,
              let sender = importItem.emailSender,
              let date = importItem.emailReceivedDate else {
            return
        }
        
        // Create ContactMoment
        let contactMoment = ContactMoment(
            date: date,
            title: subject,
            notes: importItem.emailBody ?? "",
            participants: sender,
            contactType: .email
        )
        
        project.contactMoments.append(contactMoment)
        
        importItem.isApproved = true
        
        try? modelContext.save()
    }
    
    private func approveDocument(_ importItem: PendingImport) {
        guard let attachmentName = importItem.attachmentName,
              let tempPath = importItem.attachmentTempPath,
              let projectDir = AppSettings.shared.getProjectDirectory(for: project.name) else {
            return
        }
        
        isProcessing = true
        processingMessage = "Documenten opslaan..."
        
        Task {
            do {
                // Copy file from temp to project directory
                let sourcePath = URL(fileURLWithPath: tempPath)
                let destinationURL = projectDir.appendingPathComponent(attachmentName)
                
                if FileManager.default.fileExists(atPath: sourcePath.path) {
                    if !FileManager.default.fileExists(atPath: destinationURL.path) {
                        try FileManager.default.copyItem(at: sourcePath, to: destinationURL)
                    }
                    
                    // Create Document
                    let document = Document(
                        name: attachmentName,
                        fileURL: destinationURL,
                        category: .document
                    )
                    
                    await MainActor.run {
                        project.documents.append(document)
                        importItem.isApproved = true
                        try? modelContext.save()
                        
                        isProcessing = false
                    }
                }
            } catch {
                await MainActor.run {
                    print("Error saving document: \(error)")
                    isProcessing = false
                }
            }
        }
    }
    
    private func rejectImport(_ importItem: PendingImport) {
        importItem.isRejected = true
        try? modelContext.save()
    }
}

// MARK: - Contact Moment Card

struct ContactMomentImportCard: View {
    let importItem: PendingImport
    let onApprove: () -> Void
    let onReject: () -> Void
    
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top) {
                Image(systemName: "envelope.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(importItem.emailSubject ?? "Geen onderwerp")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        Label(importItem.emailSender ?? "Onbekend", systemImage: "person.fill")
                        
                        if let date = importItem.emailReceivedDate {
                            Label(date.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: { isExpanded.toggle() }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            // Body preview (if expanded)
            if isExpanded, let body = importItem.emailBody, !body.isEmpty {
                Text(body)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(5)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.quaternary)
                    )
            }
            
            // Actions
            HStack(spacing: 12) {
                Button(action: onApprove) {
                    Label("Accordeer", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.green)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                
                Button(action: onReject) {
                    Label("Afwijzen", systemImage: "xmark.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.blue.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Document Card

struct DocumentImportCard: View {
    let importItem: PendingImport
    let onApprove: () -> Void
    let onReject: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: "doc.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(importItem.attachmentName ?? "Onbekend document")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        if let size = importItem.attachmentSize {
                            Label(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file), systemImage: "internaldrive")
                        }
                        
                        Label("Van: \(importItem.emailSender ?? "Onbekend")", systemImage: "person.fill")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    
                    if let subject = importItem.emailSubject {
                        Text("Uit email: \(subject)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
            }
            
            // Actions
            HStack(spacing: 12) {
                Button(action: onApprove) {
                    Label("Accordeer", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.green)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                
                Button(action: onReject) {
                    Label("Afwijzen", systemImage: "xmark.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.orange.opacity(0.3), lineWidth: 1)
        )
    }
}

#Preview {
    ImportReviewView(project: Project(name: "Test Project"))
}

