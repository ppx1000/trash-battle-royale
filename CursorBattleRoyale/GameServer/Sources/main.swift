import CryptoKit
import Darwin
import Foundation
import Network
import SharedGameKit


struct GameServerMain {
    static func run() async throws {
        let portArgument = CommandLine.arguments.dropFirst().first
        let port = UInt16(portArgument ?? "\(OnlineServerConfiguration.defaultPort)") ?? OnlineServerConfiguration.defaultPort
        let server = WebSocketGameServer(port: port)
        try await server.start()
    }
}

actor WebSocketGameServer {
    private let port: UInt16
    private let store = LocalWorldStore()
    private var listener: NWListener?
    private var clients: [UUID: ClientSession] = [:]
    private var playerWorlds: [UUID: String] = [:]

    init(port: UInt16) {
        self.port = port
    }

    func start() async throws {
        let listener = try NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: port)!)
        listener.newConnectionHandler = { [weak self] connection in
            Task {
                await self?.accept(connection)
            }
        }
        self.listener = listener
        listener.start(queue: .global(qos: .userInitiated))
        let worldIDs = WorldDefinition.defaults.map(\.id).joined(separator: ", ")
        print("Trash Battle Royale online server listening on ws://0.0.0.0:\(port)")
        print("Online worlds available: \(worldIDs)")
        fflush(stdout)

        Task {
            await self.tickLoop()
        }

        while true {
            try await Task.sleep(for: .seconds(3600))
        }
    }

    private func accept(_ connection: NWConnection) async {
        connection.start(queue: .global(qos: .userInitiated))
        do {
            try await performHandshake(connection)
            let session = ClientSession(id: UUID(), connection: connection)
            clients[session.id] = session
            await receiveLoop(sessionID: session.id)
        } catch {
            print("Handshake failed: \(error.localizedDescription)")
            connection.cancel()
        }
    }

    private func receiveLoop(sessionID: UUID) async {
        guard let session = clients[sessionID] else { return }
        while true {
            do {
                let data = try await session.receiveFrame()
                guard let text = String(data: data, encoding: .utf8) else { continue }
                try await handle(text: text, sessionID: sessionID)
            } catch {
                await disconnect(sessionID)
                return
            }
        }
    }

    private func handle(text: String, sessionID: UUID) async throws {
        let envelope = try NetworkCodec.decode(text)
        let now = Date().timeIntervalSince1970
        switch envelope {
        case .connectRequest(let request):
            let playerID = request.profile.id
            clients[sessionID]?.playerID = playerID
            let response = ConnectResponse(playerID: playerID, worlds: await store.listWorlds())
            await send(.connectResponse(response), to: sessionID)

        case .joinWorldRequest(let request):
            guard let profile = profile(for: sessionID) else {
                await send(.error(ErrorMessage(message: "Erst verbinden, dann Welt betreten.")), to: sessionID)
                return
            }
            do {
                let player = try await store.join(worldID: request.worldID, code: request.code, profile: profile)
                playerWorlds[player.id] = request.worldID
                await broadcast(.playerJoined(PlayerJoinedMessage(player: player)), worldID: request.worldID)
                if let snapshot = await store.snapshot(for: request.worldID) {
                    await send(.worldSnapshot(snapshot), to: sessionID)
                }
            } catch {
                await send(.error(ErrorMessage(message: error.localizedDescription)), to: sessionID)
            }

        case .leaveWorldRequest:
            if let playerID = clients[sessionID]?.playerID {
                let worldID = playerWorlds[playerID]
                await store.leave(playerID: playerID)
                playerWorlds[playerID] = nil
                if let worldID {
                    await broadcast(.playerLeft(PlayerLeftMessage(playerID: playerID)), worldID: worldID)
                }
            }

        case .createWorldRequest(let request):
            do {
                _ = try await store.createWorld(request)
                if let playerID = clients[sessionID]?.playerID {
                    await send(.connectResponse(ConnectResponse(playerID: playerID, worlds: await store.listWorlds())), to: sessionID)
                }
            } catch {
                await send(.error(ErrorMessage(message: error.localizedDescription)), to: sessionID)
            }

        case .playerInput(let input):
            if let playerID = clients[sessionID]?.playerID {
                await store.applyInput(input, playerID: playerID, now: now)
            }

        case .ping(let ping):
            await send(.pong(PongMessage(sentAt: ping.sentAt, serverTime: now)), to: sessionID)

        default:
            break
        }
    }

    private func profile(for sessionID: UUID) -> PlayerProfile? {
        guard let playerID = clients[sessionID]?.playerID else { return nil }
        return PlayerProfile(id: playerID, name: "Player \(String(playerID.uuidString.prefix(4)))")
    }

    private func tickLoop() async {
        var last = Date().timeIntervalSince1970
        while true {
            let now = Date().timeIntervalSince1970
            let dt = now - last
            last = now
            let snapshots = await store.tick(deltaTime: dt, now: now)
            for snapshot in snapshots {
                await broadcast(.worldSnapshot(snapshot), worldID: snapshot.worldID)
            }
            try? await Task.sleep(for: .milliseconds(Int(1000 / GameConstants.snapshotRate)))
        }
    }

    private func broadcast(_ envelope: NetworkEnvelope, worldID: String) async {
        let recipients = clients.filter { _, session in
            guard let playerID = session.playerID else { return false }
            return playerWorlds[playerID] == worldID
        }.map(\.key)
        for id in recipients {
            await send(envelope, to: id)
        }
    }

    private func send(_ envelope: NetworkEnvelope, to sessionID: UUID) async {
        guard let text = try? NetworkCodec.encode(envelope), let data = text.data(using: .utf8), let session = clients[sessionID] else { return }
        do {
            try await session.sendFrame(data)
        } catch {
            await disconnect(sessionID)
        }
    }

    private func disconnect(_ sessionID: UUID) async {
        guard let session = clients.removeValue(forKey: sessionID) else { return }
        session.connection.cancel()
        if let playerID = session.playerID {
            let worldID = playerWorlds[playerID]
            playerWorlds[playerID] = nil
            await store.leave(playerID: playerID)
            if let worldID {
                await broadcast(.playerLeft(PlayerLeftMessage(playerID: playerID)), worldID: worldID)
            }
        }
    }

    private func performHandshake(_ connection: NWConnection) async throws {
        let data = try await connection.receiveUntil(separator: Data("\r\n\r\n".utf8), maxLength: 8192)
        guard let request = String(data: data, encoding: .utf8),
              let keyLine = request.components(separatedBy: "\r\n").first(where: { $0.lowercased().hasPrefix("sec-websocket-key:") }) else {
            throw ServerError.invalidHandshake
        }
        let key = keyLine.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
        let accept = websocketAccept(key)
        let response = [
            "HTTP/1.1 101 Switching Protocols",
            "Upgrade: websocket",
            "Connection: Upgrade",
            "Sec-WebSocket-Accept: \(accept)",
            "",
            ""
        ].joined(separator: "\r\n")
        try await connection.sendAll(Data(response.utf8))
    }

    private func websocketAccept(_ key: String) -> String {
        let magic = key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
        let digest = Insecure.SHA1.hash(data: Data(magic.utf8))
        return Data(digest).base64EncodedString()
    }
}

