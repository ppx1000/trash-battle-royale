import Foundation

public let protocolVersion = 1

public struct ConnectRequest: Codable, Sendable {
    public var version: Int
    public var profile: PlayerProfile
    public init(version: Int = protocolVersion, profile: PlayerProfile) {
        self.version = version
        self.profile = profile
    }
}

public struct ConnectResponse: Codable, Sendable {
    public var version: Int
    public var playerID: UUID
    public var worlds: [WorldInfo]
    public init(version: Int = protocolVersion, playerID: UUID, worlds: [WorldInfo]) {
        self.version = version
        self.playerID = playerID
        self.worlds = worlds
    }
}

public struct JoinWorldRequest: Codable, Sendable {
    public var version: Int
    public var worldID: String
    public var code: String?
    public init(version: Int = protocolVersion, worldID: String, code: String? = nil) {
        self.version = version
        self.worldID = worldID
        self.code = code
    }
}

public struct LeaveWorldRequest: Codable, Sendable {
    public var version: Int
    public init(version: Int = protocolVersion) { self.version = version }
}

public struct CreateWorldRequest: Codable, Sendable {
    public var version: Int
    public var name: String
    public var kind: WorldKind
    public var mode: GameMode
    public var isPublic: Bool
    public var code: String?
    public init(version: Int = protocolVersion, name: String, kind: WorldKind, mode: GameMode, isPublic: Bool, code: String? = nil) {
        self.version = version
        self.name = name
        self.kind = kind
        self.mode = mode
        self.isPublic = isPublic
        self.code = code
    }
}

public struct PlayerInputMessage: Codable, Sendable {
    public var version: Int
    public var sequence: Int
    public var target: Vector2?
    public var moveDirection: Vector2
    public var wantsDash: Bool
    public var emote: Emote?
    public init(version: Int = protocolVersion, sequence: Int, target: Vector2?, moveDirection: Vector2 = .zero, wantsDash: Bool = false, emote: Emote? = nil) {
        self.version = version
        self.sequence = sequence
        self.target = target
        self.moveDirection = moveDirection
        self.wantsDash = wantsDash
        self.emote = emote
    }
}

public struct WorldSnapshot: Codable, Sendable {
    public var version: Int
    public var worldID: String
    public var serverTime: TimeInterval
    public var phase: RoundPhase
    public var arenaRadius: Double
    public var gravity: Vector2
    public var players: [CursorPlayer]
    public var winnerID: UUID?
    public var lastProcessedInput: Int?
    public init(version: Int = protocolVersion, worldID: String, serverTime: TimeInterval, phase: RoundPhase, arenaRadius: Double, gravity: Vector2 = .zero, players: [CursorPlayer], winnerID: UUID? = nil, lastProcessedInput: Int? = nil) {
        self.version = version
        self.worldID = worldID
        self.serverTime = serverTime
        self.phase = phase
        self.arenaRadius = arenaRadius
        self.gravity = gravity
        self.players = players
        self.winnerID = winnerID
        self.lastProcessedInput = lastProcessedInput
    }
}

public struct PlayerJoinedMessage: Codable, Sendable {
    public var version: Int
    public var player: CursorPlayer
    public init(version: Int = protocolVersion, player: CursorPlayer) {
        self.version = version
        self.player = player
    }
}

public struct PlayerLeftMessage: Codable, Sendable {
    public var version: Int
    public var playerID: UUID
    public init(version: Int = protocolVersion, playerID: UUID) {
        self.version = version
        self.playerID = playerID
    }
}

public struct RoundStateMessage: Codable, Sendable {
    public var version: Int
    public var phase: RoundPhase
    public var countdown: Double?
    public var winnerID: UUID?
    public init(version: Int = protocolVersion, phase: RoundPhase, countdown: Double? = nil, winnerID: UUID? = nil) {
        self.version = version
        self.phase = phase
        self.countdown = countdown
        self.winnerID = winnerID
    }
}

public struct EliminationMessage: Codable, Sendable {
    public var version: Int
    public var playerID: UUID
    public var byPlayerID: UUID?
    public init(version: Int = protocolVersion, playerID: UUID, byPlayerID: UUID? = nil) {
        self.version = version
        self.playerID = playerID
        self.byPlayerID = byPlayerID
    }
}

public struct PingMessage: Codable, Sendable {
    public var version: Int
    public var sentAt: TimeInterval
    public init(version: Int = protocolVersion, sentAt: TimeInterval) {
        self.version = version
        self.sentAt = sentAt
    }
}

