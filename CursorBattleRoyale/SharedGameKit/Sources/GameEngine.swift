import Foundation

public struct SimulationResult: Sendable, Equatable {
    public var eliminations: [UUID] = []
    public var winnerID: UUID?
}

public struct GameWorldState: Codable, Sendable, Equatable {
    public var id: String
    public var definition: WorldDefinition
    public var players: [UUID: CursorPlayer]
    public var phase: RoundPhase
    public var arenaRadius: Double
    public var gravity: Vector2
    public var winnerID: UUID?
    public var roundStartedAt: TimeInterval?
    public var countdownEndsAt: TimeInterval?

    public init(id: String, definition: WorldDefinition, players: [UUID: CursorPlayer] = [:], phase: RoundPhase = .waiting, arenaRadius: Double? = nil) {
        self.id = id
        self.definition = definition
        self.players = players
        self.phase = phase
        self.arenaRadius = arenaRadius ?? definition.arenaRadius
        self.gravity = .zero
        self.winnerID = nil
    }
}

public enum GameEngine {
    public static func spawnPoint(index: Int, radius: Double) -> Vector2 {
        let angle = Double(index) * 2.3999632297
        let r = min(radius * 0.45, 240)
        return Vector2(x: cos(angle) * r, y: sin(angle) * r)
    }

    public static func apply(input: PlayerInputMessage, to player: inout CursorPlayer, at time: TimeInterval) {
        player.target = input.target
        if let emote = input.emote {
            player.emote = emote
        }
        if input.wantsDash, canDash(player, at: time) {
            let direction: Vector2
            if let target = input.target {
                direction = (target - player.position).normalized()
            } else {
                direction = input.moveDirection.normalized()
            }
            if direction.length > 0 {
                player.velocity = (player.velocity + direction * player.dashStrength).clamped(max: player.maxSpeed + player.dashStrength)
                player.lastDashAt = time
            }
        }
    }

    public static func canDash(_ player: CursorPlayer, at time: TimeInterval) -> Bool {
        time - player.lastDashAt >= GameConstants.dashCooldown
    }

    public static func step(world: inout GameWorldState, deltaTime rawDelta: TimeInterval, now: TimeInterval) -> SimulationResult {
        let dt = rawDelta.clamped(0...0.05)
        var result = SimulationResult()

        updatePhase(world: &world, now: now)
        updateWorldForKind(&world, deltaTime: dt, now: now)

        let keys = Array(world.players.keys)
        for id in keys {
            guard var player = world.players[id], player.status == .alive || player.status == .lobby else { continue }
            integrate(player: &player, world: world, deltaTime: dt)
            world.players[id] = player
        }

        resolveCollisions(players: &world.players)

        if world.phase == .running, world.definition.kind != .peacefulHub {
            for id in keys {
                guard var player = world.players[id], player.status == .alive else { continue }
                let safe = isInsideSafeArea(player.position, radius: player.radius, world: world)
                if safe {
                    player.outOfArenaSince = nil
                } else if let since = player.outOfArenaSince {
                    if now - since >= GameConstants.eliminationGrace {
                        eliminate(&player, mode: world.definition.mode)
                        result.eliminations.append(id)
                    }
                } else {
                    player.outOfArenaSince = now
                }
                world.players[id] = player
            }

            result.winnerID = winner(in: world)
            if let winner = result.winnerID {
                world.winnerID = winner
                world.phase = .finished
            }
        }

        return result
    }

    public static func startRound(world: inout GameWorldState, now: TimeInterval) {
        world.phase = .countdown
        world.countdownEndsAt = now + 3
        world.winnerID = nil
        world.arenaRadius = world.definition.arenaRadius
        let ids = Array(world.players.keys)
        for (index, id) in ids.enumerated() {
            guard var player = world.players[id] else { continue }
            player.position = spawnPoint(index: index, radius: world.arenaRadius)
            player.velocity = .zero
            player.status = player.isBot ? .alive : .alive
            player.lives = 3
            player.outOfArenaSince = nil
            player.score = 0
            world.players[id] = player
        }
    }

    public static func resetToLobby(world: inout GameWorldState) {
        world.phase = .waiting
        world.countdownEndsAt = nil
        world.roundStartedAt = nil
        world.winnerID = nil
        world.arenaRadius = world.definition.arenaRadius
        for id in world.players.keys {
            world.players[id]?.status = .lobby
            world.players[id]?.velocity = .zero
        }
    }

    public static func winner(in world: GameWorldState) -> UUID? {
        let alive = world.players.values.filter { $0.status == .alive && !$0.isBot || ($0.status == .alive && world.players.values.contains { !$0.isBot }) }
        let realAlive = world.players.values.filter { $0.status == .alive && !$0.isBot }
        if realAlive.count == 1, world.players.values.filter({ $0.status == .alive }).count == 1 {
            return realAlive.first?.id
        }
        if alive.count == 1, world.players.values.filter({ $0.status == .alive }).count == 1 {
            return alive.first?.id
        }
        return nil
    }

