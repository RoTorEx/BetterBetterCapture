import Foundation

nonisolated struct VoxrayRequest: Encodable {
    let recordingId: String
    let recording: String
    let recordedAt: String
    let profile: String
    let name: String
    let transcribe: Bool
    let keepVideo: Bool
    let googleDrive: Bool?

    init(session: CaptureSession, destination: VoxrayProfile) throws {
        guard let file = session.savedFile, destination.id == session.profile else { throw AssetWriterError.noOutputURL }
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "Europe/Warsaw")
        recordingId = session.id.uuidString
        recording = file.path
        recordedAt = formatter.string(from: session.startedAt)
        profile = destination.id
        name = session.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Call" : session.name
        transcribe = session.transcribe ?? true
        keepVideo = VoxrayJob.isVideo(file)
        // Omitting this override on a Drive-capable CLI would inherit its global upload setting.
        googleDrive = destination.driveSupported == true ? false : nil
    }

    enum CodingKeys: String, CodingKey {
        case recordingId = "recording_id"
        case recording
        case recordedAt = "recorded_at"
        case profile, name, transcribe
        case keepVideo = "keep_video"
        case googleDrive = "google_drive"
    }
}
