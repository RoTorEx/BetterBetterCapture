import Foundation
import Observation

@Observable @MainActor final class CallWorkflow {
    let store: CaptureSessionStore
    var name = ""
    var profile = ""
    var transcribe = true
    var deleteOriginal = false

    private(set) var profiles: [VoxrayProfile] = []
    private(set) var version: String?
    private(set) var integrationError: String?
    private(set) var activeJobs: Set<UUID> = []
    private let client: any VoxrayServing

    init(store: CaptureSessionStore? = nil, client: (any VoxrayServing)? = nil) {
        self.store = store ?? CaptureSessionStore()
        self.client = client ?? VoxrayClient()
    }

    func refresh() async {
        version = try? await client.version()
        do {
            profiles = try await client.profiles()
            integrationError = nil
        } catch { integrationError = error.localizedDescription }
        // A helper or app restart does not lose accepted jobs. The OS lock prevents duplicates.
        for session in store.sessions where session.state == "transcribing" ||
            (session.state == "saved" && !session.profile.isEmpty) {
            guard !activeJobs.contains(session.id) else { continue }
            await process(session)
        }
    }

    /// Freeze routing when Stop is accepted, before capture shutdown or queued processing.
    func finishCapture(_ original: CaptureSession) -> CaptureSession {
        var session = original
        applyChoices(to: &session)
        session.state = "processing"
        try? store.save(session)
        name = ""
        profile = ""
        transcribe = true
        deleteOriginal = false
        return session
    }

    private func applyChoices(to session: inout CaptureSession) {
        session.name = name
        session.profile = profile
        session.transcribe = transcribe
        session.deleteOriginal = !profile.isEmpty && deleteOriginal
    }

    func process(_ original: CaptureSession, assignCurrentProfile: Bool = true) async {
        guard let source = original.savedFile, !activeJobs.contains(original.id) else { return }
        var session = original
        if session.profile.isEmpty {
            guard assignCurrentProfile, !profile.isEmpty else { return }
            applyChoices(to: &session)
        }
        activeJobs.insert(session.id)
        defer { activeJobs.remove(session.id) }
        do {
            session.state = "transcribing"
            session.error = nil
            try store.save(session)
            let result = try await fileRecording(session, source: source)
            switch result.stage {
            case "ready": session.state = "ready"
            case "stored": session.state = "filed"
            default: session.state = "saved"
            }
            session.error = result.error
            integrationError = result.error
            if session.deleteOriginal == true, result.isComplete {
                try store.removeOriginalAfterFiling(session, job: result)
                session.savedFile = nil
            }
            if result.stage == "ready" { session.transcript = URL(fileURLWithPath: result.transcript) }
            try store.save(session)
        } catch {
            session.state = "saved"
            session.savedFile = source
            session.error = error.localizedDescription
            try? store.save(session)
            integrationError = error.localizedDescription
        }
    }

    private func fileRecording(_ session: CaptureSession, source: URL) async throws -> VoxrayJob {
        let job: VoxrayJob
        if let existing = try? await client.status(session.id) {
            job = existing
        } else {
            job = try await client.submit(session)
        }
        let deleteOriginal = session.deleteOriginal == true
        if job.isComplete && !deleteOriginal { return job }
        // Accepted jobs keep their original Voxray settings, even after an upgrade.
        try job.validateLocalImport(id: session.id, source: source, profile: session.profile, transcribe: session.transcribe ?? true)
        return try await client.run(session.id, verifyCopy: deleteOriginal)
    }

    func recover(_ original: CaptureSession) async {
        var session = original
        do {
            session.savedFile = try await store.recover(session)
            session.state = "saved"
            session.error = nil
            try store.save(session)
        } catch {
            session.error = error.localizedDescription
            try? store.save(session)
        }
    }
}
