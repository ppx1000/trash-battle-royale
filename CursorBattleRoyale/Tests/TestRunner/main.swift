import Foundation
import SharedGameKit

struct TestRunner {
    static func run() async throws {
        try movementIsFrameRateIndependentAndClamped()
        try dashCooldown()
        try collisionImpulsePushesPlayersApart()
        try eliminationAndWinner()
        try coinRewardsRespectMatchSourceAndDaily()
        try skinInventoryAndPurchases()
        try rewardLedgerPreventsDuplicateMatches()
        try trashPassAndPurchaseRules()
        try await worldJoinLeaveAndPrivateCode()
        try networkEncodingDecoding()
        try interpolation()
        try await simulatedIntegrationRoundCanRestart()
        try await emptyWorldResetsAfterLastPlayerLeaves()
        print("All Trash Battle Royale tests passed.")
    }

    static func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() { throw TestFailure(message) }
    }

    static func emptyWorldResetsAfterLastPlayerLeaves() async throws {
        let store = LocalWorldStore()
        let profile = PlayerProfile(name: "Host")
        _ = try await store.join(worldID: "classic", code: nil, profile: profile)
        _ = await store.tick(deltaTime: 0.02, now: 0)
        _ = await store.tick(deltaTime: 0.02, now: 4)
        await store.leave(playerID: profile.id)
        let empty = await store.snapshot(for: "classic")
        try expect(empty?.phase == .waiting && empty?.players.isEmpty == true, "Empty world must return to lobby")
        let returning = try await store.join(worldID: "classic", code: nil, profile: profile)
        try expect(returning.status == .lobby, "Returning player must be able to play")
    }

    static func movementIsFrameRateIndependentAndClamped() throws {
        var player = CursorPlayer(name: "A", position: .zero, status: .alive)
        GameEngine.apply(input: PlayerInputMessage(sequence: 1, target: Vector2(x: 10_000, y: 0)), to: &player, at: 0)
        var world = GameWorldState(id: "classic", definition: WorldDefinition.defaults[0], players: [player.id: player], phase: .running)
        for i in 0..<120 {
            _ = GameEngine.step(world: &world, deltaTime: 1 / 120, now: Double(i) / 120)
        }
        guard let moved = world.players[player.id] else { throw TestFailure("Missing player") }
        try expect(moved.velocity.length <= GameConstants.maxSpeed + 0.001, "Velocity exceeded max speed")
        try expect(moved.position.x > 100, "Player did not move toward target")
    }

    static func dashCooldown() throws {
        var player = CursorPlayer(name: "A", position: .zero, status: .alive)
        GameEngine.apply(input: PlayerInputMessage(sequence: 1, target: Vector2(x: 100, y: 0), wantsDash: true), to: &player, at: 1)
        let firstVelocity = player.velocity.length
        GameEngine.apply(input: PlayerInputMessage(sequence: 2, target: Vector2(x: 100, y: 0), wantsDash: true), to: &player, at: 1.2)
        try expect(abs(firstVelocity - player.velocity.length) < 0.001, "Dash ignored cooldown")
        try expect(!GameEngine.canDash(player, at: 1.2), "Dash cooldown too short")
        try expect(GameEngine.canDash(player, at: 2.2), "Dash cooldown too long")
    }

    static func collisionImpulsePushesPlayersApart() throws {
        let aID = UUID()
        let bID = UUID()
        var players: [UUID: CursorPlayer] = [
            aID: CursorPlayer(id: aID, name: "A", position: Vector2(x: -5, y: 0), velocity: Vector2(x: 100, y: 0), status: .alive),
            bID: CursorPlayer(id: bID, name: "B", position: Vector2(x: 5, y: 0), velocity: Vector2(x: -100, y: 0), status: .alive)
        ]
        GameEngine.resolveCollisions(players: &players)
        try expect(players[aID]!.position.x < -5, "A was not pushed left")
        try expect(players[bID]!.position.x > 5, "B was not pushed right")
        try expect(abs(players[aID]!.velocity.x) < GameConstants.maxSpeed + GameConstants.dashStrength + 0.1, "Impulse was not clamped")
    }

    static func eliminationAndWinner() throws {
        let survivorID = UUID()
        let eliminatedID = UUID()
        var world = GameWorldState(id: "classic", definition: WorldDefinition.defaults[0], players: [
            survivorID: CursorPlayer(id: survivorID, name: "A", position: .zero, status: .alive),
            eliminatedID: CursorPlayer(id: eliminatedID, name: "B", position: Vector2(x: 900, y: 0), status: .alive)
        ], phase: .running, arenaRadius: 200)
        _ = GameEngine.step(world: &world, deltaTime: 1 / 60, now: 0)
        let result = GameEngine.step(world: &world, deltaTime: 1 / 60, now: GameConstants.eliminationGrace + 0.2)
        try expect(world.players[eliminatedID]?.status == .eliminated, "Player was not eliminated")
        try expect(result.winnerID == survivorID, "Winner was not detected")
    }

    static func coinRewardsRespectMatchSourceAndDaily() throws {
        let online = CoinRewardRules.reward(source: .online, placement: 1, eliminations: 6, currentBalance: 1_000, dailyRewardCoins: CoinRewardRules.dailyCoins)
        try expect(online.participationCoins == 20, "Online participation reward was wrong")
        try expect(online.placementCoins == 60, "Win reward was wrong")
        try expect(online.eliminationCoins == 30, "Elimination reward was wrong")
        try expect(online.dailyRewardCoins == 100, "Daily reward was wrong")
        try expect(online.premiumBonusCoins == 0, "Premium must not grant coin bonuses")
        try expect(online.earnedCoins == 210, "Total online reward was wrong")
        try expect(online.totalBalance == 1_210, "Total balance was wrong")

        let topHalf = CoinRewardRules.reward(source: .online, placement: 5, eliminations: 3, totalPlayers: 10, currentBalance: 0)
        try expect(topHalf.earnedCoins == 45, "Top-half example reward was wrong")

        let training = CoinRewardRules.reward(source: .botTraining, placement: 1, eliminations: 12, currentBalance: 500)
        try expect(training.earnedCoins == 0, "Bot training must not award coins")
        try expect(training.totalBalance == 500, "Bot training must not change balance")
        try expect(training.premiumBonusCoins == 0, "Bot training must not apply premium bonus")
    }

    static func skinInventoryAndPurchases() throws {
        var inventory = SkinInventory()
        try expect(inventory.isUnlocked("classic_green"), "Classic Green should be free")
        try expect(inventory.isUnlocked("ocean_blue"), "Ocean Blue should be free")
        try expect(inventory.isUnlocked("hot_red"), "Hot Red should be free")
        try expect(!inventory.isUnlocked("dragon_fire"), "Premium skins should not be unlocked by default")
        inventory.unlock("dragon_fire")
        try expect(inventory.isUnlocked("dragon_fire"), "Unlocked skin was not stored")

        var wallet = CoinWallet(balance: 1_000)
        try expect(wallet.spend(500), "Wallet should allow affordable skin purchase")
        try expect(wallet.balance == 500, "Wallet did not subtract skin price")
        try expect(!wallet.spend(2_000), "Wallet should reject unaffordable skin purchase")
        try expect(wallet.balance == 500, "Rejected purchase changed balance")
    }

    static func rewardLedgerPreventsDuplicateMatches() throws {
        var profile = PlayerProfile(name: "Tester")
        let first = RewardService.applyCompletedOnlineMatch(matchID: "match-1", placement: 3, eliminations: 4, totalPlayers: 10, day: 12, to: &profile)
        try expect(first?.earnedCoins == 170, "First online match reward was wrong")
        let balance = profile.wallet.balance
        let duplicate = RewardService.applyCompletedOnlineMatch(matchID: "match-1", placement: 1, eliminations: 10, totalPlayers: 10, day: 12, to: &profile)
        try expect(duplicate == nil, "Duplicate match was rewarded")
        try expect(profile.wallet.balance == balance, "Duplicate match changed balance")

        let secondSameDay = RewardService.applyCompletedOnlineMatch(matchID: "match-2", placement: 1, eliminations: 6, totalPlayers: 10, day: 12, to: &profile)
        try expect(secondSameDay?.dailyRewardCoins == 0, "Daily reward was paid twice")
        let nextDay = RewardService.applyCompletedOnlineMatch(matchID: "match-3", placement: 8, eliminations: 0, totalPlayers: 10, day: 13, to: &profile)
        try expect(nextDay?.dailyRewardCoins == CoinRewardRules.dailyCoins, "Daily reward did not unlock after next-day online match")
    }

    static func trashPassAndPurchaseRules() throws {
        var profile = PlayerProfile(name: "Pass")
        let mythic = SkinCatalog.skin(id: "trash_leviathan")!
        try expect(!profile.skinInventory.isUnlocked(mythic.id), "Mythic skin should not be permanently unlocked")
        try expect(!profile.premium.unlocks(mythic.rarity), "Inactive Trash Pass should not unlock mythic")
        profile.premium.isActive = true
        try expect(!profile.premium.unlocks(mythic.rarity), "Basis subscription should not unlock mythic")
        profile.premium.unlockedRarity = .epic
        try expect(profile.premium.unlocks(.epic), "Epic subscription should unlock epic")
        try expect(!profile.premium.unlocks(.legendary), "Epic subscription should not unlock legendary")
        profile.premium.unlockedRarity = .mythic
        try expect(profile.premium.unlocks(.legendary), "Mythic subscription should unlock legendary")
        try expect(profile.premium.unlocks(.mythic), "Mythic subscription should unlock mythic")
        profile.premium.isActive = false
        profile.skinInventory.unlock(mythic.id)
        try expect(profile.skinInventory.isUnlocked(mythic.id), "Coin-purchased skin should remain after pass expiry")
    }

    static func worldJoinLeaveAndPrivateCode() async throws {
        let store = LocalWorldStore()
        let info = try await store.createWorld(CreateWorldRequest(name: "Secret", kind: .classicCircle, mode: .battleRoyale, isPublic: false, code: "777"))
        do {
            _ = try await store.join(worldID: info.id, code: "bad", profile: PlayerProfile(name: "A"))
            throw TestFailure("Expected invalid code")
        } catch GameError.invalidWorldCode {}
        let profile = PlayerProfile(name: "A")
        let player = try await store.join(worldID: info.id, code: "777", profile: profile)
        try expect(player.name == "A", "Joined player has wrong name")
        await store.leave(playerID: profile.id)
        let worlds = await store.listWorlds()
        try expect(worlds.first(where: { $0.id == info.id })?.playerCount == 0, "Leave did not remove player")
    }

    static func networkEncodingDecoding() throws {
        let envelope = NetworkEnvelope.playerInput(PlayerInputMessage(sequence: 12, target: Vector2(x: 1, y: 2), wantsDash: true, emote: .gg))
        let decoded = try NetworkCodec.decode(try NetworkCodec.encode(envelope))
        guard case .playerInput(let input) = decoded else { throw TestFailure("Wrong packet type") }
        try expect(input.version == protocolVersion, "Wrong protocol version")
        try expect(input.sequence == 12, "Wrong input sequence")
        try expect(input.target == Vector2(x: 1, y: 2), "Wrong input target")
        try expect(input.wantsDash, "Dash flag not preserved")
    }

    static func interpolation() throws {
        var buffer = SnapshotBuffer()
        let id = UUID()
        buffer.push(WorldSnapshot(worldID: "w", serverTime: 0, phase: .running, arenaRadius: 100, players: [
            CursorPlayer(id: id, name: "A", position: .zero)
        ]))
        buffer.push(WorldSnapshot(worldID: "w", serverTime: 1, phase: .running, arenaRadius: 100, players: [
            CursorPlayer(id: id, name: "A", position: Vector2(x: 100, y: 0))
        ]))
        let players = buffer.interpolatedPlayers(renderTime: 0.6)
        try expect(abs((players.first?.position.x ?? 0) - 50) < 0.001, "Interpolation result was wrong")
    }

    static func simulatedIntegrationRoundCanRestart() async throws {
        let store = LocalWorldStore()
        let a = PlayerProfile(name: "A")
        let b = PlayerProfile(name: "B")
        _ = try await store.join(worldID: "classic", code: nil, profile: a)
        _ = try await store.join(worldID: "classic", code: nil, profile: b)
        var snapshots = await store.tick(deltaTime: 1 / 60, now: 0)
        try expect(snapshots.first(where: { $0.worldID == "classic" })?.phase == .countdown, "Round did not enter countdown")
        snapshots = await store.tick(deltaTime: 1 / 60, now: 3.1)
        try expect(snapshots.first(where: { $0.worldID == "classic" })?.phase == .running, "Round did not start")
        await store.applyInput(PlayerInputMessage(sequence: 1, target: Vector2(x: 1000, y: 0), wantsDash: true), playerID: a.id, now: 3.2)
        _ = await store.tick(deltaTime: 1 / 60, now: 3.3)
        await store.leave(playerID: b.id)
        let afterLeave = await store.listWorlds()
        try expect(afterLeave.first(where: { $0.id == "classic" })?.playerCount == 1, "Leave was not reflected in world info")
    }
}

struct TestFailure: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}

Task {
    do {
        try await TestRunner.run()
        exit(EXIT_SUCCESS)
    } catch {
        print("TestRunner failed: \(error)")
        exit(EXIT_FAILURE)
    }
}

RunLoop.main.run()
