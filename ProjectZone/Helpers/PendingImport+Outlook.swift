import Foundation
import ProjectZoneCore

extension PendingImport {
    static func fromEmail(_ email: OutlookEmail, project: Project) -> PendingImport {
        PendingImport(
            type: .contactMoment,
            outlookEmailID: email.id,
            emailSubject: email.subject,
            emailSender: email.sender,
            emailSenderEmail: email.senderEmail,
            emailReceivedDate: email.receivedDate,
            emailBody: email.body,
            project: project
        )
    }

    static func fromAttachment(_ attachment: OutlookAttachment, email: OutlookEmail, project: Project) -> PendingImport {
        PendingImport(
            type: .document,
            outlookEmailID: email.id,
            emailSubject: email.subject,
            emailSender: email.sender,
            emailSenderEmail: email.senderEmail,
            attachmentName: attachment.name,
            attachmentSize: attachment.size,
            attachmentTempPath: attachment.tempPath,
            project: project
        )
    }
}

