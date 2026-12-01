import Foundation

public actor LocalWorldStore {
    private var worlds: [String: GameWorldState]
    private var privateCodes: [String: String]

    public init(definitions: [WorldDefinition] = WorldDefinition.defaults) {
        self.worlds = Dictionary(uniqueKeysWithValues: definitions.map { definition in
            (definition.id, GameWorldState(id: definition.id, definition: definition))
        })
        self.privateCodes = [:]
    }

    public func listWorlds() -> [WorldInfo] {
        worlds.values.map(info).sorted { $0.name < $1.name }
    }

    public func createWorld(_ request: CreateWorldRequest) throws -> WorldInfo {
        let id = request.name.lowercased().filter { $0.isLetter || $0.isNumber }.prefix(16)
        let worldID = "\(id)-\(Int.random(in: 1000...9999))"
        let base = WorldDefinition.defaults.first { $0.kind == request.kind } ?? WorldDefinition.defaults[0]
        var definition = base
        definition.id = worldID
        definition.name = request.name
        definition.mode = request.mode
        definition.isPublic = request.isPublic
        worlds[worldID] = GameWorldState(id: worldID, definition: definition)
        if !request.isPublic {
            privateCodes[worldID] = request.code ?? String(Int.random(in: 100000...999999))
        }
        return info(worlds[worldID]!)
    }

    public func join(worldID: String, code: String?, profile: PlayerProfile, isBot: Bool = false) throws -> CursorPlayer {
        guard var world = worlds[worldID] else { throw GameError.worldNotFound }
        if let expected = privateCodes[worldID], expected != code { throw GameError.invalidWorldCode }
        guard world.players.count < world.definition.maxPlayers else { throw GameError.worldFull }
        var player = CursorPlayer(
            id: profile.id,
            name: profile.name,
            position: GameEngine.spawnPoint(index: world.players.count, radius: world.arenaRadius),
            status: world.phase == .running ? .spectator : .lobby,
            colorHex: profile.colorHex,
            skin: profile.skin,
            isBot: isBot
        )
        if world.phase == .running { player.velocity = .zero }
        world.players[player.id] = player
        worlds[worldID] = world
        return player
    }

    public func leave(playerID: UUID) {
        for id in worlds.keys {
            guard var world = worlds[id] else { continue }
            world.players.removeValue(forKey: playerID)
            if !world.players.values.contains(where: { !$0.isBot }) {
                world.players.removeAll()
                GameEngine.resetToLobby(world: &world)
            }
            worlds[id] = world
        }
    }

    public func applyInput(_ input: PlayerInputMessage, playerID: UUID, now: TimeInterval) {
        for id in worlds.keys {
            if var player = worlds[id]?.players[playerID] {
                GameEngine.apply(input: input, to: &player, at: now)
                worlds[id]?.players[playerID] = player
            }
        }
    }

    public func tick(deltaTime: TimeInterval, now: TimeInterval) -> [WorldSnapshot] {
        var snapshots: [WorldSnapshot] = []
        for id in worlds.keys {
            guard var world = worlds[id] else { continue }
            updateBots(in: &world, now: now)
            if world.phase == .waiting, world.players.count >= 2 {
                GameEngine.startRound(world: &world, now: now)
            }
            _ = GameEngine.step(world: &world, deltaTime: deltaTime, now: now)
            worlds[id] = world
            snapshots.append(snapshot(world))
        }
        return snapshots
    }

    public func tick(worldID: String, deltaTime: TimeInterval, now: TimeInterval) -> WorldSnapshot? {
        guard var world = worlds[worldID] else { return nil }
        updateBots(in: &world, now: now)
        if world.phase == .waiting, world.players.count >= 2 {
            GameEngine.startRound(world: &world, now: now)
        }
        _ = GameEngine.step(world: &world, deltaTime: deltaTime, now: now)
        worlds[worldID] = world
        return snapshot(world)
    }

    public func snapshot(for worldID: String) -> WorldSnapshot? {
        worlds[worldID].map(snapshot)
    }

    private func updateBots(in world: inout GameWorldState, now: TimeInterval) {
        let botCount = world.players.values.filter(\.isBot).count
        if world.phase == .waiting, world.players.count == 1, botCount < 3 {
            for index in botCount..<3 {
                let profile = PlayerProfile(name: "Bot \(index + 1)", colorHex: ["#F72585", "#B8F25D", "#FFD166"][index % 3], skin: CursorSkin.allCases[(index + 1) % CursorSkin.allCases.count])
                let bot = CursorPlayer(id: profile.id, name: profile.name, position: GameEngine.spawnPoint(index: world.players.count, radius: world.arenaRadius), status: .lobby, colorHex: profile.colorHex, skin: profile.skin, isBot: true)
                world.players[bot.id] = bot
            }
        }
        for id in world.players.keys {
            guard var bot = world.players[id], bot.isBot, bot.status == .alive || bot.status == .lobby else { continue }
            let inward = (Vector2.zero - bot.position).normalized()
            let wobble = Vector2(x: cos(now + Double(id.uuidString.hashValue % 17)), y: sin(now * 0.8))
            bot.target = bot.position + (inward * 180 + wobble * 120)
            if Double.random(in: 0...1) < 0.006, GameEngine.canDash(bot, at: now) {
                GameEngine.apply(input: PlayerInputMessage(sequence: 0, target: bot.target, wantsDash: true), to: &bot, at: now)
            }
            world.players[id] = bot
        }
    }

    private func snapshot(_ world: GameWorldState) -> WorldSnapshot {
        WorldSnapshot(worldID: world.id, serverTime: Date().timeIntervalSince1970, phase: world.phase, arenaRadius: world.arenaRadius, gravity: world.gravity, players: Array(world.players.values), winnerID: world.winnerID)
    }

    private func info(_ world: GameWorldState) -> WorldInfo {
        WorldInfo(id: world.id, name: world.definition.name, mode: world.definition.mode, kind: world.definition.kind, playerCount: world.players.count, maxPlayers: world.definition.maxPlayers, isPublic: world.definition.isPublic, code: privateCodes[world.id], region: world.definition.region, phase: world.phase)
    }
}

public enum GameError: LocalizedError, Sendable {
    case worldNotFound
    case invalidWorldCode
    case worldFull

    public var errorDescription: String? {
        switch self {
        case .worldNotFound: "Welt nicht gefunden."
        case .invalidWorldCode: "Der Weltcode ist ungültig."
        case .worldFull: "Diese Welt ist voll."
        }
    }
}
