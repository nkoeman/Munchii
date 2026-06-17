import Foundation

protocol AudioRecorderServiceProtocol: AnyObject {
    func requestPermission() async -> Bool
    func startRecording() async throws
    func stopRecording() async throws -> URL
    func cancelRecording()
    func deleteTemporaryRecording()
}
