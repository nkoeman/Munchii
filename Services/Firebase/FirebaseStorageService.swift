import Foundation
import OSLog

#if canImport(FirebaseStorage)
import FirebaseStorage
#endif

final class FirebaseStorageService: StorageServiceProtocol {
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Plated", category: "FirebaseStorage")

    func placeholderImageIdentifiers() -> [String] {
        #if canImport(FirebaseStorage)
        _ = Storage.storage()
        #endif

        return RecipeImageTheme.allCases.map(\.rawValue)
    }

    func uploadImages(_ imageData: [Data], userID: User.ID, postID: RecipePost.ID) async throws -> [String] {
        #if canImport(FirebaseStorage)
        var downloadURLs: [String] = []

        logger.debug("Starting upload for \(imageData.count, privacy: .public) image(s). Post ID: \(postID, privacy: .public)")

        for (index, data) in imageData.enumerated() {
            let imageID = UUID().uuidString
            let path = "posts/\(userID)/\(postID)/\(index)-\(imageID).jpg"
            let reference = Storage.storage().reference().child(path)
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"

            var operation = "putData"
            do {
                logger.debug("Uploading image \(index, privacy: .public) to \(path, privacy: .public). Size: \(data.count, privacy: .public) bytes")
                _ = try await putData(data, metadata: metadata, to: reference)
                logger.debug("Stored image \(index, privacy: .public) at \(path, privacy: .public). Fetching download URL.")

                operation = "downloadURL"
                let downloadURL = try await downloadURL(from: reference)
                logger.debug("Uploaded image \(index, privacy: .public). URL: \(downloadURL.absoluteString, privacy: .public)")
                downloadURLs.append(downloadURL.absoluteString)
            } catch {
                logStorageError(error, path: path, index: index, operation: operation)
                throw error
            }
        }

        logger.debug("Finished upload for \(downloadURLs.count, privacy: .public) image URL(s). Post ID: \(postID, privacy: .public)")
        return downloadURLs
        #else
        logger.error("FirebaseStorage is not importable. Returning no uploaded image URLs.")
        return []
        #endif
    }

    func deleteImages(at urlStrings: [String]) async throws {
        #if canImport(FirebaseStorage)
        for urlString in urlStrings where !urlString.isEmpty {
            let reference = Storage.storage().reference(forURL: urlString)
            try await delete(reference: reference)
        }
        #else
        _ = urlStrings
        #endif
    }

    #if canImport(FirebaseStorage)
    private func putData(
        _ data: Data,
        metadata: StorageMetadata,
        to reference: StorageReference
    ) async throws -> StorageMetadata {
        try await withCheckedThrowingContinuation { continuation in
            reference.putData(data, metadata: metadata) { metadata, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let metadata else {
                    continuation.resume(throwing: StorageUploadError.missingMetadata)
                    return
                }

                continuation.resume(returning: metadata)
            }
        }
    }

    private func downloadURL(from reference: StorageReference) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            reference.downloadURL { url, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let url else {
                    continuation.resume(throwing: StorageUploadError.missingDownloadURL)
                    return
                }

                continuation.resume(returning: url)
            }
        }
    }

    private func delete(reference: StorageReference) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            reference.delete { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }

    private enum StorageUploadError: Error {
        case missingMetadata
        case missingDownloadURL
    }
    #endif

    private func logStorageError(_ error: Error, path: String, index: Int, operation: String) {
        let nsError = error as NSError
        let responseBody = nsError.userInfo["ResponseBody"] as? String ?? "No response body"
        let httpStatus = nsError.userInfo["ResponseErrorCode"] as? Int ?? 0

        logger.error(
            """
            Failed to upload image \(index, privacy: .public) to \(path, privacy: .public). \
            Operation: \(operation, privacy: .public), \
            Domain: \(nsError.domain, privacy: .public), \
            code: \(nsError.code, privacy: .public), \
            HTTP status: \(httpStatus, privacy: .public), \
            description: \(nsError.localizedDescription, privacy: .public), \
            response: \(responseBody, privacy: .public)
            """
        )
    }
}