final class ClientSession: @unchecked Sendable {
    let id: UUID
    let connection: NWConnection
    var playerID: UUID?

    init(id: UUID, connection: NWConnection) {
        self.id = id
        self.connection = connection
    }

    func receiveFrame() async throws -> Data {
        let header = try await connection.receiveExactly(length: 2)
        let bytes = [UInt8](header)
        let opcode = bytes[0] & 0x0F
        if opcode == 0x8 { throw ServerError.closed }
        var length = Int(bytes[1] & 0x7F)
        let masked = (bytes[1] & 0x80) != 0
        if length == 126 {
            let extended = [UInt8](try await connection.receiveExactly(length: 2))
            length = Int(extended[0]) << 8 | Int(extended[1])
        } else if length == 127 {
            let extended = [UInt8](try await connection.receiveExactly(length: 8))
            length = extended.reduce(0) { ($0 << 8) | Int($1) }
        }
        let mask = masked ? [UInt8](try await connection.receiveExactly(length: 4)) : []
        var payload = [UInt8](try await connection.receiveExactly(length: length))
        if masked {
            for i in payload.indices {
                payload[i] ^= mask[i % 4]
            }
        }
        return Data(payload)
    }

    func sendFrame(_ data: Data) async throws {
        var frame = Data([0x81])
        if data.count < 126 {
            frame.append(UInt8(data.count))
        } else if data.count <= UInt16.max {
            frame.append(126)
            frame.append(UInt8((data.count >> 8) & 0xFF))
            frame.append(UInt8(data.count & 0xFF))
        } else {
            frame.append(127)
            for shift in stride(from: 56, through: 0, by: -8) {
                frame.append(UInt8((data.count >> shift) & 0xFF))
            }
        }
        frame.append(data)
        try await connection.sendAll(frame)
    }
}

enum ServerError: Error {
    case invalidHandshake
    case closed
    case receiveFailed
}

extension NWConnection {
    func receiveExactly(length: Int) async throws -> Data {
        var result = Data()
        while result.count < length {
            let chunk = try await receiveMinimumIncomplete(minimumLength: 1, maximumLength: length - result.count)
            result.append(chunk)
        }
        return result
    }

    func receiveUntil(separator: Data, maxLength: Int) async throws -> Data {
        var result = Data()
        while result.count < maxLength {
            let chunk = try await receiveMinimumIncomplete(minimumLength: 1, maximumLength: 1024)
            result.append(chunk)
            if result.range(of: separator) != nil {
                return result
            }
        }
        throw ServerError.invalidHandshake
    }

    private func receiveMinimumIncomplete(minimumLength: Int, maximumLength: Int) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            receive(minimumIncompleteLength: minimumLength, maximumLength: maximumLength) { data, _, isComplete, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let data, !data.isEmpty {
                    continuation.resume(returning: data)
                } else if isComplete {
                    continuation.resume(throwing: ServerError.closed)
                } else {
                    continuation.resume(throwing: ServerError.receiveFailed)
                }
            }
        }
    }

    func sendAll(_ data: Data) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            send(content: data, completion: .contentProcessed { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            })
        }
    }
}

do {
    try await GameServerMain.run()
} catch {
    fputs("GameServer failed: \(error.localizedDescription)\n", stderr)
    exit(EXIT_FAILURE)
}
