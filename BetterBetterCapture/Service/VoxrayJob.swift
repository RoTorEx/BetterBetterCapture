import Foundation

nonisolated struct VoxrayJobRequest: Codable, Sendable {
    let recording: String
    let profile: String
    var transcribe: Bool?
    var keepVideo: Bool?
    var transcriptOnly: Bool?

    enum CodingKeys: String, CodingKey {
        case recording, profile, transcribe
        case keepVideo = "keep_video"
        case transcriptOnly = "transcript_only"
    }
}

nonisolated struct VoxrayJob: Codable, Sendable {
    struct Drive: Codable, Sendable {
        let enabled: Bool
    }

    let id: String
    let stage: String
    let recording: String
    let transcript: String
    let error: String?
    let request: VoxrayJobRequest
    var drive: Drive?
    private(set) var originalVerified: Bool?

    var isComplete: Bool { stage == "stored" || stage == "ready" }

    static func isVideo(_ file: URL) -> Bool {
        ["mov", "mp4"].contains(file.pathExtension.lowercased())
    }

    func validateLocalImport(id expectedID: UUID, source: URL, profile: String, transcribe: Bool) throws {
        guard UUID(uuidString: id) == expectedID, request.profile == profile,
              request.recording == source.path, (request.transcribe ?? true) == transcribe else {
            throw NSError(domain: "Voxray", code: 4, userInfo: [NSLocalizedDescriptionKey: "The Voxray job does not match this capture."])
        }
        guard drive?.enabled != true, request.transcriptOnly != true, !Self.isVideo(source) || request.keepVideo == true else {
            throw NSError(domain: "Voxray", code: 5, userInfo: [NSLocalizedDescriptionKey:
                "This older Voxray job has incompatible storage settings. The original is available for local import in Voxray."])
        }
    }

    /// Runs in the XPC service, which can read the profile folder without giving the recorder access to it.
    mutating func verifyFiledCopy(id expectedID: UUID) throws {
        let files = FileManager.default
        let source = URL(fileURLWithPath: request.recording)
        let audio = URL(fileURLWithPath: recording)
        let folder = audio.deletingLastPathComponent()
        let copy = Self.isVideo(source) ? folder.appendingPathComponent("video." + source.pathExtension) : audio
        let marker = folder.appendingPathComponent(".voxray-recording-id")
        let wantsTranscript = request.transcribe ?? true
        try validateLocalImport(id: expectedID, source: source, profile: request.profile, transcribe: wantsTranscript)
        guard stage == (wantsTranscript ? "ready" : "stored"), error == nil,
              UUID(uuidString: try String(contentsOf: marker, encoding: .utf8)) == expectedID,
              try Self.hasContent(audio), try Self.hasContent(copy),
              copy.resolvingSymlinksInPath().standardizedFileURL != source.resolvingSymlinksInPath().standardizedFileURL else {
            throw CocoaError(.fileReadCorruptFile)
        }
        if wantsTranscript {
            let text = folder.appendingPathComponent("transcript.txt")
            guard text.path == transcript, try Self.hasContent(text) else { throw CocoaError(.fileReadCorruptFile) }
        }
        do {
            guard try Self.hasContent(source) else { throw CocoaError(.fileReadCorruptFile) }
        } catch CocoaError.fileReadNoSuchFile {
            // Cleanup may have finished immediately before the recorder was interrupted.
            originalVerified = false
            return
        }
        guard files.contentsEqual(atPath: source.path, andPath: copy.path) else {
            throw NSError(domain: "Voxray", code: 6, userInfo: [NSLocalizedDescriptionKey: "The filed recording differs from the original. Both copies were kept."])
        }
        originalVerified = true
    }

    private static func hasContent(_ file: URL) throws -> Bool {
        let values = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        return values.isRegularFile == true && values.isSymbolicLink == false && (values.fileSize ?? 0) > 0
    }
}
