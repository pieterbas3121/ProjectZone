//
//  OnboardingView.swift
//  ProjectZone
//
//  Created by Pieter Bas Donkersteeg on 16/10/2025.
//

import SwiftUI
import UniformTypeIdentifiers

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var selectedDirectory: URL?
    @State private var showingFolderPicker = false
    
    var body: some View {
        VStack(spacing: 30) {
            // Header
            VStack(spacing: 12) {
                Image(systemName: "folder.badge.gear")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("Welkom bij ProjectZone")
                    .font(.system(size: 32, weight: .bold))
                
                Text("Kies waar je projectdocumenten worden opgeslagen")
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            // Directory selection
            VStack(spacing: 16) {
                if let directory = selectedDirectory {
                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundStyle(.blue)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Geselecteerde locatie:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text(directory.path)
                                .font(.system(size: 14, weight: .medium))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        
                        Spacer()
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.blue.opacity(0.1))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(.blue.opacity(0.3), lineWidth: 1)
                    )
                }
                
                Button(action: { showingFolderPicker = true }) {
                    Label(
                        selectedDirectory == nil ? "Kies Map" : "Wijzig Map",
                        systemImage: "folder.badge.plus"
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .frame(width: 500)
            
            Spacer()
            
            // Continue button
            Button(action: saveAndContinue) {
                Text("Ga verder")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(selectedDirectory == nil)
            .frame(width: 500)
        }
        .padding(50)
        .frame(width: 700, height: 500)
        .fileImporter(
            isPresented: $showingFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    selectedDirectory = url
                }
            case .failure(let error):
                print("Error selecting folder: \(error)")
            }
        }
    }
    
    private func saveAndContinue() {
        guard let directory = selectedDirectory else { return }
        
        // Create the directory if it doesn't exist
        if !FileManager.default.fileExists(atPath: directory.path) {
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            } catch {
                print("Error creating base directory: \(error)")
                return
            }
        }
        
        AppSettings.shared.baseProjectDirectory = directory
        AppSettings.shared.hasCompletedOnboarding = true
        
        isPresented = false
    }
}

#Preview {
    @Previewable @State var isPresented = true
    OnboardingView(isPresented: $isPresented)
}

