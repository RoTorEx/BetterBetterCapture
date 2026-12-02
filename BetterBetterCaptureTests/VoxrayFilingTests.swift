import Foundation
import Testing
@testable import BetterBetterCapture

@MainActor struct VoxrayFilingTests {
    @Test(arguments: ["m4a", "wav", "mov", "mp4"], [false, true])
    func legacySessionsSubmitLocalMedia(fileExtension: String, supportsDrive: Bool) throws {
        let session = CaptureSession(id: UUID(), startedAt: Date(), directory: URL(fileURLWithPath: "/tmp"),
                                     name: "Daily", profile: "project", state: "saved",
                                     savedFile: URL(fileURLWithPath: "/tmp/call." + fileExtension), transcribe: false)
        var old = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(session)) as? [String: Any])
        old["googleDrive"] = true
        old["driveFolder"] = "previous-folder"
        old["transcriptOnly"] = true
        old["keepVideo"] = false
        let loaded = try JSONDecoder().decode(CaptureSession.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(loaded.deleteOriginal == nil)

        var discovery: [String: Any] = ["id": "project", "calls_dir": "/calls"]
        if supportsDrive { discovery.merge(["drive_supported": true, "google_drive": true]) { _, new in new } }
        let profile = try JSONDecoder().decode(VoxrayProfile.self, from: JSONSerialization.data(withJSONObject: discovery))
        let request = try VoxrayRequest(session: loaded, destination: profile)
        let payload = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(request)) as? [String: Any])
        #expect(payload["google_drive"] as? Bool == (supportsDrive ? false : nil))
        #expect(payload["drive_folder"] == nil)
        #expect(payload["transcript_only"] == nil)
        #expect(payload["transcribe"] as? Bool == false)
        #expect(payload["keep_video"] as? Bool == ["mov", "mp4"].contains(fileExtension))
        #expect(payload["profile"] as? String == "project")
    }

    @Test(arguments: ["m4a", "mov"], [false, true])
    func filedMediaSurvivesOptionalOriginalDeletion(fileExtension: String, transcribe: Bool) async throws {
        for deleteOriginal in [false, true] {
            let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).resolvingSymlinksInPath()
            defer { try? FileManager.default.removeItem(at: root) }
            let filing = try Filing(root: root, fileExtension: fileExtension, transcribe: transcribe, deleteOriginal: deleteOriginal)
            let reopened = CaptureSessionStore(registry: root.appending(path: "registry"))
            await CallWorkflow(store: reopened, client: filing.client).refresh()

            let saved = try #require(reopened.sessions.first)
            #expect(saved.state == (transcribe ? "ready" : "filed"))
            #expect(saved.error == nil)
            #expect((saved.savedFile == nil) == deleteOriginal)
            #expect((saved.transcript != nil) == transcribe)
            #expect(filing.client.runs == (deleteOriginal ? [true] : []))
            for file in [filing.source, filing.raw, filing.recovery] {
                #expect(FileManager.default.fileExists(atPath: file.path) == !deleteOriginal)
            }
            #expect(try Data(contentsOf: filing.copy) == filing.samples)
            #expect(FileManager.default.fileExists(atPath: filing.job.recording))
            #expect(FileManager.default.fileExists(atPath: filing.job.transcript) == transcribe)
            #expect(FileManager.default.fileExists(atPath: filing.unrelated.path))
            #expect(FileManager.default.fileExists(atPath: saved.directory.appending(path: "session.json").path))
        }
    }

    @Test(arguments: ["changed video", "missing audio", "missing transcript", "different capture"])
    func incompleteOrWrongProfileCopyPreservesOriginals(problem: String) async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).resolvingSymlinksInPath()
        defer { try? FileManager.default.removeItem(at: root) }
        let filing = try Filing(root: root, fileExtension: "mov", transcribe: true, deleteOriginal: true)
        switch problem {
        case "changed video": try Data(repeating: 0, count: filing.samples.count).write(to: filing.copy)
        case "missing audio": try FileManager.default.removeItem(atPath: filing.job.recording)
        case "missing transcript": try FileManager.default.removeItem(atPath: filing.job.transcript)
        default: try Data(UUID().uuidString.utf8).write(to: filing.folder.appending(path: ".voxray-recording-id"))
        }
        let workflow = CallWorkflow(store: filing.store, client: filing.client)
        await workflow.refresh()
        #expect(workflow.integrationError != nil)
        #expect(filing.store.sessions.first?.state == "saved")
        #expect(try Data(contentsOf: filing.source) == filing.samples)
        #expect(FileManager.default.fileExists(atPath: filing.raw.path))
        #expect(FileManager.default.fileExists(atPath: filing.recovery.path))
    }

    @Test(arguments: [false, true])
    func retryWithMissingOriginalOnlyFinishesAnEmptyCleanup(allRemoved: Bool) async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).resolvingSymlinksInPath()
        defer { try? FileManager.default.removeItem(at: root) }
        let filing = try Filing(root: root, fileExtension: "m4a", transcribe: false, deleteOriginal: true)
        try FileManager.default.removeItem(at: filing.source)
        if allRemoved {
            try FileManager.default.removeItem(at: filing.raw)
            try FileManager.default.removeItem(at: filing.recovery)
        }
        await CallWorkflow(store: filing.store, client: filing.client).refresh()
        #expect(filing.store.sessions.first?.state == (allRemoved ? "filed" : "saved"))
        #expect(FileManager.default.fileExists(atPath: filing.raw.path) == !allRemoved)
        #expect(FileManager.default.fileExists(atPath: filing.recovery.path) == !allRemoved)
        #expect(try Data(contentsOf: filing.copy) == filing.samples)
    }

    @Test func verifiedCopyCannotDeleteAnotherRecordingInTheSameOutputFolder() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).resolvingSymlinksInPath()
        defer { try? FileManager.default.removeItem(at: root) }
        let filing = try Filing(root: root, fileExtension: "m4a", transcribe: false, deleteOriginal: true)
        var session = try #require(filing.store.sessions.first)
        session.savedFile = filing.unrelated
        try filing.store.save(session)
        filing.client.job = VoxrayJob(id: filing.job.id, stage: "stored", recording: filing.job.recording,
                                      transcript: filing.job.transcript, error: nil, request: .init(recording: filing.unrelated.path, profile: "project", transcribe: false))
        await CallWorkflow(store: filing.store, client: filing.client).refresh()
        #expect(filing.store.sessions.first?.error != nil)
        for file in [filing.source, filing.unrelated, filing.raw, filing.recovery] {
            #expect(try Data(contentsOf: file) == filing.samples)
        }
    }

    @Test(arguments: ["cloud", "text only", "audio only"])
    func incompatibleUnfinishedJobsAreNeverRun(setting: String) async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).resolvingSymlinksInPath()
        defer { try? FileManager.default.removeItem(at: root) }
        let filing = try Filing(root: root, fileExtension: "mov", transcribe: true, deleteOriginal: false)
        var request = filing.job.request
        request.transcriptOnly = setting == "text only"
        request.keepVideo = setting != "audio only"
        filing.client.job = VoxrayJob(id: filing.job.id, stage: "failed", recording: filing.job.recording, transcript: filing.job.transcript,
                                      error: "Previous attempt failed", request: request, drive: .init(enabled: setting == "cloud"))
        let workflow = CallWorkflow(store: filing.store, client: filing.client)
        await workflow.refresh()
        #expect(filing.client.runs.isEmpty)
        #expect(workflow.integrationError != nil)
        #expect(try Data(contentsOf: filing.source) == filing.samples)
    }
}

