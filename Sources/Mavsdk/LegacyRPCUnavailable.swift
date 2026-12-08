import Foundation
import GRPC

/// A retained legacy Swift API is not implemented by the connected MAVSDK server.
///
/// This error is returned only for a server's explicit UNIMPLEMENTED status.
/// Connection errors and failures from older servers are not relabeled.
public struct LegacyRPCUnavailable: LocalizedError, Equatable, CustomStringConvertible {
    public let api: String
    public let migration: String

    public var description: String {
        "\(api) is not implemented by the connected MAVSDK server. \(migration)"
    }

    public var errorDescription: String? { description }

    internal static func map(_ error: Error, api: String, migration: String) -> Error {
        guard let status = error as? GRPCStatus, status.code == .unimplemented else { return error }
        return LegacyRPCUnavailable(api: api, migration: migration)
    }
}

/// This legacy wrapper cannot safely encode or decode the packaged v4 protocol.
/// The client rejects it locally before opening an RPC.
public struct IncompatibleV4WireAPI: LocalizedError, Equatable {
    public let api: String
    public var errorDescription: String? {
        "\(api) is disabled because its legacy wire format is incompatible with MAVSDK v4."
    }
}
