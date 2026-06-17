import Foundation
#if canImport(FirebaseAuth)
import FirebaseAuth
#endif
#if canImport(FirebaseCore)
import FirebaseCore
#endif

final class FirebaseVoiceTranscriptionService: VoiceTranscriptionServiceProtocol {
    private let session: URLSession
    private let region: String
    private let maxFileSizeBytes: Int

    init(
        session: URLSession = .shared,
        region: String = "europe-west1",
        maxFileSizeBytes: Int = 20 * 1024 * 1024
    ) {
        self.session = session
        self.region = region
        self.maxFileSizeBytes = maxFileSizeBytes
    }

    func transcribeAudio(fileURL: URL, language: AppLanguage) async throws -> String {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw VoiceTranscriptionServiceError.fileMissing
        }

        let audioData = try Data(contentsOf: fileURL)
        guard !audioData.isEmpty else {
            throw VoiceTranscriptionServiceError.fileMissing
        }

        guard audioData.count <= maxFileSizeBytes else {
            throw VoiceTranscriptionServiceError.fileTooLarge
        }

        var idToken: String?

        #if canImport(FirebaseAuth)
        guard let currentUser = Auth.auth().currentUser else {
            throw VoiceTranscriptionServiceError.authenticationRequired
        }

        do {
            let tokenResult = try await currentUser.getIDTokenResult(forcingRefresh: true)
            idToken = tokenResult.token
        } catch {
            throw VoiceTranscriptionServiceError.authenticationRequired
        }
        #endif

        var payload: [String: Any] = [
            "audioBase64": audioData.base64EncodedString(),
            "mimeType": mimeType(for: fileURL),
            "filename": fileURL.lastPathComponent,
            "language": language.rawValue
        ]

        if let idToken {
            payload["idToken"] = idToken
        }

        let responseObject = try await sendHTTPRequest(payload: payload, bearerToken: idToken)
        guard let transcript = (responseObject["transcript"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !transcript.isEmpty else {
            throw VoiceTranscriptionServiceError.emptyTranscript
        }

        return transcript
    }

    private func sendHTTPRequest(
        payload: [String: Any],
        bearerToken: String?
    ) async throws -> [String: Any] {
        let requestURL = try makeEndpointURL()
        var request = URLRequest(url: requestURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let bearerToken, !bearerToken.isEmpty {
            request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VoiceTranscriptionServiceError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            throw VoiceTranscriptionServiceError.authenticationRequired
        }

        if httpResponse.statusCode == 413 {
            throw VoiceTranscriptionServiceError.fileTooLarge
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            if let responseObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let code = responseObject["code"] as? String {
                switch code {
                case "file_too_large":
                    throw VoiceTranscriptionServiceError.fileTooLarge
                case "unauthenticated":
                    throw VoiceTranscriptionServiceError.authenticationRequired
                default:
                    break
                }
            }

            throw VoiceTranscriptionServiceError.invalidResponse
        }

        guard let responseObject = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw VoiceTranscriptionServiceError.invalidResponse
        }

        return responseObject
    }

    private func makeEndpointURL() throws -> URL {
        #if canImport(FirebaseCore)
        guard let projectID = FirebaseApp.app()?.options.projectID else {
            throw VoiceTranscriptionServiceError.invalidResponse
        }
        #else
        throw VoiceTranscriptionServiceError.invalidResponse
        #endif

        guard let url = URL(string: "https://\(region)-\(projectID).cloudfunctions.net/transcribeRecipeAudio") else {
            throw VoiceTranscriptionServiceError.invalidResponse
        }

        return url
    }

    private func mimeType(for fileURL: URL) -> String {
        switch fileURL.pathExtension.lowercased() {
        case "m4a":
            return "audio/m4a"
        case "mp4":
            return "audio/mp4"
        case "aac":
            return "audio/aac"
        case "wav":
            return "audio/wav"
        default:
            return "audio/m4a"
        }
    }
}
