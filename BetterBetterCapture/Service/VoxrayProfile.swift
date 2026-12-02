import Foundation

nonisolated struct VoxrayProfile: Decodable, Identifiable, Sendable {
    let id: String
    let callsDir: String
    var driveSupported: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case callsDir = "calls_dir"
        case driveSupported = "drive_supported"
    }
}
