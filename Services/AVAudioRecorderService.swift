import AVFoundation
import Foundation

final class AVAudioRecorderService: NSObject, AudioRecorderServiceProtocol {
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startRecording() async throws {
        cancelRecording()

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("munchii-recipe-\(UUID().uuidString)")
            .appendingPathExtension("m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: outputURL, settings: settings)
        recorder.prepareToRecord()

        guard recorder.record() else {
            throw AudioRecorderServiceError.couldNotStartRecording
        }

        audioRecorder = recorder
        recordingURL = outputURL
    }

    func stopRecording() async throws -> URL {
        guard let recorder = audioRecorder, let recordingURL else {
            throw AudioRecorderServiceError.couldNotSaveRecording
        }

        recorder.stop()
        audioRecorder = nil
        try AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        return recordingURL
    }

    func cancelRecording() {
        audioRecorder?.stop()
        audioRecorder = nil
        deleteTemporaryRecording()
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    func deleteTemporaryRecording() {
        if let recordingURL {
            try? FileManager.default.removeItem(at: recordingURL)
        }
        recordingURL = nil
    }
}

enum AudioRecorderServiceError: Error {
    case couldNotStartRecording
    case couldNotSaveRecording
}
