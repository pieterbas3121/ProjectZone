import Foundation
import SwiftData

/// Represents an email or document pending user approval for import
@Model
public final class PendingImport {
    public var id: UUID
    public var type: ImportType
    public var createdDate: Date
    public var outlookEmailID: String?

    // Email data
    public var emailSubject: String?
    public var emailSender: String?
    public var emailSenderEmail: String?
    public var emailReceivedDate: Date?
    public var emailBody: String?

    // Attachment data
    public var attachmentName: String?
    public var attachmentSize: Int?
    public var attachmentTempPath: String?

    // Status
    public var isApproved: Bool
    public var isRejected: Bool

    // Relationship to project
    public var project: Project?

    public init(
        type: ImportType,
        outlookEmailID: String? = nil,
        emailSubject: String? = nil,
        emailSender: String? = nil,
        emailSenderEmail: String? = nil,
        emailReceivedDate: Date? = nil,
        emailBody: String? = nil,
        attachmentName: String? = nil,
        attachmentSize: Int? = nil,
        attachmentTempPath: String? = nil,
        project: Project? = nil
    ) {
        self.id = UUID()
        self.type = type
        self.createdDate = Date()
        self.outlookEmailID = outlookEmailID
        self.emailSubject = emailSubject
        self.emailSender = emailSender
        self.emailSenderEmail = emailSenderEmail
        self.emailReceivedDate = emailReceivedDate
        self.emailBody = emailBody
        self.attachmentName = attachmentName
        self.attachmentSize = attachmentSize
        self.attachmentTempPath = attachmentTempPath
        self.isApproved = false
        self.isRejected = false
        self.project = project
    }
}

public enum ImportType: String, Codable {
    case contactMoment = "Contactmoment"
    case document = "Document"
}

