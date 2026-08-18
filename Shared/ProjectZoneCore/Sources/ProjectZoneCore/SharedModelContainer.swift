import Foundation
import SwiftData

public enum ProjectZoneCoreStore {
    public static func makeSharedModelContainer(appGroupID: String, configurationName: String = "ProjectZone") throws -> ModelContainer {
        let schema = Schema([
            Project.self,
            Document.self,
            TodoItem.self,
            ContactMoment.self,
            ProjectMoment.self,
            PendingImport.self,
            Contact.self
        ])

        let config = ModelConfiguration(
            configurationName,
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .identifier(appGroupID)
        )
        return try ModelContainer(for: schema, configurations: [config])
    }

    public static func sharedStoreURL(appGroupID: String, configurationName: String = "ProjectZone") -> URL {
        let schema = Schema([
            Project.self,
            Document.self,
            TodoItem.self,
            ContactMoment.self,
            ProjectMoment.self,
            PendingImport.self,
            Contact.self
        ])

        let config = ModelConfiguration(
            configurationName,
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .identifier(appGroupID)
        )
        return config.url
    }
}