    public static func isInsideSafeArea(_ point: Vector2, radius: Double, world: GameWorldState) -> Bool {
        switch world.definition.kind {
        case .movingIslands:
            return world.definition.safeZones.contains { point.distance(to: $0.center) + radius <= $0.radius }
        default:
            return point.length + radius <= world.arenaRadius
        }
    }

    private static func updatePhase(world: inout GameWorldState, now: TimeInterval) {
        if world.phase == .countdown, let end = world.countdownEndsAt, now >= end {
            world.phase = .running
            world.roundStartedAt = now
        } else if world.phase == .finished, let started = world.roundStartedAt, now - started > GameConstants.roundDuration + 8 {
            resetToLobby(world: &world)
        }
    }

    private static func updateWorldForKind(_ world: inout GameWorldState, deltaTime: TimeInterval, now: TimeInterval) {
        guard world.phase == .running else { return }
        switch world.definition.kind {
        case .classicCircle:
            world.arenaRadius = max(world.definition.minArenaRadius, world.arenaRadius - 7 * deltaTime)
            world.gravity = .zero
        case .movingIslands:
            world.arenaRadius = world.definition.arenaRadius
            world.gravity = .zero
            for i in world.definition.safeZones.indices {
                let base = WorldDefinition.defaults.first { $0.kind == .movingIslands }?.safeZones[safe: i]?.center ?? .zero
                let t = now * 0.35 + Double(i)
                world.definition.safeZones[i].center = base + Vector2(x: cos(t) * 42, y: sin(t * 0.7) * 36)
            }
        case .gravityChaos:
            let step = Int(now / world.definition.gravityChangeInterval) % 4
            let directions = [Vector2(x: 0, y: -130), Vector2(x: 130, y: 0), Vector2(x: 0, y: 130), Vector2(x: -130, y: 0)]
            world.gravity = directions[step]
        case .peacefulHub:
            world.gravity = .zero
        }
    }

    private static func integrate(player: inout CursorPlayer, world: GameWorldState, deltaTime dt: TimeInterval) {
        let hadDashSpeed = player.velocity.length > player.maxSpeed
        let desiredDirection: Vector2
        if let target = player.target {
            desiredDirection = (target - player.position).normalized()
        } else {
            desiredDirection = .zero
        }

        if desiredDirection.length > 0 {
            player.velocity = player.velocity + desiredDirection * GameConstants.acceleration * dt
        } else {
            let damping = max(0, 1 - GameConstants.friction * dt)
            player.velocity = player.velocity * damping
        }

        player.velocity = player.velocity + world.gravity * dt
        let cap = hadDashSpeed ? player.maxSpeed + player.dashStrength : player.maxSpeed
        player.velocity = player.velocity.clamped(max: cap)
        player.position = player.position + player.velocity * dt
    }

    public static func resolveCollisions(players: inout [UUID: CursorPlayer]) {
        let ids = Array(players.keys)
        for i in 0..<ids.count {
            for j in (i + 1)..<ids.count {
                guard var a = players[ids[i]], var b = players[ids[j]] else { continue }
                guard a.status == .alive || a.status == .lobby, b.status == .alive || b.status == .lobby else { continue }
                if a.team != .none, a.team == b.team { continue }
                let delta = b.position - a.position
                let minDistance = a.radius + b.radius
                let distance = max(delta.length, 0.0001)
                guard distance < minDistance else { continue }
                let normal = delta / distance
                let overlap = minDistance - distance
                a.position = a.position - normal * (overlap * 0.5)
                b.position = b.position + normal * (overlap * 0.5)

                let relativeVelocity = b.velocity - a.velocity
                let separatingSpeed = Vector2.dot(relativeVelocity, normal)
                if separatingSpeed < 0 {
                    let impulseMagnitude = min(GameConstants.maxImpulse, -(1.25) * separatingSpeed / (1 / a.mass + 1 / b.mass))
                    let impulse = normal * impulseMagnitude
                    a.velocity = (a.velocity - impulse * (1 / a.mass) * a.knockbackFactor).clamped(max: a.maxSpeed + a.dashStrength)
                    b.velocity = (b.velocity + impulse * (1 / b.mass) * b.knockbackFactor).clamped(max: b.maxSpeed + b.dashStrength)
                }
                players[a.id] = a
                players[b.id] = b
            }
        }
    }

    private static func eliminate(_ player: inout CursorPlayer, mode: GameMode) {
        switch mode {
        case .knockout:
            player.lives -= 1
            if player.lives > 0 {
                player.position = .zero
                player.velocity = .zero
                player.outOfArenaSince = nil
            } else {
                player.status = .eliminated
            }
        case .battleRoyale, .teamBattle, .coinRush:
            player.status = .eliminated
            player.velocity = .zero
        }
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