public struct PongMessage: Codable, Sendable {
    public var version: Int
    public var sentAt: TimeInterval
    public var serverTime: TimeInterval
    public init(version: Int = protocolVersion, sentAt: TimeInterval, serverTime: TimeInterval) {
        self.version = version
        self.sentAt = sentAt
        self.serverTime = serverTime
    }
}

public struct ErrorMessage: Codable, Sendable {
    public var version: Int
    public var message: String
    public init(version: Int = protocolVersion, message: String) {
        self.version = version
        self.message = message
    }
}

public enum NetworkEnvelope: Codable, Sendable {
    case connectRequest(ConnectRequest)
    case connectResponse(ConnectResponse)
    case joinWorldRequest(JoinWorldRequest)
    case leaveWorldRequest(LeaveWorldRequest)
    case createWorldRequest(CreateWorldRequest)
    case playerInput(PlayerInputMessage)
    case worldSnapshot(WorldSnapshot)
    case playerJoined(PlayerJoinedMessage)
    case playerLeft(PlayerLeftMessage)
    case roundState(RoundStateMessage)
    case elimination(EliminationMessage)
    case ping(PingMessage)
    case pong(PongMessage)
    case error(ErrorMessage)

    private enum CodingKeys: String, CodingKey { case type, payload }
    private enum MessageType: String, Codable {
        case connectRequest, connectResponse, joinWorldRequest, leaveWorldRequest, createWorldRequest
        case playerInput, worldSnapshot, playerJoined, playerLeft, roundState, elimination, ping, pong, error
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(MessageType.self, forKey: .type)
        switch type {
        case .connectRequest: self = .connectRequest(try container.decode(ConnectRequest.self, forKey: .payload))
        case .connectResponse: self = .connectResponse(try container.decode(ConnectResponse.self, forKey: .payload))
        case .joinWorldRequest: self = .joinWorldRequest(try container.decode(JoinWorldRequest.self, forKey: .payload))
        case .leaveWorldRequest: self = .leaveWorldRequest(try container.decode(LeaveWorldRequest.self, forKey: .payload))
        case .createWorldRequest: self = .createWorldRequest(try container.decode(CreateWorldRequest.self, forKey: .payload))
        case .playerInput: self = .playerInput(try container.decode(PlayerInputMessage.self, forKey: .payload))
        case .worldSnapshot: self = .worldSnapshot(try container.decode(WorldSnapshot.self, forKey: .payload))
        case .playerJoined: self = .playerJoined(try container.decode(PlayerJoinedMessage.self, forKey: .payload))
        case .playerLeft: self = .playerLeft(try container.decode(PlayerLeftMessage.self, forKey: .payload))
        case .roundState: self = .roundState(try container.decode(RoundStateMessage.self, forKey: .payload))
        case .elimination: self = .elimination(try container.decode(EliminationMessage.self, forKey: .payload))
        case .ping: self = .ping(try container.decode(PingMessage.self, forKey: .payload))
        case .pong: self = .pong(try container.decode(PongMessage.self, forKey: .payload))
        case .error: self = .error(try container.decode(ErrorMessage.self, forKey: .payload))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .connectRequest(let payload):
            try container.encode(MessageType.connectRequest, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .connectResponse(let payload):
            try container.encode(MessageType.connectResponse, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .joinWorldRequest(let payload):
            try container.encode(MessageType.joinWorldRequest, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .leaveWorldRequest(let payload):
            try container.encode(MessageType.leaveWorldRequest, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .createWorldRequest(let payload):
            try container.encode(MessageType.createWorldRequest, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .playerInput(let payload):
            try container.encode(MessageType.playerInput, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .worldSnapshot(let payload):
            try container.encode(MessageType.worldSnapshot, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .playerJoined(let payload):
            try container.encode(MessageType.playerJoined, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .playerLeft(let payload):
            try container.encode(MessageType.playerLeft, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .roundState(let payload):
            try container.encode(MessageType.roundState, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .elimination(let payload):
            try container.encode(MessageType.elimination, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .ping(let payload):
            try container.encode(MessageType.ping, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .pong(let payload):
            try container.encode(MessageType.pong, forKey: .type)
            try container.encode(payload, forKey: .payload)
        case .error(let payload):
            try container.encode(MessageType.error, forKey: .type)
            try container.encode(payload, forKey: .payload)
        }
    }
}

public enum NetworkCodec {
    public static let encoder = JSONEncoder()
    public static let decoder = JSONDecoder()

    public static func encode(_ envelope: NetworkEnvelope) throws -> String {
        String(decoding: try encoder.encode(envelope), as: UTF8.self)
    }

    public static func decode(_ text: String) throws -> NetworkEnvelope {
        try decoder.decode(NetworkEnvelope.self, from: Data(text.utf8))
    }
}
