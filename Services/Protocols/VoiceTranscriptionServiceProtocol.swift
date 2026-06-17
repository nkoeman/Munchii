import Foundation

protocol VoiceTranscriptionServiceProtocol: AnyObject {
    func transcribeAudio(fileURL: URL, language: AppLanguage) async throws -> String
}

enum VoiceTranscriptionServiceError: Error {
    case fileMissing
    case fileTooLarge
    case invalidResponse
    case authenticationRequired
    case emptyTranscript
}