@MainActor private struct Filing {
    let store: CaptureSessionStore
    let client: FiledVoxray
    let job: VoxrayJob
    let folder: URL
    let source: URL
    let raw: URL
    let recovery: URL
    let unrelated: URL
    let copy: URL
    let samples = Data("recorded samples".utf8)

    init(root: URL, fileExtension: String, transcribe: Bool, deleteOriginal: Bool) throws {
        store = CaptureSessionStore(registry: root.appending(path: "registry"))
        var session = try store.begin(directory: root, name: "Daily", profile: "project")
        source = root.appending(path: "Daily-" + session.id.uuidString + "." + fileExtension)
        raw = session.directory.appending(path: "original.mov")
        recovery = session.directory.appending(path: "microphone-0.partial.caf")
        unrelated = root.appending(path: "Other.m4a")
        folder = root.appending(path: "Calls/Project/Daily")
        let audio = folder.appending(path: "record.m4a")
        let transcript = folder.appending(path: "transcript.txt")
        copy = fileExtension == "mov" ? folder.appending(path: "video.mov") : audio
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for file in [source, raw, recovery, unrelated, audio, copy] { try samples.write(to: file) }
        try Data(session.id.uuidString.lowercased().utf8).write(to: folder.appending(path: ".voxray-recording-id"))
        if transcribe { try Data("Hello".utf8).write(to: transcript) }
        session.savedFile = source
        session.transcribe = transcribe
        session.deleteOriginal = deleteOriginal
        session.state = "saved"
        try store.save(session)
        job = VoxrayJob(id: session.id.uuidString, stage: transcribe ? "ready" : "stored", recording: audio.path,
                        transcript: transcript.path, error: nil, request: .init(recording: source.path, profile: "project",
                                                                              transcribe: transcribe, keepVideo: fileExtension == "mov"))
        client = FiledVoxray(job: job)
    }
}

@MainActor private final class FiledVoxray: VoxrayServing {
    var job: VoxrayJob
    var runs: [Bool] = []

    init(job: VoxrayJob) { self.job = job }
    func profiles() async throws -> [VoxrayProfile] { [VoxrayProfile(id: "project", callsDir: "/calls", driveSupported: true)] }
    func version() async throws -> String { "0.7.2" }
    func status(_ id: UUID) async throws -> VoxrayJob { job }
    func submit(_ session: CaptureSession) async throws -> VoxrayJob { throw CocoaError(.fileWriteUnknown) }
    func run(_ id: UUID, verifyCopy: Bool) async throws -> VoxrayJob {
        runs.append(verifyCopy)
        if verifyCopy { try job.verifyFiledCopy(id: id) }
        return job
    }
}
