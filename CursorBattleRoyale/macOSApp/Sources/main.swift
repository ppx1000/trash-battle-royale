#if canImport(AppKit) && canImport(SpriteKit) && os(macOS)
import AppKit
import SpriteKit
import SharedGameKit

private func randomPoint(in radius: Double) -> Vector2 {
    let angle = Double.random(in: 0...(Double.pi * 2))
    let distance = sqrt(Double.random(in: 0...1)) * radius
    return Vector2(x: cos(angle) * distance, y: sin(angle) * distance)
}

private func randomPoint(width: Double, height: Double, padding: Double = 80) -> Vector2 {
    Vector2(
        x: Double.random(in: (-width / 2 + padding)...(width / 2 - padding)),
        y: Double.random(in: (-height / 2 + padding)...(height / 2 - padding))
    )
}

private func initialBotSize(index: Int) -> Double {
    10
}

private func preplayedBotSize(index: Int) -> Double {
    let tiers: [ClosedRange<Double>] = [
        8...18,
        19...45,
        46...95,
        96...180,
        181...420,
        421...900
    ]
    let tier = tiers[index % tiers.count]
    return Double.random(in: tier)
}

private struct GrowthPellet {
    var id: UUID
    var position: Vector2
    var velocity: Vector2
    var color: NSColor
}

private struct BotProfile {
    let name: String
    let colorHex: String
}

private struct TrashSkin {
    let id: String
    let name: String
    let rarity: SkinRarity
    let coinPrice: Int
    let requiresPremium: Bool
    let description: String
    let bodyColor: NSColor
    let lidColor: NSColor
    let handleColor: NSColor
    let stripeColor: NSColor
    let face: String
    let accent: NSColor
}

private let trashSkins: [TrashSkin] = SkinCatalog.all.map { skin in
    TrashSkin(
        id: skin.id,
        name: skin.name,
        rarity: skin.rarity,
        coinPrice: skin.coinPrice,
        requiresPremium: skin.requiresPremium,
        description: skin.description,
        bodyColor: NSColor(hex: skin.bodyHex),
        lidColor: NSColor(hex: skin.lidHex),
        handleColor: NSColor(hex: skin.handleHex),
        stripeColor: NSColor(hex: skin.stripeHex).withAlphaComponent(0.64),
        face: skin.face,
        accent: NSColor(hex: skin.accentHex)
    )
}

private let botProfiles: [BotProfile] = [
    BotProfile(name: "Mülli 😎", colorHex: "#F72585"),
    BotProfile(name: "Tonne Toni 🗑️", colorHex: "#FFD166"),
    BotProfile(name: "Stinki 🤢", colorHex: "#8AC926"),
    BotProfile(name: "Deckel Dirk 🧢", colorHex: "#B5179E"),
    BotProfile(name: "Trash Queen 👑", colorHex: "#06D6A0"),
    BotProfile(name: "Bio Ben ♻️", colorHex: "#FF7B00"),
    BotProfile(name: "Rest Rudi", colorHex: "#4CC9F0"),
    BotProfile(name: "Eimer Emma", colorHex: "#FB5607"),
    BotProfile(name: "Müll Max", colorHex: "#8338EC"),
    BotProfile(name: "Deckel Dana", colorHex: "#3A86FF"),
    BotProfile(name: "Tüten Tim", colorHex: "#FF006E"),
    BotProfile(name: "Schrott Sam", colorHex: "#06D6A0"),
    BotProfile(name: "Dosen Didi", colorHex: "#F77F00"),
    BotProfile(name: "Karton Kira", colorHex: "#A7C957"),
    BotProfile(name: "Asche Ali", colorHex: "#7209B7"),
    BotProfile(name: "Plastik Pia", colorHex: "#00BBF9"),
    BotProfile(name: "Matsch Mia", colorHex: "#F15BB5"),
    BotProfile(name: "Blech Bob", colorHex: "#FEE440"),
    BotProfile(name: "Rost Ralf", colorHex: "#9B5DE5"),
    BotProfile(name: "Kippe Kai", colorHex: "#00F5D4"),
    BotProfile(name: "Krümel Kim", colorHex: "#EF476F"),
    BotProfile(name: "Papier Paul", colorHex: "#118AB2"),
    BotProfile(name: "Glas Gabi", colorHex: "#73D2DE"),
    BotProfile(name: "Kompost Kurt", colorHex: "#70E000"),
    BotProfile(name: "Lappen Leo", colorHex: "#FFBE0B"),
    BotProfile(name: "Fetzen Flo", colorHex: "#FF5D8F"),
    BotProfile(name: "Dreck Dan", colorHex: "#80ED99"),
    BotProfile(name: "Schmutz Susi", colorHex: "#C77DFF"),
    BotProfile(name: "Beutel Basti", colorHex: "#48CAE4"),
    BotProfile(name: "Kübel Klaus", colorHex: "#FF9E00"),
    BotProfile(name: "Reste Ria", colorHex: "#B8F2E6"),
    BotProfile(name: "Fass Fred", colorHex: "#E76F51"),
    BotProfile(name: "Sack Sven", colorHex: "#2A9D8F"),
    BotProfile(name: "Staub Stella", colorHex: "#E9C46A"),
    BotProfile(name: "Schale Shah", colorHex: "#264653"),
    BotProfile(name: "Müllbert", colorHex: "#D00000"),
    BotProfile(name: "Tonnella", colorHex: "#9D4EDD"),
    BotProfile(name: "Wegwerf Willi", colorHex: "#00A6FB"),
    BotProfile(name: "Rumpel Rita", colorHex: "#F9844A"),
    BotProfile(name: "Flaschen Finn", colorHex: "#43AA8B"),
    BotProfile(name: "Kork Kalle", colorHex: "#90BE6D"),
    BotProfile(name: "Folie Fabi", colorHex: "#577590"),
    BotProfile(name: "Sperrmüll Sid", colorHex: "#F94144"),
    BotProfile(name: "Brösel Britta", colorHex: "#277DA1"),
    BotProfile(name: "Tonne Tom", colorHex: "#F3722C"),
    BotProfile(name: "Ekel Erik", colorHex: "#C9184A"),
    BotProfile(name: "Schrott Leni", colorHex: "#5A189A"),
    BotProfile(name: "Müllmeister", colorHex: "#00B4D8"),
    BotProfile(name: "Deckelboss", colorHex: "#95D5B2"),
    BotProfile(name: "Abfall Ada", colorHex: "#FFAFCC")
]

private func botDisplayName(index: Int) -> String {
    let prefixes = [
        "Fetzen", "Kübel", "Deckel", "Dosen", "Müll", "Schrott", "Bio", "Rest", "Karton", "Glas",
        "Plastik", "Asche", "Staub", "Rost", "Sperrmüll"
    ]
    let names = [
        "Flo", "Toni", "Mia", "Ben", "Rudi", "Susi", "Klaus", "Pia", "Sam", "Emma",
        "Dirk", "Kira", "Max", "Leni", "Ada", "Basti", "Ria", "Fred", "Sven", "Stella"
    ]
    let emojis = ["", " 🗑️", " ♻️", " 🧢", " 👑", " 🤢", " 😎", " 🛢️"]
    let prefix = prefixes[index % prefixes.count]
    let name = names[(index / prefixes.count) % names.count]
    let emoji = emojis[(index / (prefixes.count * names.count)) % emojis.count]
    return "\(prefix) \(name)\(emoji)"
}

private struct BattleMap {
    let id: String
    let name: String
    let difficulty: String
    let description: String
    let rooms: [CGRect]
    let corridors: [CGRect]

    var areas: [CGRect] {
        rooms + corridors
    }
}

private struct ArenaEdgeSegment {
    let start: Vector2
    let end: Vector2
    let node: SKShapeNode
    let glowNode: SKShapeNode
}

private let battleMaps: [BattleMap] = [
    BattleMap(
        id: "yard",
        name: "Block-Labyrinth",
        difficulty: "Einfach",
        description: "Nach deiner Skizze gebaut",
        rooms: [
            CGRect(x: -720, y: 520, width: 1800, height: 680),
            CGRect(x: -720, y: 80, width: 540, height: 480),
            CGRect(x: 520, y: 80, width: 560, height: 480),
            CGRect(x: 900, y: 80, width: 440, height: 480),
            CGRect(x: -1760, y: -300, width: 3320, height: 460),
            CGRect(x: -1760, y: -660, width: 500, height: 400),
            CGRect(x: -800, y: -660, width: 1880, height: 400),
            CGRect(x: 1540, y: -660, width: 260, height: 400),
            CGRect(x: -1760, y: -1000, width: 500, height: 380),
            CGRect(x: -320, y: -1000, width: 520, height: 380),
            CGRect(x: 780, y: -1040, width: 980, height: 420),
            CGRect(x: -1760, y: -1200, width: 2660, height: 280),
            CGRect(x: 660, y: -1200, width: 780, height: 280)
        ],
        corridors: [
        ]
    ),
    BattleMap(
        id: "twin_halls",
        name: "Doppel-Hallen",
        difficulty: "Mittel",
        description: "Zwei Inseln, breite Wege",
        rooms: [
            CGRect(x: -1460, y: 720, width: 2920, height: 420),
            CGRect(x: -1700, y: 500, width: 3400, height: 300),
            CGRect(x: -1850, y: 340, width: 360, height: 160),
            CGRect(x: -1760, y: -360, width: 530, height: 700),
            CGRect(x: -1230, y: -360, width: 850, height: 360),
            CGRect(x: 40, y: -360, width: 1660, height: 360),
            CGRect(x: 1460, y: 340, width: 300, height: 160),
            CGRect(x: 1320, y: -360, width: 470, height: 700),
            CGRect(x: -1760, y: -780, width: 2380, height: 420),
            CGRect(x: -1460, y: -1100, width: 2060, height: 320),
            CGRect(x: 260, y: -820, width: 1210, height: 460),
            CGRect(x: 260, y: -1080, width: 860, height: 260),
            CGRect(x: -1460, y: -1380, width: 900, height: 300),
            CGRect(x: -1460, y: -1660, width: 360, height: 580),
            CGRect(x: -1100, y: -1660, width: 780, height: 240),
            CGRect(x: 500, y: -1660, width: 970, height: 240),
            CGRect(x: 1120, y: -1660, width: 350, height: 840),
            CGRect(x: -320, y: -1900, width: 1790, height: 260)
        ],
        corridors: [
            CGRect(x: -420, y: -820, width: 900, height: 520),
            CGRect(x: 40, y: -520, width: 480, height: 1320),
            CGRect(x: -160, y: -520, width: 720, height: 360),
            CGRect(x: -560, y: -1420, width: 520, height: 340),
            CGRect(x: 1120, y: -1080, width: 350, height: 500)
        ]
    ),
    BattleMap(
        id: "cross",
        name: "Container-Ring",
        difficulty: "Mittel",
        description: "Großer Loop ohne Sackgassen",
        rooms: [
            CGRect(x: -1660, y: 360, width: 3320, height: 680),
            CGRect(x: -1660, y: -1040, width: 3320, height: 680),
            CGRect(x: -1660, y: -1040, width: 760, height: 2080),
            CGRect(x: 900, y: -1040, width: 760, height: 2080)
        ],
        corridors: [
            CGRect(x: -560, y: -320, width: 1120, height: 640)
        ]
    ),
    BattleMap(
        id: "spiral",
        name: "Presswerk",
        difficulty: "Schwer",
        description: "Drei breite Kampfbahnen",
        rooms: [
            CGRect(x: -1620, y: 460, width: 3240, height: 580),
            CGRect(x: -1620, y: -300, width: 3240, height: 600),
            CGRect(x: -1620, y: -1040, width: 3240, height: 580)
        ],
        corridors: [
            CGRect(x: -1320, y: -1040, width: 620, height: 2080),
            CGRect(x: -310, y: -1040, width: 620, height: 2080),
            CGRect(x: 700, y: -1040, width: 620, height: 2080)
        ]
    ),
    BattleMap(
        id: "grid",
        name: "Sortieranlage",
        difficulty: "Sehr schwer",
        description: "Große Felder mit breiten Toren",
        rooms: [
            CGRect(x: -1660, y: 260, width: 1120, height: 780),
            CGRect(x: -560, y: 260, width: 1120, height: 780),
            CGRect(x: 540, y: 260, width: 1120, height: 780),
            CGRect(x: -1660, y: -1040, width: 1120, height: 780),
            CGRect(x: -560, y: -1040, width: 1120, height: 780),
            CGRect(x: 540, y: -1040, width: 1120, height: 780)
        ],
        corridors: [
            CGRect(x: -1660, y: -260, width: 3320, height: 520),
            CGRect(x: -1260, y: -1040, width: 560, height: 2080),
            CGRect(x: -280, y: -1040, width: 560, height: 2080),
            CGRect(x: 700, y: -1040, width: 560, height: 2080)
        ]
    )
]

@MainActor
final class GameClientModel {
    private enum ProfileStore {
        static let key = "trash-battle-royale.local-profile.v2"

        static func load(defaultName: String) -> PlayerProfile {
            guard
                let data = UserDefaults.standard.data(forKey: key),
                var profile = try? JSONDecoder().decode(PlayerProfile.self, from: data)
            else {
                return PlayerProfile(name: defaultName)
            }
            profile.skinInventory = SkinInventory(unlockedSkinIDs: profile.skinInventory.unlockedSkinIDs)
            if SkinCatalog.skin(id: profile.selectedCosmeticSkinID) == nil {
                profile.selectedCosmeticSkinID = SkinCatalog.defaultSkinID
            }
            if !profile.skinInventory.isUnlocked(profile.selectedCosmeticSkinID), !profile.premium.unlocks(SkinCatalog.skin(id: profile.selectedCosmeticSkinID)?.rarity ?? .free) {
                profile.selectedCosmeticSkinID = SkinCatalog.defaultSkinID
            }
            return profile
        }

        static func save(_ profile: PlayerProfile) {
            guard let data = try? JSONEncoder().encode(profile) else { return }
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    var serverURLString = OnlineServerConfiguration.configuredServerURLString
    var profile: PlayerProfile {
        didSet {
            ProfileStore.save(profile)
        }
    }
    var worlds: [WorldInfo] = WorldDefinition.defaults.map {
        WorldInfo(id: $0.id, name: $0.name, mode: $0.mode, kind: $0.kind, playerCount: 0, maxPlayers: $0.maxPlayers, isPublic: $0.isPublic, code: nil, region: $0.region, phase: .waiting)
    }
    var snapshot: WorldSnapshot? { didSet { onSnapshot?(snapshot) } }
    var status = "Nicht verbunden" { didSet { onStatus?(statusText) } }
    var pingMS: Int? { didSet { onStatus?(statusText) } }
    var errorMessage: String?
    var activeWorldID: String?
    var onSnapshot: ((WorldSnapshot?) -> Void)?
    var onStatus: ((String) -> Void)?

    private var task: URLSessionWebSocketTask?
    private var pendingJoinWorldID: String?
    private var inputSequence = 0
    #if canImport(StoreKit)
    private let storeService = StoreKitPurchaseService()
    #endif
    private var pingTimer: Timer?

    init() {
        profile = ProfileStore.load(defaultName: Host.current().localizedName ?? "Mac Cursor")
        #if canImport(StoreKit)
        Task { await storeService.loadProducts() }
        #endif
    }

    var statusText: String {
        if let pingMS { return "\(status) · \(pingMS) ms" }
        return status
    }

    func connect() {
        guard let url = URL(string: serverURLString) else {
            status = "Ungültige Serveradresse"
            return
        }
        status = "Verbinden..."
        task = URLSession.shared.webSocketTask(with: url)
        task?.resume()
        send(.connectRequest(ConnectRequest(profile: profile)))
        receiveLoop()
        startPing()
    }

    func joinClassicOffline() {
        joinClassicOnline()
    }

    func joinClassicOnline() {
        guard let world = worlds.first(where: { $0.id == "classic" }) ?? worlds.first else { return }
        activeWorldID = world.id
        send(.joinWorldRequest(JoinWorldRequest(worldID: world.id, code: world.code)))
    }

    func join(_ world: WorldInfo) {
        activeWorldID = world.id
        if task == nil {
            pendingJoinWorldID = world.id
            connect()
        } else {
            send(.joinWorldRequest(JoinWorldRequest(worldID: world.id, code: world.code)))
        }
    }

    func leaveWorld() {
        activeWorldID = nil
        snapshot = nil
        send(.leaveWorldRequest(LeaveWorldRequest()))
        status = task == nil ? "Nicht verbunden" : "Verbunden"
    }

    func unlockSkin(_ skinID: String) -> Bool {
        guard let skin = SkinCatalog.skin(id: skinID) else { return false }
        guard !profile.skinInventory.isUnlocked(skinID) else { return true }
        guard profile.wallet.spend(skin.coinPrice) else { return false }
        profile.skinInventory.unlock(skinID)
        return true
    }

    func equipSkin(_ skinID: String) -> Bool {
        guard isSkinAvailable(skinID), SkinCatalog.skin(id: skinID) != nil else { return false }
        profile.selectedCosmeticSkinID = skinID
        return true
    }

    func isSkinAvailable(_ skinID: String) -> Bool {
        guard let skin = SkinCatalog.skin(id: skinID) else { return false }
        return profile.skinInventory.isUnlocked(skinID) || profile.premium.unlocks(skin.rarity)
    }

    func activatePremiumPlaceholder() {
        profile.premium.isActive = true
    }

    func activatePremiumTier(_ rarity: SkinRarity) {
        profile.premium.isActive = true
        if (profile.premium.unlockedRarity?.unlockRank ?? 1) < rarity.unlockRank {
            profile.premium.unlockedRarity = rarity
        }
    }

    @discardableResult
    func grantVerifiedCoinPurchase(productID: String, transactionID: String) -> Bool {
        guard !profile.processedStoreTransactionIDs.contains(transactionID),
              let package = StoreProductIDs.coinPackages.first(where: { $0.id == productID })
        else { return false }
        profile.processedStoreTransactionIDs.insert(transactionID)
        profile.wallet.add(package.coins)
        profile.stats.coinsCollected += package.coins
        return true
    }

    func purchaseCoinPackage(at index: Int) {
        let packages = StoreProductIDs.coinPackages
        guard packages.indices.contains(index) else { return }
        #if canImport(StoreKit)
        let productID = packages[index].id
        Task { [weak self] in
            guard let self else { return }
            let outcome = await self.storeService.purchase(productID: productID)
            switch outcome {
            case .success(let productID, let transactionID):
                _ = self.grantVerifiedCoinPurchase(productID: productID, transactionID: transactionID)
                self.status = "Kauf abgeschlossen"
            case .cancelled:
                self.status = "Kauf abgebrochen"
            case .pending:
                self.status = "Kauf wartet auf Bestätigung"
            case .failed(let message):
                self.status = message
            }
        }
        #else
        status = "StoreKit ist auf dieser Plattform nicht verfügbar"
        #endif
    }

    func purchaseTrashPass() {
        #if canImport(StoreKit)
        Task { [weak self] in
            guard let self else { return }
            let outcome = await self.storeService.purchase(productID: StoreProductIDs.trashPassMonthly)
            switch outcome {
            case .success:
                self.profile.premium.isActive = true
                self.status = "Trash Pass aktiv"
            case .cancelled:
                self.status = "Abo-Kauf abgebrochen"
            case .pending:
                self.status = "Abo wartet auf Bestätigung"
            case .failed(let message):
                self.status = message
            }
        }
        #else
        status = "StoreKit ist auf dieser Plattform nicht verfügbar"
        #endif
    }

    func openSubscriptionManagement() {
        guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else {
            status = "Abo-Verwaltung nicht verfügbar"
            return
        }
        NSWorkspace.shared.open(url)
        status = "Abo-Verwaltung geöffnet"
    }

    func restorePurchases() {
        #if canImport(StoreKit)
        Task { [weak self] in
            guard let self else { return }
            let outcomes = await self.storeService.restorePurchases()
            var restoredAny = false
            for outcome in outcomes {
                if case .success(let productID, let transactionID) = outcome {
                    if productID == StoreProductIDs.trashPassMonthly {
                        self.profile.premium.isActive = true
                        restoredAny = true
                    } else if self.grantVerifiedCoinPurchase(productID: productID, transactionID: transactionID) {
                        restoredAny = true
                    }
                }
            }
            self.status = restoredAny ? "Käufe wiederhergestellt" : "Keine Käufe gefunden"
        }
        #else
        status = "StoreKit ist auf dieser Plattform nicht verfügbar"
        #endif
    }

    @discardableResult
    func claimDailyReward(now: Date = Date()) -> Bool {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0
        return profile.rewardLedger.lastDailyRewardDay == day
    }

    func applyCompletedOnlineMatch(matchID: String, placement: Int, eliminations: Int, totalPlayers: Int, survivalTime: TimeInterval) -> MatchRewardSummary? {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return RewardService.applyCompletedOnlineMatch(
            matchID: matchID,
            placement: placement,
            eliminations: eliminations,
            totalPlayers: totalPlayers,
            survivalTime: survivalTime,
            day: day,
            to: &profile
        )
    }

    func sendInput(target: Vector2?, dash: Bool = false, emote: Emote? = nil) {
        inputSequence += 1
        let input = PlayerInputMessage(sequence: inputSequence, target: target, wantsDash: dash, emote: emote)
        if task == nil {
            status = "Nur online: Server verbinden"
        } else {
            send(.playerInput(input))
        }
    }

    private func send(_ envelope: NetworkEnvelope) {
        guard let text = try? NetworkCodec.encode(envelope) else { return }
        task?.send(.string(text)) { [weak self] error in
            if let error {
                Task { @MainActor in
                    self?.errorMessage = error.localizedDescription
                    self?.status = "Verbindung wird wiederhergestellt"
                }
            }
        }
    }

    private func receiveLoop() {
        task?.receive { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success(.string(let text)):
                    self.handle(text)
                    self.receiveLoop()
                case .success:
                    self.receiveLoop()
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                    self.status = "Getrennt"
                    self.task = nil
                }
            }
        }
    }

    private func handle(_ text: String) {
        guard let envelope = try? NetworkCodec.decode(text) else { return }
        switch envelope {
        case .connectResponse(let response):
            worlds = response.worlds
            status = "Verbunden"
            if let pendingJoinWorldID {
                self.pendingJoinWorldID = nil
                let world = worlds.first(where: { $0.id == pendingJoinWorldID }) ?? worlds.first
                if let world {
                    activeWorldID = world.id
                    send(.joinWorldRequest(JoinWorldRequest(worldID: world.id, code: world.code)))
                }
            }
        case .worldSnapshot(let snapshot):
            self.snapshot = snapshot
        case .pong(let pong):
            pingMS = Int((Date().timeIntervalSince1970 - pong.sentAt) * 1000)
        case .error(let error):
            errorMessage = error.message
            status = "Fehler"
        default:
            break
        }
    }

    private func startPing() {
        pingTimer?.invalidate()
        pingTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.task != nil else { return }
                self.send(.ping(PingMessage(sentAt: Date().timeIntervalSince1970)))
            }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = GameClientModel()
    private var window: NSWindow!
    private var scene: CursorBattleScene!
    private var eventMonitor: Any?
    private var menuBackButton: NSButton?
    private var menuBackButtonTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let initialFrame = Self.startupWindowFrame()
        let content = NSView(frame: NSRect(origin: .zero, size: initialFrame.size))
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(calibratedRed: 0.06, green: 0.07, blue: 0.08, alpha: 1).cgColor

        let skView = SKView()
        skView.translatesAutoresizingMaskIntoConstraints = false
        skView.ignoresSiblingOrder = true
        skView.wantsLayer = true
        skView.layer?.backgroundColor = NSColor.black.cgColor
        skView.preferredFramesPerSecond = 60
        scene = CursorBattleScene(model: model)
        scene.onAliasChanged = { [weak self] alias in
            self?.model.profile.name = alias
        }
        scene.onStartOffline = { [weak self] in
            self?.model.joinClassicOffline()
        }
        scene.onConnectServer = { [weak self] in
            self?.model.connect()
        }
        scene.onJoinOnline = { [weak self] in
            self?.model.joinClassicOnline()
        }
        scene.onLeaveWorld = { [weak self] in
            self?.model.leaveWorld()
        }
        skView.presentScene(scene)

        content.addSubview(skView)

        NSLayoutConstraint.activate([
            skView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            skView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            skView.topAnchor.constraint(equalTo: content.topAnchor),
            skView.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])

        installMenuBackButton(in: content)

        model.onStatus = { [weak self] text in self?.scene.statusText = text }
        model.onSnapshot = { [weak self] snapshot in self?.scene.latestSnapshot = snapshot }

        window = NSWindow(contentRect: initialFrame, styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "Trash Battle Royale"
        window.collectionBehavior = [.fullScreenPrimary]
        window.backgroundColor = .black
        window.isOpaque = true
        window.contentView = content
        window.acceptsMouseMovedEvents = true
        window.minSize = NSSize(width: 860, height: 620)
        window.setFrame(initialFrame, display: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(skView)
        NSApp.activate(ignoringOtherApps: true)
        installEventMonitor()

        scene.showIntroScreen()
    }

    private static func startupWindowFrame() -> NSRect {
        let visibleFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 80, y: 80, width: 1280, height: 800)
        let width = min(max(1040, visibleFrame.width * 0.92), visibleFrame.width)
        let height = min(max(740, visibleFrame.height * 0.90), visibleFrame.height)
        return NSRect(
            x: visibleFrame.midX - width / 2,
            y: visibleFrame.midY - height / 2,
            width: width,
            height: height
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        menuBackButtonTimer?.invalidate()
        NSCursor.unhide()
    }

    @objc private func startOffline() {
        NSCursor.unhide()
        scene.applyCurrentAlias()
        scene.startSelectedMap()
        model.joinClassicOffline()
    }

    @objc private func connectServer() {
        model.connect()
    }

    @objc private func joinOnline() {
        NSCursor.unhide()
        scene.applyCurrentAlias()
        model.joinClassicOnline()
    }

    @objc private func leaveWorld() {
        NSCursor.unhide()
        model.leaveWorld()
    }

    private func installMenuBackButton(in content: NSView) {
        let button = NSButton(title: "ZURÜCK", target: self, action: #selector(menuBackButtonClicked))
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isBordered = false
        button.bezelStyle = .regularSquare
        button.font = NSFont(name: "AvenirNext-Heavy", size: 16) ?? NSFont.boldSystemFont(ofSize: 16)
        button.contentTintColor = .white
        button.wantsLayer = true
        button.layer?.backgroundColor = NSColor(calibratedWhite: 0.14, alpha: 1).cgColor
        button.layer?.borderColor = NSColor.white.withAlphaComponent(0.75).cgColor
        button.layer?.borderWidth = 1.5
        button.layer?.cornerRadius = 8
        button.layer?.zPosition = 100
        button.isHidden = true

        content.addSubview(button, positioned: .above, relativeTo: nil)
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28),
            button.topAnchor.constraint(equalTo: content.topAnchor, constant: 36),
            button.widthAnchor.constraint(equalToConstant: 126),
            button.heightAnchor.constraint(equalToConstant: 42)
        ])

        menuBackButton = button
        menuBackButtonTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.syncMenuBackButton()
            }
        }
    }

    private func syncMenuBackButton() {
        menuBackButton?.isHidden = !scene.shouldShowMenuBackButton
    }

    @objc private func menuBackButtonClicked() {
        scene.returnFromMenuToMainMenu()
        syncMenuBackButton()
    }

    private func installEventMonitor() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .leftMouseDown]) { [weak self] event in
            guard let self, event.window === self.window else { return event }
            if event.type != .leftMouseDown, self.window.firstResponder is NSTextView {
                return event
            }
            switch event.type {
            case .keyDown:
                self.scene.handleKeyDown(event)
            case .keyUp:
                self.scene.setKey(event.keyCode, pressed: false)
            case .leftMouseDown:
                if self.scene.handleClick(windowPoint: event.locationInWindow) {
                    return nil
                }
            default:
                break
            }
            return event
        }
    }
}

final class CursorBattleScene: SKScene {
    private enum StartPhase {
        case intro
        case alias
        case mainMenu
        case skinMenu
        case skinEditor
        case coinShop
        case premium
        case settings
        case game
    }

    enum LocalMatchType {
        case botTraining
        case online
    }

    private enum MainMenuItem: String, CaseIterable {
        case play = "Spielen"
        case botGame = "Bot-Spiel"
        case skins = "Skins"
        case skinEditor = "Workshop"
        case coinShop = "Shop"
        case premium = "Trash Pass"
        case settings = "Einstellungen"
    }

    private enum EditorPart: String, CaseIterable {
        case lid = "Deckel"
        case body = "Körper"
        case wheels = "Räder"
        case sticker = "Sticker"
        case glowEffect = "Leuchteffekte"
        case particleEffect = "Partikeleffekte"
    }

    weak var model: GameClientModel?
    var onAliasChanged: ((String) -> Void)?
    var onStartOffline: (() -> Void)?
    var onConnectServer: (() -> Void)?
    var onJoinOnline: (() -> Void)?
    var onLeaveWorld: (() -> Void)?
    var statusText = "Nicht verbunden"
    var shouldShowMenuBackButton: Bool {
        startPhase == .skinMenu || startPhase == .skinEditor || startPhase == .coinShop || startPhase == .premium || startPhase == .settings
    }
    var latestSnapshot: WorldSnapshot? {
        didSet {
            if latestSnapshot != nil {
                childNode(withName: "placeholder")?.removeFromParent()
            }
        }
    }
    private var playerNodes: [UUID: SKNode] = [:]
    private var pelletNodes: [UUID: SKNode] = [:]
    private var pelletTextureCache: [String: SKTexture] = [:]
    private var arenaAreaNodes: [(rect: CGRect, node: SKShapeNode)] = []
    private var arenaEdgeNodes: [ArenaEdgeSegment] = []
    private var dottedBackgroundNodes: [(point: Vector2, node: SKShapeNode)] = []
    private var cachedWalkableAreas: [CGRect] = []
    private var cachedWalkableMapIndex: Int?
    private var dottedGridBounds: CGRect?
    private var hudLabel: SKLabelNode?
    private var hudStateLabel: SKLabelNode?
    private var pellets: [GrowthPellet] = []
    private var botTargets: [UUID: Vector2] = [:]
    private var nextBotTargetUpdate: [UUID: TimeInterval] = [:]
    private var botDecisionCache: [UUID: (validUntil: TimeInterval, direction: Vector2)] = [:]
    private var spawnProtectionUntil: [UUID: TimeInterval] = [:]
    private var botEatCount = 0
    private var localWorld: GameWorldState
    private let localPlayerID = UUID()
    private var pressedKeys: Set<UInt16> = []
    private var lastUpdateTime: TimeInterval?
    private var smoothedCamera = Vector2.zero
    private var nextBoostAt: TimeInterval?
    private var boostUntil: TimeInterval = 0
    private var startPhase: StartPhase = .intro
    private var introStartTime: TimeInterval?
    private var startPageRevealStart: TimeInterval?
    private var aliasText = ""
    private var aliasContinueFrame = CGRect.zero
    private var selectedMapIndex = 0
    private var selectedSkinIndex = 0
    private var selectedSkinCategory: SkinRarity = .free
    private var skinCategoryFrames: [SkinRarity: CGRect] = [:]
    private var selectedMenuItem: MainMenuItem = .play
    private var menuItemFrames: [MainMenuItem: CGRect] = [:]
    private var skinMenuOpen = false
    private var accountCoinsFrame = CGRect.zero
    private var skinButtonFrame = CGRect.zero
    private var skinPageButtonFrame = CGRect.zero
    private var skinOptionFrames: [Int: CGRect] = [:]
    private var coinPackageFrames: [Int: CGRect] = [:]
    private var dailyRewardFrame = CGRect.zero
    private var unlockSkinFrame = CGRect.zero
    private var equipSkinFrame = CGRect.zero
    private var openEditorFrame = CGRect.zero
    private var editorOptionFrames: [String: CGRect] = [:]
    private var premiumActionFrame = CGRect.zero
    private var premiumManageFrame = CGRect.zero
    private var premiumRestoreFrame = CGRect.zero
    private var premiumTierFrames: [SkinRarity: CGRect] = [:]
    private var mapButtonFrames: [Int: CGRect] = [:]
    private var offlineStartFrame = CGRect.zero
    private var connectServerFrame = CGRect.zero
    private var onlineStartFrame = CGRect.zero
    private var leaveWorldFrame = CGRect.zero
    private var isGameOver = false
    private var deathMessage: String?
    private var matchStartedAt: TimeInterval?
    private var localMatchID = UUID().uuidString
    private var localMatchType: LocalMatchType = .botTraining
    private var localMatchEliminations = 0
    private var latestMatchReward: MatchRewardSummary?
    private var latestLevelRewards: [LevelUpReward] = []
    private var startButtonFrame = CGRect.zero
    private let arenaRadius = 1850.0
    private let arenaHalfWidth = 1850.0
    private let arenaHalfHeight = 2000.0
    private let cameraZoom = 0.888
    private let boostInterval: TimeInterval = 60
    private let boostDuration: TimeInterval = 5
    private let boostMultiplier = 1.85
    private let minimumPellets = 375
    private let targetPellets = 688
    private let pathExpansion = 0.0
    private let arenaEdgeHazardPadding = 9.0
    private let totalBotPoolCount = 150
    private let activeBotCount = 49
    private let baseMoveSpeed = 360.0
    private let spawnProtectionDuration: TimeInterval = 3

    init(model: GameClientModel) {
        self.model = model
        var definition = WorldDefinition.defaults[0]
        definition.arenaRadius = arenaRadius
        definition.minArenaRadius = arenaRadius
        var players: [UUID: CursorPlayer] = [:]
        let local = CursorPlayer(id: localPlayerID, name: model.profile.name, position: .zero, velocity: .zero, radius: 10, maxSpeed: 330, status: .alive, colorHex: "#4CC9F0", skin: .classicArrow)
        players[local.id] = local
        for index in 0..<totalBotPoolCount {
            let botID = UUID()
            let baseProfile = botProfiles[index % botProfiles.count]
            players[botID] = CursorPlayer(
                id: botID,
                name: botDisplayName(index: index),
                position: randomPoint(width: arenaHalfWidth * 2, height: arenaHalfHeight * 2, padding: 120),
                velocity: .zero,
                radius: initialBotSize(index: index),
                maxSpeed: baseMoveSpeed,
                status: index < activeBotCount ? .alive : .eliminated,
                colorHex: baseProfile.colorHex,
                skin: CursorSkin.allCases[index % CursorSkin.allCases.count],
                isBot: true
            )
        }
        localWorld = GameWorldState(id: "local-classic", definition: definition, players: players, phase: .running, arenaRadius: definition.arenaRadius)
        if let equippedIndex = trashSkins.firstIndex(where: { $0.id == model.profile.selectedCosmeticSkinID }) {
            selectedSkinIndex = equippedIndex
            selectedSkinCategory = trashSkins[equippedIndex].rarity
        }
        super.init(size: CGSize(width: 1000, height: 700))
        scaleMode = .resizeFill
        backgroundColor = .black
        ensurePelletCount(targetPellets)
        latestSnapshot = makeLocalSnapshot(now: 0)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        setKey(event.keyCode, pressed: true)
    }

    override func keyUp(with event: NSEvent) {
        setKey(event.keyCode, pressed: false)
    }

    override func mouseDown(with event: NSEvent) {
        handleMouseDown(event)
    }

    override func update(_ currentTime: TimeInterval) {
        if startPhase == .intro {
            drawIntroScreen(now: currentTime)
            return
        }

        if startPhase == .alias {
            drawAliasScreen(now: currentTime)
            return
        }

        if startPhase == .mainMenu {
            drawStartScreen(now: currentTime)
            return
        }

        if startPhase == .skinMenu {
            drawSkinSelectionScreen(now: currentTime)
            return
        }

        if startPhase == .skinEditor {
            drawSkinEditorScreen(now: currentTime)
            return
        }

        if startPhase == .coinShop {
            drawCoinShopScreen(now: currentTime)
            return
        }

        if startPhase == .premium {
            drawPremiumScreen(now: currentTime)
            return
        }

        if startPhase == .settings {
            drawSettingsScreen(now: currentTime)
            return
        }

        updateLocalWorld(currentTime: currentTime)
        let snapshot = latestSnapshot ?? makeLocalSnapshot(now: currentTime)
        childNode(withName: "demo")?.removeFromParent()
        childNode(withName: "placeholder")?.removeFromParent()
        let camera = cameraPosition()
        drawDottedBackground(camera: camera)
        drawArena(snapshot, camera: camera)
        drawPellets(camera: camera)
        drawHud(snapshot)
        for player in snapshot.players {
            if player.status == .eliminated {
                if let node = playerNodes[player.id] {
                    node.removeFromParent()
                    playerNodes[player.id] = nil
                }
                continue
            }
            let node = playerNodes[player.id] ?? makeCursorNode(player)
            node.position = screenPoint(for: player.position, camera: camera)
            let scale = playerScale(for: player.radius)
            node.setScale(scale)
            updateLabels(on: node, player: player, scale: scale)
            if isSpawnProtected(player.id, now: snapshot.serverTime) {
                node.alpha = 0.72 + 0.18 * CGFloat((sin(currentTime * 9) + 1) * 0.5)
            } else {
                node.alpha = 1
            }
            playerNodes[player.id] = node
        }
        for (id, node) in Array(playerNodes) where !snapshot.players.contains(where: { $0.id == id }) {
            node.removeFromParent()
            playerNodes[id] = nil
        }
        drawDeathOverlay(now: currentTime)
    }

    func setKey(_ keyCode: UInt16, pressed: Bool) {
        if startPhase != .game || isGameOver { return }
        if pressed {
            pressedKeys.insert(keyCode)
        } else {
            pressedKeys.remove(keyCode)
        }
    }

    func handleKeyDown(_ event: NSEvent) {
        if startPhase == .alias {
            handleAliasKey(event)
            return
        }
        setKey(event.keyCode, pressed: true)
    }

    func setLocalPlayerName(_ name: String) {
        localWorld.players[localPlayerID]?.name = name
    }

    func applyCurrentAlias() {
        let name = playerNameFromAlias()
        setLocalPlayerName(name)
        onAliasChanged?(name)
    }

    private func sanitizedAlias() -> String {
        aliasText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func playerNameFromAlias() -> String {
        let alias = sanitizedAlias()
        return alias.isEmpty ? "Spieler" : alias
    }

    private func handleAliasKey(_ event: NSEvent) {
        switch event.keyCode {
        case 36, 76:
            finishAliasEntry()
        case 51:
            if !aliasText.isEmpty {
                aliasText.removeLast()
            }
        default:
            guard let text = event.charactersIgnoringModifiers, !text.isEmpty else { return }
            if event.modifierFlags.contains(.command) { return }
            for character in text where !character.isNewline {
                if aliasText.count < 18 {
                    aliasText.append(character)
                }
            }
        }
    }

    private func finishAliasEntry() {
        applyCurrentAlias()
        startPhase = .mainMenu
        startPageRevealStart = CACurrentMediaTime()
        childNode(withName: "aliasScreen")?.removeFromParent()
    }

    private func handleMouseDown(_ event: NSEvent) {
        if handleClick(windowPoint: event.locationInWindow) {
            return
        }

        var candidates = [event.location(in: self)]
        if let view {
            let viewPoint = view.convert(event.locationInWindow, from: nil)
            candidates.append(convertPoint(fromView: viewPoint))
        }

        for point in candidates {
            if handleClick(scenePoint: point) {
                return
            }
        }
    }

    func returnFromMenuToMainMenu() {
        guard shouldShowMenuBackButton else { return }
        startPhase = .mainMenu
        startPageRevealStart = CACurrentMediaTime()
        childNode(withName: "secondaryMenuScreen")?.removeFromParent()
        childNode(withName: "skinSelectionScreen")?.removeFromParent()
    }

    @discardableResult
    func handleClick(windowPoint: CGPoint) -> Bool {
        guard let view else { return false }
        let viewPoint = view.convert(windowPoint, from: nil)
        let scenePoint = convertPoint(fromView: viewPoint)
        return handleClick(scenePoint: scenePoint)
    }

    @discardableResult
    func handleClick(scenePoint: CGPoint) -> Bool {
        if startPhase == .intro { return false }
        if startPhase == .alias {
            if isButtonHit(aliasContinueFrame, at: scenePoint) {
                finishAliasEntry()
                return true
            }
            return false
        }
        if startPhase == .mainMenu {
            if isButtonHit(accountCoinsFrame, at: scenePoint) {
                startPhase = .coinShop
                startPageRevealStart = CACurrentMediaTime()
                return true
            }
            for (item, frame) in menuItemFrames where isButtonHit(frame, at: scenePoint) {
                handleMainMenuSelection(item)
                return true
            }
            if isButtonHit(skinPageButtonFrame, at: scenePoint) {
                startPhase = .skinMenu
                startPageRevealStart = CACurrentMediaTime()
                return true
            }
            for (index, frame) in mapButtonFrames where isButtonHit(frame, at: scenePoint) {
                selectedMapIndex = index
                return true
            }
            if isButtonHit(offlineStartFrame, at: scenePoint) {
                applyCurrentAlias()
                startSelectedMap(type: .botTraining)
                onStartOffline?()
                return true
            } else if isButtonHit(connectServerFrame, at: scenePoint) {
                onConnectServer?()
                return true
            } else if isButtonHit(onlineStartFrame, at: scenePoint) {
                applyCurrentAlias()
                startSelectedMap(type: .online)
                onJoinOnline?()
                return true
            }
            return false
        }

        if startPhase == .skinMenu {
            if isButtonHit(accountCoinsFrame, at: scenePoint) {
                startPhase = .coinShop
                startPageRevealStart = CACurrentMediaTime()
                return true
            }
            for (rarity, frame) in skinCategoryFrames where isButtonHit(frame, at: scenePoint) {
                selectedSkinCategory = rarity
                if let firstIndex = trashSkins.firstIndex(where: { $0.rarity == rarity }) {
                    selectedSkinIndex = firstIndex
                }
                return true
            }
            for (index, frame) in skinOptionFrames where isButtonHit(frame, at: scenePoint) {
                selectedSkinIndex = index
                return true
            }
            let selectedSkin = trashSkins[max(0, min(selectedSkinIndex, trashSkins.count - 1))]
            if isButtonHit(unlockSkinFrame, at: scenePoint) {
                _ = model?.unlockSkin(selectedSkin.id)
                return true
            }
            if isButtonHit(equipSkinFrame, at: scenePoint) {
                if model?.equipSkin(selectedSkin.id) == true {
                    selectedSkinIndex = trashSkins.firstIndex { $0.id == selectedSkin.id } ?? selectedSkinIndex
                }
                return true
            }
            if isButtonHit(openEditorFrame, at: scenePoint), model?.profile.premium.isActive == true {
                startPhase = .skinEditor
                startPageRevealStart = CACurrentMediaTime()
                return true
            }
            return false
        }

        if startPhase == .skinEditor || startPhase == .coinShop || startPhase == .premium || startPhase == .settings {
            if isButtonHit(accountCoinsFrame, at: scenePoint) {
                startPhase = .coinShop
                startPageRevealStart = CACurrentMediaTime()
                return true
            }
            if startPhase == .skinEditor {
                for (key, frame) in editorOptionFrames where isButtonHit(frame, at: scenePoint) {
                    applyEditorOption(key)
                    return true
                }
            }
            if startPhase == .coinShop {
                for (index, frame) in coinPackageFrames where isButtonHit(frame, at: scenePoint) {
                    buyCoinPackage(at: index)
                    return true
                }
                if isButtonHit(dailyRewardFrame, at: scenePoint) {
                    _ = model?.claimDailyReward()
                    return true
                }
            }
            if startPhase == .premium, isButtonHit(premiumActionFrame, at: scenePoint) {
                model?.purchaseTrashPass()
                return true
            }
            if startPhase == .premium, isButtonHit(premiumManageFrame, at: scenePoint) {
                model?.openSubscriptionManagement()
                return true
            }
            if startPhase == .premium, isButtonHit(premiumRestoreFrame, at: scenePoint) {
                model?.restorePurchases()
                return true
            }
            if startPhase == .premium {
                for (rarity, frame) in premiumTierFrames where isButtonHit(frame, at: scenePoint) {
                    model?.activatePremiumTier(rarity)
                    return true
                }
            }
            return false
        }

        guard isGameOver else { return false }
        if isButtonHit(startButtonFrame, at: scenePoint) {
            startNewGame()
            return true
        } else if isButtonHit(leaveWorldFrame, at: scenePoint) {
            leaveToMainMenu()
            return true
        }
        return false
    }

    private func isButtonHit(_ buttonFrame: CGRect, at point: CGPoint, horizontalOutset: CGFloat = 10, verticalOutset: CGFloat = 8) -> Bool {
        guard !buttonFrame.isEmpty else { return false }
        return buttonFrame.insetBy(dx: -horizontalOutset, dy: -verticalOutset).contains(point)
    }

    func showStartScreen() {
        startPhase = .mainMenu
        isGameOver = false
        pressedKeys.removeAll()
    }

    func showIntroScreen() {
        startPhase = .intro
        introStartTime = nil
        startPageRevealStart = nil
        isGameOver = false
        pressedKeys.removeAll()
    }

    private func handleMainMenuSelection(_ item: MainMenuItem) {
        selectedMenuItem = item
        switch item {
        case .play:
            break
        case .botGame:
            applyCurrentAlias()
            startSelectedMap(type: .botTraining)
            onStartOffline?()
        case .skins:
            startPhase = .skinMenu
            startPageRevealStart = CACurrentMediaTime()
        case .skinEditor:
            startPhase = .skinEditor
            startPageRevealStart = CACurrentMediaTime()
        case .coinShop:
            startPhase = .coinShop
            startPageRevealStart = CACurrentMediaTime()
        case .premium:
            startPhase = .premium
            startPageRevealStart = CACurrentMediaTime()
        case .settings:
            startPhase = .settings
            startPageRevealStart = CACurrentMediaTime()
        }
    }

    func startSelectedMap(type: LocalMatchType = .botTraining) {
        startPhase = .game
        isGameOver = false
        deathMessage = nil
        localMatchType = type
        localMatchID = UUID().uuidString
        localMatchEliminations = 0
        botEatCount = 0
        latestMatchReward = nil
        latestLevelRewards = []
        matchStartedAt = lastUpdateTime ?? CACurrentMediaTime()
        childNode(withName: "startScreen")?.removeFromParent()
        childNode(withName: "aliasScreen")?.removeFromParent()
        childNode(withName: "skinSelectionScreen")?.removeFromParent()
        childNode(withName: "secondaryMenuScreen")?.removeFromParent()
        offlineStartFrame = .zero
        connectServerFrame = .zero
        onlineStartFrame = .zero
        leaveWorldFrame = .zero
        skinButtonFrame = .zero
        skinPageButtonFrame = .zero
        accountCoinsFrame = .zero
        skinOptionFrames.removeAll()
        skinCategoryFrames.removeAll()
        menuItemFrames.removeAll()
        unlockSkinFrame = .zero
        equipSkinFrame = .zero
        openEditorFrame = .zero
        dailyRewardFrame = .zero
        coinPackageFrames.removeAll()
        editorOptionFrames.removeAll()
        premiumManageFrame = .zero
        premiumRestoreFrame = .zero
        premiumTierFrames.removeAll()
        skinMenuOpen = false
        mapButtonFrames.removeAll()
        pressedKeys.removeAll()
        boostUntil = 0
        nextBoostAt = (lastUpdateTime ?? CACurrentMediaTime()) + boostInterval
        resetLocalWorld()
    }

    private func addPlaceholder() {
        let container = SKNode()
        container.name = "placeholder"
        container.zPosition = 50

        let title = SKLabelNode(text: "Trash Battle Royale")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = 42
        title.fontColor = .white
        title.position = CGPoint(x: frame.midX, y: frame.midY + 34)

        let subtitle = SKLabelNode(text: "Online Battle startet über den Server. Maus bewegen, Klick oder Leertaste = Dash.")
        subtitle.fontName = "AvenirNext-Medium"
        subtitle.fontSize = 18
        subtitle.fontColor = NSColor.white.withAlphaComponent(0.75)
        subtitle.position = CGPoint(x: frame.midX, y: frame.midY - 10)

        container.addChild(title)
        container.addChild(subtitle)
        addChild(container)
    }

    private var selectedMap: BattleMap {
        battleMaps[max(0, min(selectedMapIndex, battleMaps.count - 1))]
    }

    private func drawIntroScreen(now: TimeInterval) {
        if introStartTime == nil {
            introStartTime = now
        }

        let elapsed = now - (introStartTime ?? now)
        childNode(withName: "introScreen")?.removeFromParent()
        removeGameplayNodesForMenu()

        if elapsed >= 3.0 {
            startPhase = .alias
            startPageRevealStart = now
            childNode(withName: "introScreen")?.removeFromParent()
            drawAliasScreen(now: now)
            return
        }

        let intro = SKNode()
        intro.name = "introScreen"
        intro.zPosition = 300

        drawFancyMenuBackground(on: intro, now: now, intensity: 1.0)

        let titleContainer = SKNode()
        titleContainer.position = CGPoint(x: frame.midX, y: frame.midY)

        let trash = SKLabelNode(text: "TRASH")
        trash.fontName = "AvenirNext-Heavy"
        trash.fontSize = min(92, max(54, frame.width * 0.09))
        trash.fontColor = .white
        trash.position = CGPoint(x: 0, y: 24)
        trash.verticalAlignmentMode = .center

        let battle = SKLabelNode(text: "BATTLE ROYALE")
        battle.fontName = "AvenirNext-Heavy"
        battle.fontSize = min(44, max(25, frame.width * 0.043))
        battle.fontColor = NSColor.white.withAlphaComponent(0.92)
        battle.position = CGPoint(x: 0, y: -44)
        battle.verticalAlignmentMode = .center

        for label in [trash, battle] {
            label.horizontalAlignmentMode = .center
            let glow = SKLabelNode(text: label.text)
            glow.fontName = label.fontName
            glow.fontSize = label.fontSize
            glow.fontColor = NSColor.systemGreen.withAlphaComponent(0.22)
            glow.position = CGPoint(x: label.position.x + 3, y: label.position.y - 3)
            glow.verticalAlignmentMode = .center
            glow.horizontalAlignmentMode = .center
            titleContainer.addChild(glow)
            titleContainer.addChild(label)
        }

        let alpha: CGFloat
        let scale: CGFloat
        if elapsed < 0.4 {
            let progress = CGFloat(elapsed / 0.4)
            alpha = smoothstep(progress)
            scale = 0.90 + 0.10 * smoothstep(progress)
        } else if elapsed < 2.0 {
            alpha = 1
            scale = 1
        } else {
            let progress = CGFloat((elapsed - 2.0) / 1.0)
            alpha = 1 - smoothstep(progress)
            scale = 1.0 + 0.05 * smoothstep(progress)
        }

        titleContainer.alpha = alpha
        titleContainer.setScale(scale)
        intro.addChild(titleContainer)
        addChild(intro)
    }

    private func smoothstep(_ value: CGFloat) -> CGFloat {
        let x = min(1, max(0, value))
        return x * x * (3 - 2 * x)
    }

    private func drawAliasScreen(now: TimeInterval) {
        childNode(withName: "aliasScreen")?.removeFromParent()
        childNode(withName: "introScreen")?.removeFromParent()
        removeGameplayNodesForMenu()

        let screen = SKNode()
        screen.name = "aliasScreen"
        screen.zPosition = 220
        if let startPageRevealStart {
            let progress = CGFloat((now - startPageRevealStart) / 0.7)
            let eased = smoothstep(progress)
            screen.alpha = eased
            screen.position = CGPoint(x: 0, y: -18 * (1 - eased))
            if progress >= 1 {
                self.startPageRevealStart = nil
            }
        }

        drawFancyMenuBackground(on: screen, now: now, intensity: 1.0)

        let heading = SKLabelNode(text: "Choose your Alias")
        heading.fontName = "AvenirNext-Heavy"
        heading.fontSize = min(48, max(34, frame.width * 0.045))
        heading.fontColor = .white
        heading.position = CGPoint(x: frame.midX, y: frame.midY + 128)
        let headingGlow = SKLabelNode(text: heading.text)
        headingGlow.fontName = heading.fontName
        headingGlow.fontSize = heading.fontSize
        headingGlow.fontColor = NSColor.systemGreen.withAlphaComponent(0.22)
        headingGlow.position = CGPoint(x: heading.position.x + 3, y: heading.position.y - 3)
        screen.addChild(headingGlow)
        screen.addChild(heading)

        let label = SKLabelNode(text: "YOUR ALIAS")
        label.fontName = "AvenirNext-DemiBold"
        label.fontSize = 14
        label.fontColor = NSColor.white.withAlphaComponent(0.65)
        label.position = CGPoint(x: frame.midX, y: frame.midY + 62)
        screen.addChild(label)

        let fieldFrame = CGRect(x: frame.midX - 180, y: frame.midY - 8, width: 360, height: 58)
        let field = SKShapeNode(rectOf: fieldFrame.size, cornerRadius: 8)
        field.position = CGPoint(x: fieldFrame.midX, y: fieldFrame.midY)
        field.fillColor = NSColor(calibratedWhite: 0.08, alpha: 1)
        field.strokeColor = NSColor.systemGreen.withAlphaComponent(0.75)
        field.lineWidth = 2
        screen.addChild(field)

        let alias = SKLabelNode(text: sanitizedAlias())
        alias.fontName = "AvenirNext-Heavy"
        alias.fontSize = 24
        alias.fontColor = .white
        alias.verticalAlignmentMode = .center
        alias.position = CGPoint(x: fieldFrame.midX, y: fieldFrame.midY)
        screen.addChild(alias)

        aliasContinueFrame = CGRect(x: frame.midX - 140, y: frame.midY - 100, width: 280, height: 54)
        drawMenuButton(text: "CONTINUE", frame: aliasContinueFrame, fill: .systemGreen, textColor: .black, on: screen)

        let hint = SKLabelNode(text: "Tippe deinen Namen und drücke Enter")
        hint.fontName = "AvenirNext-Medium"
        hint.fontSize = 14
        hint.fontColor = NSColor.white.withAlphaComponent(0.48)
        hint.position = CGPoint(x: frame.midX, y: frame.midY - 134)
        screen.addChild(hint)

        addChild(screen)
    }

    private func drawAccountBar(on screen: SKNode) {
        let balance = model?.profile.wallet.balance ?? 0
        let isPremium = model?.profile.premium.isActive ?? false
        let text = "Coins \(formatCoins(balance))"
        let width: CGFloat = isPremium ? 182 : 142
        accountCoinsFrame = CGRect(x: frame.width - width - 24, y: frame.height - 58, width: width, height: 38)

        let pill = SKShapeNode(rectOf: accountCoinsFrame.size, cornerRadius: 8)
        pill.position = CGPoint(x: accountCoinsFrame.midX, y: accountCoinsFrame.midY)
        pill.fillColor = NSColor.black.withAlphaComponent(0.72)
        pill.strokeColor = NSColor.systemYellow.withAlphaComponent(0.82)
        pill.lineWidth = 1.6
        screen.addChild(pill)

        let coin = SKShapeNode(circleOfRadius: 8)
        coin.position = CGPoint(x: accountCoinsFrame.minX + 18, y: accountCoinsFrame.midY)
        coin.fillColor = .systemYellow
        coin.strokeColor = .white
        coin.lineWidth = 1
        screen.addChild(coin)

        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = 13
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .left
        label.position = CGPoint(x: accountCoinsFrame.minX + 34, y: accountCoinsFrame.midY)
        screen.addChild(label)

        guard isPremium else { return }
        let badge = SKLabelNode(text: "P")
        badge.fontName = "AvenirNext-Heavy"
        badge.fontSize = 13
        badge.fontColor = .black
        badge.verticalAlignmentMode = .center
        badge.horizontalAlignmentMode = .center
        badge.position = CGPoint(x: accountCoinsFrame.maxX - 18, y: accountCoinsFrame.midY)
        let badgeBack = SKShapeNode(circleOfRadius: 10)
        badgeBack.position = badge.position
        badgeBack.fillColor = .systemCyan
        badgeBack.strokeColor = .white
        badgeBack.lineWidth = 1
        screen.addChild(badgeBack)
        screen.addChild(badge)
    }

    private func drawMainMenuRail(on screen: SKNode) {
        menuItemFrames.removeAll()
        let railFrame = CGRect(x: 24, y: 70, width: 185, height: min(520, frame.height - 130))
        let railGlow = SKShapeNode(rectOf: CGSize(width: railFrame.width + 12, height: railFrame.height + 12), cornerRadius: 12)
        railGlow.position = CGPoint(x: railFrame.midX, y: railFrame.midY)
        railGlow.fillColor = NSColor.systemGreen.withAlphaComponent(0.08)
        railGlow.strokeColor = .clear
        screen.addChild(railGlow)

        let rail = SKShapeNode(rectOf: railFrame.size, cornerRadius: 8)
        rail.position = CGPoint(x: railFrame.midX, y: railFrame.midY)
        rail.fillColor = NSColor(calibratedRed: 0.030, green: 0.045, blue: 0.050, alpha: 0.96)
        rail.strokeColor = NSColor.systemCyan.withAlphaComponent(0.34)
        rail.lineWidth = 1.5
        screen.addChild(rail)

        let startY = railFrame.maxY - 58
        for (index, item) in MainMenuItem.allCases.enumerated() {
            let itemFrame = CGRect(x: railFrame.minX + 14, y: startY - CGFloat(index) * 58, width: railFrame.width - 28, height: 42)
            menuItemFrames[item] = itemFrame
            let selected = item == selectedMenuItem
            drawMenuButton(
                text: item.rawValue.uppercased(),
                frame: itemFrame,
                fill: selected ? NSColor.systemGreen : NSColor(calibratedWhite: 0.11, alpha: 1),
                textColor: selected ? .black : .white,
                on: screen
            )
        }
    }

    private func drawSecondaryScreenBase(title: String, subtitle: String?, now: TimeInterval) -> SKNode {
        childNode(withName: "secondaryMenuScreen")?.removeFromParent()
        childNode(withName: "startScreen")?.removeFromParent()
        childNode(withName: "skinSelectionScreen")?.removeFromParent()
        removeGameplayNodesForMenu()

        let screen = SKNode()
        screen.name = "secondaryMenuScreen"
        screen.zPosition = 212
        if let startPageRevealStart {
            let progress = CGFloat((now - startPageRevealStart) / 0.55)
            let eased = smoothstep(progress)
            screen.alpha = eased
            screen.position = CGPoint(x: 0, y: -14 * (1 - eased))
            if progress >= 1 {
                self.startPageRevealStart = nil
            }
        }

        drawFancyMenuBackground(on: screen, now: now, intensity: 0.86)
        drawAccountBar(on: screen)

        let titleLabel = SKLabelNode(text: title)
        titleLabel.fontName = "AvenirNext-Heavy"
        titleLabel.fontSize = 42
        titleLabel.fontColor = .white
        titleLabel.position = CGPoint(x: frame.midX, y: frame.height - 92)
        let titleGlow = SKLabelNode(text: title)
        titleGlow.fontName = titleLabel.fontName
        titleGlow.fontSize = titleLabel.fontSize
        titleGlow.fontColor = NSColor.systemCyan.withAlphaComponent(0.22)
        titleGlow.position = CGPoint(x: titleLabel.position.x + 3, y: titleLabel.position.y - 3)
        screen.addChild(titleGlow)
        screen.addChild(titleLabel)

        if let subtitle {
            let subtitleLabel = SKLabelNode(text: subtitle)
            subtitleLabel.fontName = "AvenirNext-DemiBold"
            subtitleLabel.fontSize = 16
            subtitleLabel.fontColor = NSColor.white.withAlphaComponent(0.66)
            subtitleLabel.position = CGPoint(x: frame.midX, y: frame.height - 126)
            screen.addChild(subtitleLabel)
        }

        return screen
    }

    private func drawCoinShopScreen(now: TimeInterval) {
        let screen = drawSecondaryScreenBase(title: "Coin-Shop", subtitle: "Coins kaufen oder durch abgeschlossene Online-Matches verdienen", now: now)
        skinCategoryFrames.removeAll()
        unlockSkinFrame = .zero
        equipSkinFrame = .zero
        openEditorFrame = .zero
        dailyRewardFrame = .zero
        coinPackageFrames.removeAll()
        editorOptionFrames.removeAll()

        let packages = StoreProductIDs.coinPackages
        let spacing: CGFloat = 22
        let cardWidth = min(250, max(205, (frame.width - 190 - spacing * CGFloat(packages.count - 1)) / CGFloat(packages.count)))
        let cardSize = CGSize(width: cardWidth, height: 150)
        let totalWidth = CGFloat(packages.count) * cardSize.width + CGFloat(packages.count - 1) * spacing
        let startX = frame.midX - totalWidth / 2 + cardSize.width / 2
        let packageY = frame.midY + 118

        for (index, package) in packages.enumerated() {
            let center = CGPoint(x: startX + CGFloat(index) * (cardSize.width + spacing), y: packageY)
            let rect = CGRect(x: center.x - cardSize.width / 2, y: center.y - cardSize.height / 2, width: cardSize.width, height: cardSize.height)
            coinPackageFrames[index] = rect
            drawCoinPackage(coins: package.coins, price: package.fallbackPrice, rect: rect, on: screen)
        }

        let panelFrame = CGRect(x: frame.midX - 390, y: frame.midY - 230, width: 780, height: 205)
        let card = SKShapeNode(rectOf: panelFrame.size, cornerRadius: 8)
        card.position = CGPoint(x: panelFrame.midX, y: panelFrame.midY)
        card.fillColor = NSColor(calibratedWhite: 0.08, alpha: 1)
        card.strokeColor = NSColor.systemYellow.withAlphaComponent(0.42)
        card.lineWidth = 1.5
        screen.addChild(card)

        let today = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        let claimed = model?.profile.rewardLedger.lastDailyRewardDay == today
        let completedToday = model?.profile.rewardLedger.completedOnlineRewardDay == today
        let rows = [
            "Online-Matches geben Coins.",
            "Bot-Spiele geben keine Belohnungen.",
            claimed ? "Tägliche Belohnung abgeholt" : (completedToday ? "Tägliche Belohnung: +\(formatCoins(CoinRewardRules.dailyCoins)) Coins" : "Spiele heute ein Online-Match: +\(formatCoins(CoinRewardRules.dailyCoins)) Coins")
        ]
        for (index, row) in rows.enumerated() {
            let label = SKLabelNode(text: row)
            label.fontName = index == 0 ? "AvenirNext-Heavy" : "AvenirNext-DemiBold"
            label.fontSize = index == 0 ? 20 : 17
            label.fontColor = .white
            label.position = CGPoint(x: frame.midX, y: panelFrame.maxY - 44 - CGFloat(index) * 36)
            screen.addChild(label)
        }

        dailyRewardFrame = CGRect(x: frame.midX - 150, y: panelFrame.minY + 22, width: 300, height: 46)
        drawMenuButton(text: claimed ? "HEUTE ABGEHOLT" : "NACH ONLINE-MATCH", frame: dailyRewardFrame, fill: claimed ? NSColor(calibratedWhite: 0.18, alpha: 1) : NSColor(calibratedWhite: 0.16, alpha: 1), textColor: .white, on: screen)

        addChild(screen)
    }

    private func drawCoinPackage(coins: Int, price: String, rect: CGRect, on screen: SKNode) {
        let glow = SKShapeNode(rectOf: CGSize(width: rect.width + 10, height: rect.height + 10), cornerRadius: 12)
        glow.position = CGPoint(x: rect.midX, y: rect.midY)
        glow.fillColor = NSColor.systemYellow.withAlphaComponent(0.10)
        glow.strokeColor = .clear
        screen.addChild(glow)

        let card = SKShapeNode(rectOf: rect.size, cornerRadius: 8)
        card.position = CGPoint(x: rect.midX, y: rect.midY)
        card.fillColor = NSColor(calibratedRed: 0.12, green: 0.10, blue: 0.035, alpha: 1)
        card.strokeColor = NSColor.systemYellow.withAlphaComponent(0.90)
        card.lineWidth = 2.0
        screen.addChild(card)

        let coin = SKShapeNode(circleOfRadius: 13)
        coin.position = CGPoint(x: rect.midX, y: rect.maxY - 30)
        coin.fillColor = .systemYellow
        coin.strokeColor = .white
        coin.lineWidth = 1.3
        screen.addChild(coin)

        let amount = SKLabelNode(text: "\(formatCoins(coins)) Coins")
        amount.fontName = "AvenirNext-Heavy"
        amount.fontSize = fittedButtonFontSize(for: "\(formatCoins(coins)) Coins", in: CGRect(x: rect.minX, y: rect.minY, width: rect.width - 34, height: rect.height))
        amount.fontColor = .white
        amount.position = CGPoint(x: rect.midX, y: rect.maxY - 66)
        screen.addChild(amount)

        let price = SKLabelNode(text: price)
        price.fontName = "AvenirNext-DemiBold"
        price.fontSize = 13
        price.fontColor = NSColor.white.withAlphaComponent(0.62)
        price.position = CGPoint(x: rect.midX, y: rect.maxY - 94)
        screen.addChild(price)

        let action = SKLabelNode(text: "KAUFEN")
        action.fontName = "AvenirNext-Heavy"
        action.fontSize = 12
        action.fontColor = .systemYellow
        action.position = CGPoint(x: rect.midX, y: rect.minY + 26)
        screen.addChild(action)
    }

    private func drawPremiumScreen(now: TimeInterval) {
        let isActive = model?.profile.premium.isActive ?? false
        premiumTierFrames.removeAll()
        let screen = drawSecondaryScreenBase(title: "Abos", subtitle: "Kosmetische Skin-Stufen pro Monat · keine Spielvorteile", now: now)
        let panelWidth = min(max(980, frame.width * 0.78), 1_220)
        let panelFrame = CGRect(x: frame.midX - panelWidth / 2, y: frame.midY - 210, width: panelWidth, height: 440)
        let panel = SKShapeNode(rectOf: panelFrame.size, cornerRadius: 8)
        panel.position = CGPoint(x: panelFrame.midX, y: panelFrame.midY)
        panel.fillColor = NSColor(calibratedWhite: 0.08, alpha: 1)
        panel.strokeColor = NSColor.systemCyan.withAlphaComponent(0.72)
        panel.lineWidth = 1.8
        screen.addChild(panel)

        let headline = SKLabelNode(text: "Abo auswählen")
        headline.fontName = "AvenirNext-Heavy"
        headline.fontSize = 26
        headline.fontColor = .white
        headline.position = CGPoint(x: panelFrame.midX, y: panelFrame.maxY - 46)
        screen.addChild(headline)

        let note = SKLabelNode(text: isActive ? "Aktivierte Stufen bleiben rein kosmetisch." : "Höhere Abos enthalten automatisch alle niedrigeren Stufen.")
        note.fontName = "AvenirNext-DemiBold"
        note.fontSize = 15
        note.fontColor = NSColor.white.withAlphaComponent(0.62)
        note.position = CGPoint(x: panelFrame.midX, y: panelFrame.maxY - 78)
        screen.addChild(note)

        let plans: [(rarity: SkinRarity?, title: String, price: String, benefits: [String], color: NSColor)] = [
            (nil, "Basis", "1,99 €/Monat", ["Workshop", "Basis-Skins", "Premium-Badge"], .systemCyan),
            (.epic, "Epic", "2,99 €/Monat", ["Basis enthalten", "Epic-Skins", "Effekt-Skins"], rarityColor(.epic)),
            (.legendary, "Legendary", "3,99 €/Monat", ["Epic enthalten", "Legendary-Skins", "Reaktive Looks"], rarityColor(.legendary)),
            (.mythic, "Mythic", "4,99 €/Monat", ["Legendary enthalten", "Mythic-Skins", "Top-Effekte"], rarityColor(.mythic))
        ]

        let gap: CGFloat = 18
        let sideInset: CGFloat = 28
        let cardWidth = (panelFrame.width - sideInset * 2 - gap * CGFloat(plans.count - 1)) / CGFloat(plans.count)
        let cardHeight: CGFloat = 260
        let cardY = panelFrame.minY + 82
        for (index, plan) in plans.enumerated() {
            let cardFrame = CGRect(
                x: panelFrame.minX + sideInset + CGFloat(index) * (cardWidth + gap),
                y: cardY,
                width: cardWidth,
                height: cardHeight
            )
            let active: Bool
            if let rarity = plan.rarity {
                active = model?.profile.premium.unlocks(rarity) ?? false
                premiumTierFrames[rarity] = cardFrame
            } else {
                active = isActive
                premiumActionFrame = cardFrame
            }
            drawPremiumPlanCard(
                title: plan.title,
                price: plan.price,
                benefits: plan.benefits,
                color: plan.color,
                active: active,
                frame: cardFrame,
                on: screen
            )
        }

        premiumManageFrame = CGRect(x: panelFrame.minX + 46, y: panelFrame.minY + 34, width: 210, height: 44)
        premiumRestoreFrame = CGRect(x: panelFrame.maxX - 256, y: panelFrame.minY + 34, width: 210, height: 44)
        drawMenuButton(text: "ABO VERWALTEN", frame: premiumManageFrame, fill: NSColor(calibratedWhite: 0.16, alpha: 1), textColor: .white, on: screen)
        drawMenuButton(text: "WIEDERHERSTELLEN", frame: premiumRestoreFrame, fill: NSColor(calibratedWhite: 0.16, alpha: 1), textColor: .white, on: screen)
        addChild(screen)
    }

    private func drawPremiumPlanCard(title: String, price: String, benefits: [String], color: NSColor, active: Bool, frame: CGRect, on screen: SKNode) {
        let glow = SKShapeNode(rectOf: CGSize(width: frame.width + 12, height: frame.height + 12), cornerRadius: 12)
        glow.position = CGPoint(x: frame.midX, y: frame.midY)
        glow.fillColor = color.withAlphaComponent(active ? 0.20 : 0.09)
        glow.strokeColor = .clear
        screen.addChild(glow)

        let card = SKShapeNode(rectOf: frame.size, cornerRadius: 8)
        card.position = CGPoint(x: frame.midX, y: frame.midY)
        card.fillColor = active ? color.withAlphaComponent(0.20) : NSColor(calibratedRed: 0.050, green: 0.055, blue: 0.064, alpha: 1)
        card.strokeColor = active ? color : NSColor.white.withAlphaComponent(0.24)
        card.lineWidth = active ? 2.4 : 1.4
        screen.addChild(card)

        let stripe = SKShapeNode(rectOf: CGSize(width: frame.width - 20, height: 5), cornerRadius: 3)
        stripe.position = CGPoint(x: frame.midX, y: frame.maxY - 15)
        stripe.fillColor = color
        stripe.strokeColor = .clear
        screen.addChild(stripe)

        let titleLabel = SKLabelNode(text: title.uppercased())
        titleLabel.fontName = "AvenirNext-Heavy"
        titleLabel.fontSize = fittedButtonFontSize(for: title.uppercased(), in: CGRect(x: frame.minX, y: frame.minY, width: frame.width - 24, height: frame.height))
        titleLabel.fontColor = active ? color : .white
        titleLabel.position = CGPoint(x: frame.midX, y: frame.maxY - 42)
        screen.addChild(titleLabel)

        let priceLabel = SKLabelNode(text: price)
        priceLabel.fontName = "AvenirNext-Heavy"
        priceLabel.fontSize = fittedButtonFontSize(for: price, in: CGRect(x: frame.minX, y: frame.minY, width: frame.width - 24, height: frame.height))
        priceLabel.fontColor = .white
        priceLabel.position = CGPoint(x: frame.midX, y: frame.maxY - 75)
        screen.addChild(priceLabel)

        for (index, benefit) in benefits.enumerated() {
            let benefitLabel = SKLabelNode(text: benefit)
            benefitLabel.fontName = "AvenirNext-DemiBold"
            benefitLabel.fontSize = min(14, fittedButtonFontSize(for: benefit, in: CGRect(x: frame.minX, y: frame.minY, width: frame.width - 24, height: frame.height)))
            benefitLabel.fontColor = NSColor.white.withAlphaComponent(0.72)
            benefitLabel.position = CGPoint(x: frame.midX, y: frame.maxY - 118 - CGFloat(index) * 26)
            screen.addChild(benefitLabel)
        }

        let badgeFrame = CGRect(x: frame.minX + 16, y: frame.minY + 18, width: frame.width - 32, height: 42)
        drawMenuButton(
            text: active ? "AKTIV" : "FREISCHALTEN",
            frame: badgeFrame,
            fill: active ? color : NSColor(calibratedWhite: 0.18, alpha: 1),
            textColor: active ? .black : .white,
            on: screen
        )
    }

    private func drawSkinEditorScreen(now: TimeInterval) {
        let screen = drawSecondaryScreenBase(title: "Skin-Editor", subtitle: "Premium-Editor mit festen Vorlagen, ohne freies Zeichnen", now: now)
        let isPremium = model?.profile.premium.isActive ?? false
        editorOptionFrames.removeAll()
        guard isPremium else {
            let label = SKLabelNode(text: "Premium benötigt")
            label.fontName = "AvenirNext-Heavy"
            label.fontSize = 30
            label.fontColor = .systemYellow
            label.position = CGPoint(x: frame.midX, y: frame.midY + 18)
            screen.addChild(label)
            let note = SKLabelNode(text: "Editor-Zugriff ist kosmetisch und gibt keine Spielvorteile")
            note.fontName = "AvenirNext-DemiBold"
            note.fontSize = 16
            note.fontColor = NSColor.white.withAlphaComponent(0.62)
            note.position = CGPoint(x: frame.midX, y: frame.midY - 28)
            screen.addChild(note)
            addChild(screen)
            return
        }

        let customization = model?.profile.editorCustomization ?? SkinEditorCustomization()
        let margin: CGFloat = 56
        let gap: CGFloat = 28
        let previewWidth = min(300, max(240, frame.width * 0.24))
        let availableWidth = frame.width - margin * 2 - gap - previewWidth
        let editorWidth = min(760, max(610, availableWidth))
        let editorHeight = min(540, frame.height - 210)
        let contentTop = frame.height - 150
        let contentBottom: CGFloat = 46
        let editorY = contentBottom + max(0, (contentTop - contentBottom - editorHeight) / 2)
        let editorFrame = CGRect(
            x: max(margin, (frame.width - editorWidth - gap - previewWidth) / 2),
            y: editorY,
            width: editorWidth,
            height: editorHeight
        )
        let previewFrame = CGRect(
            x: editorFrame.maxX + gap,
            y: editorFrame.minY,
            width: previewWidth,
            height: editorFrame.height
        )

        let editorPanel = SKShapeNode(rectOf: editorFrame.size, cornerRadius: 8)
        editorPanel.position = CGPoint(x: editorFrame.midX, y: editorFrame.midY)
        editorPanel.fillColor = NSColor(calibratedWhite: 0.06, alpha: 0.96)
        editorPanel.strokeColor = NSColor.white.withAlphaComponent(0.16)
        editorPanel.lineWidth = 1.2
        screen.addChild(editorPanel)

        let previewPanel = SKShapeNode(rectOf: previewFrame.size, cornerRadius: 8)
        previewPanel.position = CGPoint(x: previewFrame.midX, y: previewFrame.midY)
        previewPanel.fillColor = NSColor(calibratedWhite: 0.07, alpha: 0.98)
        previewPanel.strokeColor = NSColor.systemCyan.withAlphaComponent(0.44)
        previewPanel.lineWidth = 1.6
        screen.addChild(previewPanel)

        let equippedSkin = trashSkins.first(where: { $0.id == model?.profile.selectedCosmeticSkinID }) ?? trashSkins[0]
        let skin = editedSkin(from: equippedSkin, customization: customization)

        let previewTitle = SKLabelNode(text: "VORSCHAU")
        previewTitle.fontName = "AvenirNext-Heavy"
        previewTitle.fontSize = 16
        previewTitle.fontColor = .white
        previewTitle.position = CGPoint(x: previewFrame.midX, y: previewFrame.maxY - 34)
        screen.addChild(previewTitle)

        let preview = SKNode()
        preview.position = CGPoint(x: previewFrame.midX, y: previewFrame.midY + 55 + sin(now * 2.1) * 8)
        preview.setScale(2.35)
        preview.zRotation = sin(now * 1.4) * 0.13
        addTrashSkinPreview(skin, to: preview)
        let face = SKLabelNode(text: skin.face)
        face.fontName = "AvenirNext-Heavy"
        face.fontSize = skin.face.count > 2 ? 8 : 13
        face.fontColor = .white
        face.verticalAlignmentMode = .center
        face.position = CGPoint(x: 0, y: -3)
        preview.addChild(face)
        addEditorParticleEffect(customization.particleEffect, accent: skin.accent, to: preview, now: now)
        screen.addChild(preview)

        let summary = SKLabelNode(text: "\(customization.lid) · \(customization.body) · \(customization.particleEffect)")
        summary.fontName = "AvenirNext-DemiBold"
        summary.fontSize = 12
        summary.fontColor = NSColor.white.withAlphaComponent(0.68)
        summary.position = CGPoint(x: previewFrame.midX, y: previewFrame.minY + 54)
        screen.addChild(summary)

        let applied = SKLabelNode(text: "IM SPIEL AUSGERÜSTET")
        applied.fontName = "AvenirNext-Heavy"
        applied.fontSize = 12
        applied.fontColor = .systemCyan
        applied.position = CGPoint(x: previewFrame.midX, y: previewFrame.minY + 28)
        screen.addChild(applied)

        let labelWidth: CGFloat = 124
        let optionGap: CGFloat = 10
        let optionCount: CGFloat = 4
        let optionWidth = floor((editorFrame.width - labelWidth - optionGap * (optionCount - 1) - 24) / optionCount)
        let optionHeight: CGFloat = 36
        let rowGap: CGFloat = 47
        let top = editorFrame.maxY - 48
        let optionStartX = editorFrame.minX + labelWidth + 12
        for (index, part) in EditorPart.allCases.enumerated() {
            let rowY = top - CGFloat(index) * rowGap
            let partLabel = SKLabelNode(text: part.rawValue)
            partLabel.fontName = "AvenirNext-DemiBold"
            partLabel.fontSize = part.rawValue.count > 13 ? 11 : 13
            partLabel.fontColor = NSColor.white.withAlphaComponent(0.62)
            partLabel.horizontalAlignmentMode = .right
            partLabel.verticalAlignmentMode = .center
            partLabel.position = CGPoint(x: editorFrame.minX + labelWidth - 12, y: rowY)
            screen.addChild(partLabel)

            let options = editorTemplates(for: part)
            let current = editorValue(for: part, customization: customization)
            for (optionIndex, option) in options.prefix(4).enumerated() {
                let optionFrame = CGRect(
                    x: optionStartX + CGFloat(optionIndex) * (optionWidth + optionGap),
                    y: rowY - optionHeight / 2,
                    width: optionWidth,
                    height: optionHeight
                )
                editorOptionFrames[editorKey(part: part, option: option)] = optionFrame
                let selected = current == option
                drawMenuButton(text: option.uppercased(), frame: optionFrame, fill: selected ? .systemCyan : NSColor(calibratedWhite: 0.12, alpha: 1), textColor: selected ? .black : .white, on: screen)
            }
        }
        addChild(screen)
    }

    private func editorTemplates(for part: EditorPart) -> [String] {
        switch part {
        case .lid: return SkinEditorTemplates.lids
        case .body: return SkinEditorTemplates.bodies
        case .wheels: return SkinEditorTemplates.wheels
        case .sticker: return SkinEditorTemplates.stickers
        case .glowEffect: return SkinEditorTemplates.glowEffects
        case .particleEffect: return SkinEditorTemplates.particleEffects
        }
    }

    private func editorValue(for part: EditorPart, customization: SkinEditorCustomization) -> String {
        switch part {
        case .lid: return customization.lid
        case .body: return customization.body
        case .wheels: return customization.wheels
        case .sticker: return customization.sticker
        case .glowEffect: return customization.glowEffect
        case .particleEffect: return customization.particleEffect
        }
    }

    private func editedSkin(from base: TrashSkin, customization: SkinEditorCustomization) -> TrashSkin {
        let bodyColor = editorBodyColor(customization.body, fallback: base.bodyColor)
        let lidColor = editorLidColor(customization.lid, fallback: base.lidColor)
        let accent = editorAccentColor(customization.glowEffect, fallback: base.accent)
        return TrashSkin(
            id: base.id,
            name: base.name,
            rarity: base.rarity,
            coinPrice: base.coinPrice,
            requiresPremium: base.requiresPremium,
            description: base.description,
            bodyColor: bodyColor,
            lidColor: lidColor,
            handleColor: editorWheelColor(customization.wheels, fallback: base.handleColor),
            stripeColor: accent.withAlphaComponent(0.64),
            face: editorFace(customization),
            accent: accent
        )
    }

    private func editorBodyColor(_ value: String, fallback: NSColor) -> NSColor {
        switch value {
        case "Standard": return fallback
        case "Recycling": return NSColor(hex: "#168AAD")
        case "Rost": return NSColor(hex: "#8D5524")
        case "Holz": return NSColor(hex: "#8B5E34")
        case "Papier": return NSColor(hex: "#D8C99B")
        case "Kristall": return NSColor(hex: "#B8F2E6")
        case "Galaxie": return NSColor(hex: "#3A0CA3")
        default: return fallback
        }
    }

    private func editorLidColor(_ value: String, fallback: NSColor) -> NSColor {
        switch value {
        case "Metall": return NSColor(hex: "#ADB5BD")
        case "Holz": return NSColor(hex: "#6B4423")
        case "Gold": return NSColor(hex: "#FFD166")
        case "Lava": return NSColor(hex: "#E85D04")
        case "Eis": return NSColor(hex: "#48CAE4")
        case "Diamant": return NSColor(hex: "#64DFDF")
        default: return fallback
        }
    }

    private func editorWheelColor(_ value: String, fallback: NSColor) -> NSColor {
        switch value {
        case "Gummi": return NSColor(hex: "#212529")
        case "Metall": return NSColor(hex: "#6C757D")
        case "Gold": return NSColor(hex: "#FFB703")
        case "Eis": return NSColor(hex: "#90E0EF")
        case "Feuer": return NSColor(hex: "#DC2F02")
        default: return fallback
        }
    }

    private func editorAccentColor(_ value: String, fallback: NSColor) -> NSColor {
        switch value {
        case "Feuer": return NSColor(hex: "#FF5400")
        case "Gift": return NSColor(hex: "#70E000")
        case "Eis": return NSColor(hex: "#48CAE4")
        case "Neon": return NSColor(hex: "#00F5D4")
        case "Kosmisch": return NSColor(hex: "#C77DFF")
        default: return fallback
        }
    }

    private func editorFace(_ customization: SkinEditorCustomization) -> String {
        if customization.sticker == "Recycling" { return "♻" }
        if customization.sticker == "Biohazard" { return "BIO" }
        if customization.sticker == "Flammen" { return "FIR" }
        if customization.sticker == "Totenkopf" { return "SKL" }
        return ":)"
    }

    private func editorKey(part: EditorPart, option: String) -> String {
        "\(part.rawValue)|\(option)"
    }

    private func applyEditorOption(_ key: String) {
        let pieces = key.split(separator: "|", maxSplits: 1).map(String.init)
        guard pieces.count == 2, let part = EditorPart(rawValue: pieces[0]) else { return }
        let option = pieces[1]
        switch part {
        case .lid: model?.profile.editorCustomization.lid = option
        case .body: model?.profile.editorCustomization.body = option
        case .wheels: model?.profile.editorCustomization.wheels = option
        case .sticker: model?.profile.editorCustomization.sticker = option
        case .glowEffect: model?.profile.editorCustomization.glowEffect = option
        case .particleEffect: model?.profile.editorCustomization.particleEffect = option
        }
        playerNodes[localPlayerID]?.removeFromParent()
        playerNodes[localPlayerID] = nil
    }

    private func drawSettingsScreen(now: TimeInterval) {
        let screen = drawSecondaryScreenBase(title: "Einstellungen", subtitle: "Server und Trainingsmodus bleiben getrennt vom Fortschritt", now: now)
        let rows = [
            "Status: \(statusText)",
            "Bot-Spiel: Training, 0 Coins, kein Fortschritt",
            "Online-Match: Coins nach Match und Eliminierungen"
        ]
        for (index, row) in rows.enumerated() {
            let label = SKLabelNode(text: row)
            label.fontName = "AvenirNext-DemiBold"
            label.fontSize = 18
            label.fontColor = .white
            label.position = CGPoint(x: frame.midX, y: frame.midY + 44 - CGFloat(index) * 42)
            screen.addChild(label)
        }
        addChild(screen)
    }

    private func drawStartScreen(now: TimeInterval) {
        childNode(withName: "startScreen")?.removeFromParent()
        childNode(withName: "introScreen")?.removeFromParent()
        childNode(withName: "skinSelectionScreen")?.removeFromParent()
        childNode(withName: "secondaryMenuScreen")?.removeFromParent()
        removeGameplayNodesForMenu()

        let screen = SKNode()
        screen.name = "startScreen"
        screen.zPosition = 200
        if let startPageRevealStart {
            let progress = CGFloat((now - startPageRevealStart) / 0.7)
            let eased = smoothstep(progress)
            screen.alpha = eased
            screen.position = CGPoint(x: 0, y: -18 * (1 - eased))
            if progress >= 1 {
                self.startPageRevealStart = nil
            }
        }

        drawFancyMenuBackground(on: screen, now: now, intensity: 0.95)

        let title = SKLabelNode(text: "Trash Battle Royale")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = 40
        title.fontColor = .white
        title.position = CGPoint(x: frame.midX, y: frame.height - 66)
        let titleGlow = SKLabelNode(text: title.text)
        titleGlow.fontName = title.fontName
        titleGlow.fontSize = title.fontSize
        titleGlow.fontColor = NSColor.systemGreen.withAlphaComponent(0.22)
        titleGlow.position = CGPoint(x: title.position.x + 3, y: title.position.y - 3)
        screen.addChild(titleGlow)
        screen.addChild(title)

        drawAccountBar(on: screen)
        drawMainMenuRail(on: screen)

        let subtitle = SKLabelNode(text: "Wähle eine Map")
        subtitle.fontName = "AvenirNext-DemiBold"
        subtitle.fontSize = 20
        subtitle.fontColor = NSColor.white.withAlphaComponent(0.70)
        subtitle.position = CGPoint(x: frame.midX, y: frame.height - 104)
        screen.addChild(subtitle)

        drawSelectedSkinPreview(now: now, on: screen)
        skinPageButtonFrame = .zero

        mapButtonFrames.removeAll()
        let spacing: CGFloat = 14
        let availableMapWidth = max(640, frame.width - 390)
        let cardWidth = min(180, max(130, (availableMapWidth - CGFloat(max(0, battleMaps.count - 1)) * spacing) / CGFloat(battleMaps.count)))
        let cardHeight: CGFloat = 250
        let totalWidth = CGFloat(battleMaps.count) * cardWidth + CGFloat(battleMaps.count - 1) * spacing
        let contentMidX = frame.midX + 82
        let startX = contentMidX - totalWidth / 2 + cardWidth / 2
        let centerY = frame.midY - 2

        for (index, map) in battleMaps.enumerated() {
            let center = CGPoint(x: startX + CGFloat(index) * (cardWidth + spacing), y: centerY)
            let rect = CGRect(x: center.x - cardWidth / 2, y: center.y - cardHeight / 2, width: cardWidth, height: cardHeight)
            mapButtonFrames[index] = rect
            drawMapCard(map, index: index, rect: rect, on: screen)
        }

        let buttonY: CGFloat = 52
        offlineStartFrame = CGRect(x: contentMidX - 330, y: buttonY, width: 210, height: 54)
        connectServerFrame = CGRect(x: contentMidX - 105, y: buttonY, width: 210, height: 54)
        onlineStartFrame = CGRect(x: contentMidX + 120, y: buttonY, width: 210, height: 54)
        leaveWorldFrame = .zero
        drawMenuButton(text: "ONLINE", frame: offlineStartFrame, fill: .systemGreen, textColor: .black, on: screen)
        drawMenuButton(text: "SERVER", frame: connectServerFrame, fill: NSColor(calibratedWhite: 0.14, alpha: 1), textColor: .white, on: screen)
        drawMenuButton(text: "SPIELEN", frame: onlineStartFrame, fill: NSColor(calibratedWhite: 0.14, alpha: 1), textColor: .white, on: screen)

        let trainingWarning = SKLabelNode(text: "Übungsmodus - Keine Coins und keine Online-Siege")
        trainingWarning.fontName = "AvenirNext-DemiBold"
        trainingWarning.fontSize = 12
        trainingWarning.fontColor = NSColor.white.withAlphaComponent(0.58)
        trainingWarning.position = CGPoint(x: offlineStartFrame.midX, y: buttonY - 20)
        screen.addChild(trainingWarning)

        let status = SKLabelNode(text: statusText)
        status.fontName = "AvenirNext-Medium"
        status.fontSize = 13
        status.fontColor = NSColor.white.withAlphaComponent(0.62)
        status.position = CGPoint(x: contentMidX, y: buttonY + 68)
        screen.addChild(status)

        addChild(screen)
    }

    private func drawSkinSelectionScreen(now: TimeInterval) {
        childNode(withName: "skinSelectionScreen")?.removeFromParent()
        childNode(withName: "startScreen")?.removeFromParent()
        childNode(withName: "secondaryMenuScreen")?.removeFromParent()
        removeGameplayNodesForMenu()

        let screen = SKNode()
        screen.name = "skinSelectionScreen"
        screen.zPosition = 210
        if let startPageRevealStart {
            let progress = CGFloat((now - startPageRevealStart) / 0.55)
            let eased = smoothstep(progress)
            screen.alpha = eased
            screen.position = CGPoint(x: 0, y: -14 * (1 - eased))
            if progress >= 1 {
                self.startPageRevealStart = nil
            }
        }

        drawFancyMenuBackground(on: screen, now: now, intensity: 0.92)
        drawAccountBar(on: screen)

        let title = SKLabelNode(text: "Skin-Shop")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = 42
        title.fontColor = .white
        title.position = CGPoint(x: frame.midX, y: frame.height - 92)
        let titleGlow = SKLabelNode(text: title.text)
        titleGlow.fontName = title.fontName
        titleGlow.fontSize = title.fontSize
        titleGlow.fontColor = NSColor.systemCyan.withAlphaComponent(0.22)
        titleGlow.position = CGPoint(x: title.position.x + 3, y: title.position.y - 3)
        screen.addChild(titleGlow)
        screen.addChild(title)

        let subtitle = SKLabelNode(text: "Alle Skins sind kosmetisch. Premium gibt Zugriff, aber keine Spielvorteile.")
        subtitle.fontName = "AvenirNext-DemiBold"
        subtitle.fontSize = 16
        subtitle.fontColor = NSColor.white.withAlphaComponent(0.66)
        subtitle.position = CGPoint(x: frame.midX, y: frame.height - 126)
        screen.addChild(subtitle)

        let contentFrame = CGRect(x: 34, y: 72, width: frame.width - 68, height: frame.height - 220)
        drawSkinCategories(in: CGRect(x: contentFrame.minX, y: contentFrame.minY, width: 160, height: contentFrame.height), on: screen)

        let listFrame = CGRect(x: contentFrame.minX + 180, y: contentFrame.minY, width: 330, height: contentFrame.height)
        drawSkinList(in: listFrame, now: now, on: screen)

        let previewFrame = CGRect(x: listFrame.maxX + 24, y: contentFrame.minY, width: contentFrame.maxX - listFrame.maxX - 24, height: contentFrame.height)
        drawSkinShopPreview(in: previewFrame, now: now, on: screen)

        addChild(screen)
    }

    private func drawSkinCategories(in rect: CGRect, on screen: SKNode) {
        skinCategoryFrames.removeAll()
        let panel = SKShapeNode(rectOf: rect.size, cornerRadius: 8)
        panel.position = CGPoint(x: rect.midX, y: rect.midY)
        panel.fillColor = NSColor(calibratedWhite: 0.055, alpha: 0.98)
        panel.strokeColor = NSColor.white.withAlphaComponent(0.16)
        panel.lineWidth = 1.2
        screen.addChild(panel)

        for (index, rarity) in SkinRarity.allCases.enumerated() {
            let itemFrame = CGRect(x: rect.minX + 12, y: rect.maxY - 56 - CGFloat(index) * 54, width: rect.width - 24, height: 40)
            skinCategoryFrames[rarity] = itemFrame
            let selected = rarity == selectedSkinCategory
            drawMenuButton(text: rarity.rawValue.uppercased(), frame: itemFrame, fill: selected ? rarityColor(rarity) : NSColor(calibratedWhite: 0.11, alpha: 1), textColor: selected ? .black : .white, on: screen)
        }
    }

    private func drawSkinList(in rect: CGRect, now: TimeInterval, on screen: SKNode) {
        skinOptionFrames.removeAll()
        let panel = SKShapeNode(rectOf: rect.size, cornerRadius: 8)
        panel.position = CGPoint(x: rect.midX, y: rect.midY)
        panel.fillColor = NSColor(calibratedWhite: 0.07, alpha: 0.96)
        panel.strokeColor = NSColor.white.withAlphaComponent(0.14)
        panel.lineWidth = 1.2
        screen.addChild(panel)

        let skins = trashSkins.enumerated().filter { $0.element.rarity == selectedSkinCategory }
        let itemHeight: CGFloat = 58
        for (visibleIndex, entry) in skins.prefix(7).enumerated() {
            let index = entry.offset
            let skin = entry.element
            let itemFrame = CGRect(x: rect.minX + 12, y: rect.maxY - 72 - CGFloat(visibleIndex) * (itemHeight + 10), width: rect.width - 24, height: itemHeight)
            skinOptionFrames[index] = itemFrame
            drawSkinRow(skin, index: index, frame: itemFrame, now: now, on: screen)
        }
    }

    private func drawSkinRow(_ skin: TrashSkin, index: Int, frame: CGRect, now: TimeInterval, on screen: SKNode) {
        let selected = index == selectedSkinIndex
        let unlocked = model?.profile.skinInventory.isUnlocked(skin.id) ?? false
        let passAvailable = model?.profile.premium.unlocks(skin.rarity) ?? false
        let card = SKShapeNode(rectOf: frame.size, cornerRadius: 8)
        card.position = CGPoint(x: frame.midX, y: frame.midY)
        card.fillColor = selected ? skin.accent.withAlphaComponent(0.22) : NSColor(calibratedWhite: 0.10, alpha: 1)
        card.strokeColor = selected ? skin.accent : NSColor.white.withAlphaComponent(0.22)
        card.lineWidth = selected ? 3 : 1.2
        screen.addChild(card)

        let preview = SKNode()
        preview.position = CGPoint(x: frame.minX + 32, y: frame.midY - 2)
        preview.setScale(0.62)
        preview.zRotation = selected ? sin(now * 3.4) * 0.035 : 0
        addTrashSkinPreview(skin, to: preview)
        screen.addChild(preview)

        let name = SKLabelNode(text: skin.name)
        name.fontName = "AvenirNext-DemiBold"
        name.fontSize = 15
        name.fontColor = .white
        name.horizontalAlignmentMode = .left
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: frame.minX + 68, y: frame.midY + 10)
        screen.addChild(name)

        let stateText: String
        if unlocked {
            stateText = skin.id == model?.profile.selectedCosmeticSkinID ? "AUSGERÜSTET" : "FREIGESCHALTET"
        } else if passAvailable {
            stateText = "IM TRASH PASS"
        } else {
            stateText = "\(formatCoins(skin.coinPrice)) COINS"
        }
        let state = SKLabelNode(text: stateText)
        state.fontName = "AvenirNext-DemiBold"
        state.fontSize = 11
        state.fontColor = selected ? skin.accent : NSColor.white.withAlphaComponent(0.56)
        state.horizontalAlignmentMode = .left
        state.verticalAlignmentMode = .center
        state.position = CGPoint(x: frame.minX + 68, y: frame.midY - 12)
        screen.addChild(state)
    }

    private func drawSkinShopPreview(in rect: CGRect, now: TimeInterval, on screen: SKNode) {
        let skin = trashSkins[max(0, min(selectedSkinIndex, trashSkins.count - 1))]
        let unlocked = model?.profile.skinInventory.isUnlocked(skin.id) ?? false
        let premiumActive = model?.profile.premium.isActive ?? false
        let passAvailable = model?.profile.premium.unlocks(skin.rarity) ?? false
        let available = unlocked || passAvailable
        let equipped = skin.id == model?.profile.selectedCosmeticSkinID

        let panel = SKShapeNode(rectOf: rect.size, cornerRadius: 8)
        panel.position = CGPoint(x: rect.midX, y: rect.midY)
        panel.fillColor = NSColor(calibratedWhite: 0.065, alpha: 0.98)
        panel.strokeColor = skin.accent.withAlphaComponent(0.46)
        panel.lineWidth = 1.8
        screen.addChild(panel)

        let preview = SKNode()
        preview.position = CGPoint(x: rect.midX, y: rect.midY + 72 + sin(now * 2.2) * 8)
        preview.setScale(2.45)
        preview.zRotation = sin(now * 1.5) * 0.16
        addTrashSkinPreview(skin, to: preview)
        screen.addChild(preview)

        let name = SKLabelNode(text: skin.name)
        name.fontName = "AvenirNext-Heavy"
        name.fontSize = 30
        name.fontColor = .white
        name.position = CGPoint(x: rect.midX, y: rect.minY + 150)
        screen.addChild(name)

        let meta = SKLabelNode(text: "\(skin.rarity.rawValue) · \(skin.coinPrice == 0 ? "Kostenlos" : "\(formatCoins(skin.coinPrice)) Coins")")
        meta.fontName = "AvenirNext-DemiBold"
        meta.fontSize = 16
        meta.fontColor = rarityColor(skin.rarity)
        meta.position = CGPoint(x: rect.midX, y: rect.minY + 122)
        screen.addChild(meta)

        let description = SKLabelNode(text: skin.description)
        description.fontName = "AvenirNext-Medium"
        description.fontSize = 12
        description.fontColor = NSColor.white.withAlphaComponent(0.58)
        description.position = CGPoint(x: rect.midX, y: rect.minY + 102)
        screen.addChild(description)

        let status: String
        if equipped {
            status = "Ausgerüstet"
        } else if unlocked {
            status = "Freigeschaltet"
        } else if passAvailable {
            status = "Im Trash Pass enthalten"
        } else {
            status = "Bereit zum Freischalten"
        }
        let statusLabel = SKLabelNode(text: status)
        statusLabel.fontName = "AvenirNext-DemiBold"
        statusLabel.fontSize = 14
        statusLabel.fontColor = NSColor.white.withAlphaComponent(0.64)
        statusLabel.position = CGPoint(x: rect.midX, y: rect.minY + 78)
        screen.addChild(statusLabel)

        unlockSkinFrame = CGRect(x: rect.minX + 26, y: rect.minY + 24, width: 150, height: 46)
        equipSkinFrame = CGRect(x: rect.midX - 75, y: rect.minY + 24, width: 150, height: 46)
        openEditorFrame = CGRect(x: rect.maxX - 176, y: rect.minY + 24, width: 150, height: 46)

        let unlockText = unlocked ? "FREI" : "FREISCHALTEN"
        let canUnlock = !unlocked && (model?.profile.wallet.balance ?? 0) >= skin.coinPrice
        drawMenuButton(text: unlockText, frame: unlockSkinFrame, fill: canUnlock ? .systemGreen : NSColor(calibratedWhite: 0.16, alpha: 1), textColor: canUnlock ? .black : .white, on: screen)
        drawMenuButton(text: equipped ? "AKTIV" : "AUSRÜSTEN", frame: equipSkinFrame, fill: available && !equipped ? skin.accent : NSColor(calibratedWhite: 0.16, alpha: 1), textColor: available && !equipped ? .black : .white, on: screen)
        drawMenuButton(text: "EDITOR", frame: openEditorFrame, fill: premiumActive ? .systemCyan : NSColor(calibratedWhite: 0.16, alpha: 1), textColor: premiumActive ? .black : .white, on: screen)
    }

    private func premiumRequirementText(for rarity: SkinRarity) -> String {
        switch rarity {
        case .free:
            return ""
        case .common, .rare:
            return "Premium"
        case .epic:
            return "Epic 2,99 €/Monat"
        case .legendary:
            return "Legendary 3,99 €/Monat"
        case .mythic:
            return "Mythic 4,99 €/Monat"
        }
    }

    private func rarityColor(_ rarity: SkinRarity) -> NSColor {
        switch rarity {
        case .free: return .systemGreen
        case .common: return NSColor(calibratedWhite: 0.78, alpha: 1)
        case .rare: return .systemBlue
        case .epic: return .systemPurple
        case .legendary: return .systemOrange
        case .mythic: return .systemPink
        }
    }

    private func drawSelectedSkinPreview(now: TimeInterval, on screen: SKNode) {
        let skin = currentEquippedSkin()
        let bounce = abs(sin(now * 2.8))
        let baseY = frame.height - 188
        let y = baseY + CGFloat(bounce) * 13

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 58 - CGFloat(bounce) * 10, height: 10 - CGFloat(bounce) * 3))
        shadow.position = CGPoint(x: frame.midX, y: baseY - 34)
        shadow.fillColor = NSColor.black.withAlphaComponent(0.44 - CGFloat(bounce) * 0.16)
        shadow.strokeColor = .clear
        screen.addChild(shadow)

        let preview = SKNode()
        preview.position = CGPoint(x: frame.midX, y: y)
        preview.setScale(1.24)
        preview.zRotation = sin(now * 3.4) * 0.035
        addTrashSkinPreview(skin, to: preview)

        let face = SKLabelNode(text: skin.face)
        face.fontName = "AvenirNext-Heavy"
        face.fontSize = skin.face.count > 2 ? 8 : 13
        face.fontColor = .white
        face.verticalAlignmentMode = .center
        face.position = CGPoint(x: 0, y: -3)
        preview.addChild(face)

        screen.addChild(preview)

        let skinName = SKLabelNode(text: "Aktueller Skin: \(skin.name)")
        skinName.fontName = "AvenirNext-DemiBold"
        skinName.fontSize = 13
        skinName.fontColor = skin.accent
        skinName.position = CGPoint(x: frame.midX, y: baseY - 60)
        screen.addChild(skinName)
    }

    private func currentEquippedSkin() -> TrashSkin {
        let defaultSkin = trashSkins.first(where: { $0.id == SkinCatalog.defaultSkinID }) ?? trashSkins[0]
        guard
            let selectedID = model?.profile.selectedCosmeticSkinID,
            let equipped = trashSkins.first(where: { $0.id == selectedID }),
            model?.isSkinAvailable(equipped.id) == true
        else {
            return defaultSkin
        }

        if let customization = model?.profile.editorCustomization, model?.profile.premium.isActive == true {
            return editedSkin(from: equipped, customization: customization)
        }
        return equipped
    }

    private func drawMenuButton(text: String, frame: CGRect, fill: NSColor, textColor: NSColor, on parent: SKNode, nodeName: String? = nil) {
        let glow = SKShapeNode(rectOf: CGSize(width: frame.width + 8, height: frame.height + 8), cornerRadius: 10)
        glow.position = CGPoint(x: frame.midX, y: frame.midY)
        glow.fillColor = fill.withAlphaComponent(0.18)
        glow.strokeColor = .clear
        glow.alpha = 0.9
        parent.addChild(glow)

        let button = SKShapeNode(rectOf: frame.size, cornerRadius: 8)
        button.name = nodeName
        button.position = CGPoint(x: frame.midX, y: frame.midY)
        button.fillColor = fill
        button.strokeColor = NSColor.white.withAlphaComponent(0.72)
        button.lineWidth = 1.8
        parent.addChild(button)

        let shine = SKShapeNode(rectOf: CGSize(width: frame.width - 10, height: max(2, frame.height * 0.30)), cornerRadius: 6)
        shine.position = CGPoint(x: frame.midX, y: frame.maxY - frame.height * 0.22)
        shine.fillColor = NSColor.white.withAlphaComponent(textColor == .black ? 0.18 : 0.10)
        shine.strokeColor = .clear
        parent.addChild(shine)

        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Heavy"
        label.name = nodeName
        label.fontSize = fittedButtonFontSize(for: text, in: frame)
        label.fontColor = textColor
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: frame.midX, y: frame.midY)
        parent.addChild(label)
    }

    private func fittedButtonFontSize(for text: String, in frame: CGRect) -> CGFloat {
        let availableWidth = max(24, frame.width - 18)
        let estimatedWidthAt16 = CGFloat(text.count) * 9.2
        if estimatedWidthAt16 <= availableWidth {
            return 16
        }
        return max(10, min(16, floor(16 * availableWidth / estimatedWidthAt16)))
    }

    private func formatCoins(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func formatDuration(_ value: TimeInterval) -> String {
        let seconds = max(0, Int(value.rounded()))
        return "\(seconds / 60):" + String(format: "%02d", seconds % 60)
    }

    private func buyCoinPackage(at index: Int) {
        model?.purchaseCoinPackage(at: index)
    }

    private func drawFancyMenuBackground(on screen: SKNode, now: TimeInterval, intensity: CGFloat) {
        let background = SKShapeNode(rectOf: frame.size)
        background.position = CGPoint(x: frame.midX, y: frame.midY)
        background.fillColor = NSColor(calibratedRed: 0.006, green: 0.010, blue: 0.014, alpha: 1)
        background.strokeColor = .clear
        screen.addChild(background)

        let cyanPanel = SKShapeNode(rectOf: CGSize(width: frame.width * 0.72, height: frame.height * 0.20), cornerRadius: 0)
        cyanPanel.position = CGPoint(x: frame.midX + sin(now * 0.24) * 22, y: frame.height * 0.76)
        cyanPanel.zRotation = -0.10
        cyanPanel.fillColor = NSColor.systemCyan.withAlphaComponent(0.055 * intensity)
        cyanPanel.strokeColor = .clear
        screen.addChild(cyanPanel)

        let greenPanel = SKShapeNode(rectOf: CGSize(width: frame.width * 0.54, height: frame.height * 0.18), cornerRadius: 0)
        greenPanel.position = CGPoint(x: frame.width * 0.23, y: frame.height * 0.24 + cos(now * 0.20) * 18)
        greenPanel.zRotation = 0.14
        greenPanel.fillColor = NSColor.systemGreen.withAlphaComponent(0.045 * intensity)
        greenPanel.strokeColor = .clear
        screen.addChild(greenPanel)

        let hotPanel = SKShapeNode(rectOf: CGSize(width: frame.width * 0.42, height: frame.height * 0.16), cornerRadius: 0)
        hotPanel.position = CGPoint(x: frame.width * 0.82, y: frame.height * 0.34)
        hotPanel.zRotation = -0.18
        hotPanel.fillColor = NSColor.systemPink.withAlphaComponent(0.038 * intensity)
        hotPanel.strokeColor = .clear
        screen.addChild(hotPanel)

        for index in 0..<9 {
            let y = frame.height * (0.16 + CGFloat(index) * 0.085)
            let line = SKShapeNode(rectOf: CGSize(width: frame.width * 1.15, height: 1.2), cornerRadius: 0)
            line.position = CGPoint(x: frame.midX, y: y + sin(now * 0.35 + Double(index)) * 4)
            line.zRotation = -0.05
            line.fillColor = (index % 2 == 0 ? NSColor.systemCyan : NSColor.systemGreen).withAlphaComponent(0.045 * intensity)
            line.strokeColor = .clear
            screen.addChild(line)
        }

        drawMenuDots(on: screen, now: now)

        let vignetteTop = SKShapeNode(rectOf: CGSize(width: frame.width, height: 160))
        vignetteTop.position = CGPoint(x: frame.midX, y: frame.height - 80)
        vignetteTop.fillColor = NSColor.black.withAlphaComponent(0.34)
        vignetteTop.strokeColor = .clear
        screen.addChild(vignetteTop)

        let vignetteBottom = SKShapeNode(rectOf: CGSize(width: frame.width, height: 160))
        vignetteBottom.position = CGPoint(x: frame.midX, y: 80)
        vignetteBottom.fillColor = NSColor.black.withAlphaComponent(0.42)
        vignetteBottom.strokeColor = .clear
        screen.addChild(vignetteBottom)
    }

    private func drawMenuDots(on screen: SKNode, now: TimeInterval) {
        let spacing: CGFloat = 90
        var x: CGFloat = 45
        while x < frame.width {
            var y: CGFloat = 38
            while y < frame.height {
                let pulse = 0.65 + 0.35 * CGFloat(sin(now * 1.6 + Double(x + y) * 0.016))
                let dot = SKShapeNode(circleOfRadius: 1.6 + pulse * 1.4)
                dot.position = CGPoint(x: x + sin(now + Double(y) * 0.01) * 5, y: y)
                let color = Int((x + y) / spacing).isMultiple(of: 3) ? NSColor.systemCyan : NSColor.white
                dot.fillColor = color.withAlphaComponent(0.15 + 0.16 * pulse)
                dot.strokeColor = .clear
                screen.addChild(dot)
                y += spacing
            }
            x += spacing
        }
    }

    private func drawMapCard(_ map: BattleMap, index: Int, rect: CGRect, on screen: SKNode) {
        let selected = index == selectedMapIndex
        let glow = SKShapeNode(rectOf: CGSize(width: rect.width + 12, height: rect.height + 12), cornerRadius: 12)
        glow.position = CGPoint(x: rect.midX, y: rect.midY)
        glow.fillColor = (selected ? NSColor.systemCyan : NSColor.systemGreen).withAlphaComponent(selected ? 0.16 : 0.05)
        glow.strokeColor = .clear
        screen.addChild(glow)

        let card = SKShapeNode(rectOf: rect.size, cornerRadius: 8)
        card.position = CGPoint(x: rect.midX, y: rect.midY)
        card.fillColor = selected ? NSColor(calibratedRed: 0.035, green: 0.12, blue: 0.14, alpha: 1) : NSColor(calibratedRed: 0.045, green: 0.050, blue: 0.058, alpha: 1)
        card.strokeColor = selected ? NSColor.systemCyan : NSColor.white.withAlphaComponent(0.25)
        card.lineWidth = selected ? 4 : 1.5
        screen.addChild(card)

        let topStripe = SKShapeNode(rectOf: CGSize(width: rect.width - 18, height: 5), cornerRadius: 3)
        topStripe.position = CGPoint(x: rect.midX, y: rect.maxY - 13)
        topStripe.fillColor = selected ? .systemCyan : NSColor.white.withAlphaComponent(0.18)
        topStripe.strokeColor = .clear
        screen.addChild(topStripe)

        let preview = CGRect(x: rect.minX + 14, y: rect.maxY - 158, width: rect.width - 28, height: 126)
        let previewBox = SKShapeNode(rectOf: preview.size, cornerRadius: 0)
        previewBox.position = CGPoint(x: preview.midX, y: preview.midY)
        previewBox.fillColor = NSColor.black.withAlphaComponent(0.82)
        previewBox.strokeColor = selected ? NSColor.systemCyan.withAlphaComponent(0.70) : NSColor.white.withAlphaComponent(0.30)
        previewBox.lineWidth = 1
        screen.addChild(previewBox)

        let previewAreas = map.areas
        if let bounds = mapBounds(for: previewAreas) {
            let contentFrame = preview.insetBy(dx: 5, dy: 5)
            let scale = min(contentFrame.width / bounds.width, contentFrame.height / bounds.height)

            func previewPoint(_ point: Vector2) -> CGPoint {
                CGPoint(
                    x: contentFrame.midX + (point.x - bounds.midX) * scale,
                    y: contentFrame.midY + (point.y - bounds.midY) * scale
                )
            }

            for area in previewAreas {
                let areaNode = SKShapeNode(
                    rectOf: CGSize(width: max(2, area.width * scale), height: max(2, area.height * scale)),
                    cornerRadius: 0
                )
                areaNode.position = previewPoint(Vector2(x: area.midX, y: area.midY))
                areaNode.fillColor = NSColor(calibratedWhite: 0.20, alpha: 1)
                areaNode.strokeColor = .clear
                screen.addChild(areaNode)
            }

            for segment in boundarySegments(for: previewAreas) {
                let isHorizontal = abs(segment.start.y - segment.end.y) < 0.001
                let length = CGFloat(segment.start.distance(to: segment.end)) * scale + 2
                let edge = SKShapeNode(
                    rectOf: isHorizontal
                        ? CGSize(width: length, height: 2.5)
                        : CGSize(width: 2.5, height: length),
                    cornerRadius: 0
                )
                let center = Vector2(
                    x: (segment.start.x + segment.end.x) / 2,
                    y: (segment.start.y + segment.end.y) / 2
                )
                edge.position = previewPoint(center)
                edge.fillColor = NSColor.systemCyan
                edge.strokeColor = .clear
                edge.glowWidth = selected ? 2.5 : 1.4
                screen.addChild(edge)
            }
        }

        let playerDot = SKShapeNode(circleOfRadius: 5)
        playerDot.position = CGPoint(x: preview.midX, y: preview.midY)
        playerDot.fillColor = NSColor.systemCyan
        playerDot.strokeColor = .white
        playerDot.lineWidth = 1
        screen.addChild(playerDot)

        let name = SKLabelNode(text: map.name)
        name.fontName = "AvenirNext-Heavy"
        name.fontSize = 16
        name.fontColor = .white
        name.position = CGPoint(x: rect.midX, y: rect.minY + 70)
        screen.addChild(name)

        let difficulty = SKLabelNode(text: map.difficulty)
        difficulty.fontName = "AvenirNext-DemiBold"
        difficulty.fontSize = 13
        difficulty.fontColor = selected ? NSColor.systemCyan : NSColor.white.withAlphaComponent(0.70)
        difficulty.position = CGPoint(x: rect.midX, y: rect.minY + 45)
        screen.addChild(difficulty)

        let description = SKLabelNode(text: map.description)
        description.fontName = "AvenirNext-Medium"
        description.fontSize = 11
        description.fontColor = NSColor.white.withAlphaComponent(0.56)
        description.position = CGPoint(x: rect.midX, y: rect.minY + 24)
        screen.addChild(description)
    }

    private func mapBounds(for areas: [CGRect]) -> CGRect? {
        guard var bounds = areas.first else { return nil }
        for area in areas.dropFirst() {
            bounds = bounds.union(area)
        }
        return bounds
    }

    private func removeGameplayNodesForMenu() {
        for name in ["demo", "placeholder", "dottedBackground", "arena", "hud", "deathOverlay", "skinControls"] {
            childNode(withName: name)?.removeFromParent()
        }
        accountCoinsFrame = .zero
        skinButtonFrame = .zero
        premiumActionFrame = .zero
        premiumManageFrame = .zero
        premiumRestoreFrame = .zero
        skinOptionFrames.removeAll()
        skinCategoryFrames.removeAll()
        menuItemFrames.removeAll()
        skinMenuOpen = false
        arenaAreaNodes.removeAll()
        arenaEdgeNodes.removeAll()
        dottedBackgroundNodes.removeAll()
        dottedGridBounds = nil
        hudLabel = nil
        hudStateLabel = nil
        for node in playerNodes.values {
            node.removeFromParent()
        }
        playerNodes.removeAll()
        for node in pelletNodes.values {
            node.removeFromParent()
        }
        pelletNodes.removeAll()
    }

    private func updateLocalWorld(currentTime: TimeInterval) {
        let dt = min(1 / 30, max(1 / 120, currentTime - (lastUpdateTime ?? currentTime)))
        lastUpdateTime = currentTime
        updateBoost(currentTime: currentTime)
        updatePellets(deltaTime: dt)

        if !isGameOver, var local = localWorld.players[localPlayerID] {
            let direction = movementDirection()
            let speed = isBoostActive(currentTime) ? baseMoveSpeed * boostMultiplier : baseMoveSpeed
            local.maxSpeed = speed
            local.velocity = direction.length > 0 ? direction * speed : local.velocity * max(0, 1 - 9 * dt)
            var nextPosition = clampInsideArena(local.position + local.velocity * dt, radius: local.radius)
            if lidTouchesArenaEdge(local, at: nextPosition) {
                localWorld.players[localPlayerID] = local
                eliminateOnArenaEdge(localPlayerID)
            } else {
                resolveWallCollision(position: &nextPosition, velocity: &local.velocity, player: local)
                local.position = nextPosition
                localWorld.players[localPlayerID] = local
            }
        }

        for id in Array(localWorld.players.keys) where id != localPlayerID {
            guard var bot = localWorld.players[id], bot.status == .alive else { continue }
            let inward = wallAvoidance(for: bot.position, radius: bot.radius)
            let target = botTarget(for: bot, now: currentTime)
            let wander = (target - bot.position).normalized()
            let decision = botDecision(for: bot, now: currentTime)
            let separation = botSeparation(for: bot)
            let direction = (wander * 1.45 + inward * 1.7 + decision * 1.25 + separation * 1.05).normalized()
            let speed = baseMoveSpeed
            let desiredVelocity = direction.length < 0.05 ? .zero : direction * speed
            let smoothing = min(1, dt * 3.2)
            bot.velocity = bot.velocity + (desiredVelocity - bot.velocity) * smoothing
            if bot.velocity.length < 24, desiredVelocity.length > 0 {
                bot.velocity = desiredVelocity.normalized() * 90
            }
            let oldPosition = bot.position
            var nextPosition = clampInsideArena(bot.position + bot.velocity * dt, radius: bot.radius)
            if lidTouchesArenaEdge(bot, at: nextPosition) {
                localWorld.players[id] = bot
                eliminateOnArenaEdge(id)
                continue
            }
            resolveWallCollision(position: &nextPosition, velocity: &bot.velocity, player: bot)
            if oldPosition.distance(to: nextPosition) < 0.8, desiredVelocity.length > 0 {
                let target = randomOpenArenaPoint(padding: 120, radius: bot.radius)
                botTargets[id] = target
                nextBotTargetUpdate[id] = currentTime + Double.random(in: 0.8...1.4)
                let escape = (target - oldPosition).normalized()
                bot.velocity = escape.length > 0 ? escape * speed : .zero
                nextPosition = clampInsideArena(oldPosition + bot.velocity * dt, radius: bot.radius)
                if lidTouchesArenaEdge(bot, at: nextPosition) {
                    localWorld.players[id] = bot
                    eliminateOnArenaEdge(id)
                    continue
                }
                resolveWallCollision(position: &nextPosition, velocity: &bot.velocity, player: bot)
            }
            bot.position = nextPosition
            localWorld.players[id] = bot
        }

        resolvePelletCollection()
        resolveLidHits()
        for _ in 0..<2 {
            resolveSolidBodyCollisions()
            resolvePlayerWallCollisions()
        }
        updateCamera(deltaTime: dt)
        latestSnapshot = makeLocalSnapshot(now: currentTime)
    }

    private func resetLocalWorld() {
        var definition = WorldDefinition.defaults[0]
        definition.arenaRadius = arenaRadius
        definition.minArenaRadius = arenaRadius
        localWorld.phase = .running
        localWorld.arenaRadius = definition.arenaRadius
        localWorld.winnerID = nil
        botTargets.removeAll()
        nextBotTargetUpdate.removeAll()
        botDecisionCache.removeAll()
        spawnProtectionUntil.removeAll()
        pellets.removeAll()
        invalidateGameplayLayers()
        ensurePelletCount(targetPellets)
        let now = lastUpdateTime ?? CACurrentMediaTime()
        let ids = Array(localWorld.players.keys)
        let activeBotIDs = Array(ids.filter { $0 != localPlayerID }.shuffled().prefix(activeBotCount))
        let activeBotSet = Set(activeBotIDs)
        var botIndex = 0
        for id in ids {
            let isActiveBot = activeBotSet.contains(id)
            localWorld.players[id]?.radius = id == localPlayerID ? 10 : (isActiveBot ? preplayedBotSize(index: botIndex) : 10)
            let radius = localWorld.players[id]?.radius ?? 12
            localWorld.players[id]?.position = id == localPlayerID || isActiveBot ? (id == localPlayerID ? openCenterPoint() : randomOpenArenaPoint(padding: 140, radius: radius)) : Vector2(x: 9999, y: 9999)
            localWorld.players[id]?.velocity = .zero
            localWorld.players[id]?.status = id == localPlayerID || isActiveBot ? .alive : .eliminated
            localWorld.players[id]?.maxSpeed = baseMoveSpeed
            localWorld.players[id]?.outOfArenaSince = nil
            if id == localPlayerID {
                spawnProtectionUntil[id] = now + spawnProtectionDuration
            }
            if id != localPlayerID {
                botIndex += 1
            }
        }
        smoothedCamera = localWorld.players[localPlayerID]?.position ?? .zero
    }

    private func makeLocalSnapshot(now: TimeInterval) -> WorldSnapshot {
        WorldSnapshot(
            worldID: localWorld.id,
            serverTime: now,
            phase: localWorld.phase,
            arenaRadius: localWorld.arenaRadius,
            gravity: localWorld.gravity,
            players: Array(localWorld.players.values),
            winnerID: localWorld.winnerID
        )
    }

    private func drawHud(_ snapshot: WorldSnapshot) {
        let hud: SKNode
        if let existing = childNode(withName: "hud") {
            hud = existing
        } else {
            hud = SKNode()
            hud.name = "hud"
            hud.zPosition = 40
            addChild(hud)
        }

        hudLabel?.removeFromParent()
        hudLabel = nil

        let alive = snapshot.players.reduce(0) { $0 + ($1.status == .alive ? 1 : 0) }
        let size = Int(localWorld.players[localPlayerID]?.radius ?? 0)
        let boostText = boostStatusText(now: snapshot.serverTime)
        let state: SKLabelNode
        if let existing = hudStateLabel {
            state = existing
        } else {
            state = SKLabelNode()
            state.fontName = "AvenirNext-Medium"
            state.fontSize = 14
            state.fontColor = NSColor.white.withAlphaComponent(0.65)
            state.horizontalAlignmentMode = .left
            hud.addChild(state)
            hudStateLabel = state
        }
        state.text = "Spieler: \(alive)   Größe: \(size)   Punkte: \(pellets.count)   Deckel-Kills: \(botEatCount)   \(boostText)"
        state.position = CGPoint(x: 24, y: frame.height - 34)
        drawHudAccountBar(on: hud)
        drawLeaderboard(snapshot, on: hud)
    }

    private func drawHudAccountBar(on hud: SKNode) {
        hud.childNode(withName: "hudAccount")?.removeFromParent()
        let account = SKNode()
        account.name = "hudAccount"
        let balance = model?.profile.wallet.balance ?? 0
        let isPremium = model?.profile.premium.isActive ?? false
        let width: CGFloat = isPremium ? 172 : 132
        accountCoinsFrame = CGRect(x: frame.width - width - 22, y: frame.height - 58, width: width, height: 36)

        let pill = SKShapeNode(rectOf: accountCoinsFrame.size, cornerRadius: 8)
        pill.position = CGPoint(x: accountCoinsFrame.midX, y: accountCoinsFrame.midY)
        pill.fillColor = NSColor.black.withAlphaComponent(0.68)
        pill.strokeColor = NSColor.systemYellow.withAlphaComponent(0.82)
        pill.lineWidth = 1.5
        account.addChild(pill)

        let label = SKLabelNode(text: "Coins \(formatCoins(balance))")
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = 13
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .left
        label.position = CGPoint(x: accountCoinsFrame.minX + 16, y: accountCoinsFrame.midY)
        account.addChild(label)

        if isPremium {
            let badgeBack = SKShapeNode(circleOfRadius: 10)
            badgeBack.position = CGPoint(x: accountCoinsFrame.maxX - 17, y: accountCoinsFrame.midY)
            badgeBack.fillColor = .systemCyan
            badgeBack.strokeColor = .white
            badgeBack.lineWidth = 1
            account.addChild(badgeBack)

            let badge = SKLabelNode(text: "P")
            badge.fontName = "AvenirNext-Heavy"
            badge.fontSize = 13
            badge.fontColor = .black
            badge.verticalAlignmentMode = .center
            badge.horizontalAlignmentMode = .center
            badge.position = badgeBack.position
            account.addChild(badge)
        }

        hud.addChild(account)
    }

    private func drawLeaderboard(_ snapshot: WorldSnapshot, on hud: SKNode) {
        hud.childNode(withName: "hudLeaderboard")?.removeFromParent()

        let topPlayers = snapshot.players
            .filter { $0.status == .alive }
            .sorted { lhs, rhs in
                if lhs.radius == rhs.radius {
                    return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
                }
                return lhs.radius > rhs.radius
            }
            .prefix(10)

        guard !topPlayers.isEmpty else { return }

        let visiblePlayers = Array(topPlayers)
        let panelWidth: CGFloat = 230
        let rowHeight: CGFloat = 18
        let headerHeight: CGFloat = 28
        let panelHeight = headerHeight + CGFloat(visiblePlayers.count) * rowHeight + 10
        let panelFrame = CGRect(
            x: frame.width - panelWidth - 22,
            y: frame.height - 108 - panelHeight,
            width: panelWidth,
            height: panelHeight
        )

        let board = SKNode()
        board.name = "hudLeaderboard"
        board.zPosition = 44

        let back = SKShapeNode(rectOf: panelFrame.size, cornerRadius: 8)
        back.position = CGPoint(x: panelFrame.midX, y: panelFrame.midY)
        back.fillColor = NSColor.black.withAlphaComponent(0.44)
        back.strokeColor = NSColor.systemCyan.withAlphaComponent(0.38)
        back.lineWidth = 1.2
        board.addChild(back)

        let title = SKLabelNode(text: "TOP 10")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = 12
        title.fontColor = NSColor.white.withAlphaComponent(0.78)
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: panelFrame.minX + 12, y: panelFrame.maxY - 15)
        board.addChild(title)

        for (index, player) in visiblePlayers.enumerated() {
            let rank = index + 1
            let y = panelFrame.maxY - headerHeight - CGFloat(index) * rowHeight - 8
            let isLocal = player.id == localPlayerID
            let rowColor: NSColor = isLocal ? .systemGreen.withAlphaComponent(0.86) : NSColor.white.withAlphaComponent(0.66)

            if isLocal {
                let highlight = SKShapeNode(rectOf: CGSize(width: panelFrame.width - 14, height: rowHeight - 2), cornerRadius: 5)
                highlight.position = CGPoint(x: panelFrame.midX, y: y)
                highlight.fillColor = NSColor.systemGreen.withAlphaComponent(0.12)
                highlight.strokeColor = .clear
                board.addChild(highlight)
            }

            let name = truncatedLeaderboardName(player.name)
            let row = SKLabelNode(text: "\(rank). \(name)")
            row.fontName = isLocal ? "AvenirNext-Heavy" : "AvenirNext-DemiBold"
            row.fontSize = 10
            row.fontColor = rowColor
            row.horizontalAlignmentMode = .left
            row.verticalAlignmentMode = .center
            row.position = CGPoint(x: panelFrame.minX + 12, y: y)
            board.addChild(row)

            let size = SKLabelNode(text: "\(Int(player.radius))")
            size.fontName = "AvenirNext-Heavy"
            size.fontSize = 10
            size.fontColor = isLocal ? .systemGreen.withAlphaComponent(0.86) : .systemCyan.withAlphaComponent(0.72)
            size.horizontalAlignmentMode = .right
            size.verticalAlignmentMode = .center
            size.position = CGPoint(x: panelFrame.maxX - 12, y: y)
            board.addChild(size)
        }

        hud.addChild(board)
    }

    private func truncatedLeaderboardName(_ name: String) -> String {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count > 15 else { return clean.isEmpty ? "Bin" : clean }
        return String(clean.prefix(14)) + "."
    }

    private func updatePellets(deltaTime: TimeInterval) {
        if pellets.count < minimumPellets {
            ensurePelletCount(targetPellets)
        } else if Double.random(in: 0...1) < 0.012, pellets.count < targetPellets {
            pellets.append(makePellet())
        }
    }

    private func resolvePelletCollection() {
        var remaining: [GrowthPellet] = []

        for pellet in pellets {
            var collected = false
            for id in Array(localWorld.players.keys) {
                guard var player = localWorld.players[id], player.status == .alive else { continue }
                if id == localPlayerID, isGameOver { continue }
                if bodyHitRect(for: player).insetBy(dx: -8, dy: -8).contains(CGPoint(x: pellet.position.x, y: pellet.position.y)) {
                    player.radius += 1
                    localWorld.players[id] = player
                    pelletNodes[pellet.id]?.removeFromParent()
                    pelletNodes[pellet.id] = nil
                    collected = true
                    break
                }
            }
            if !collected {
                remaining.append(pellet)
            }
        }

        pellets = remaining
        ensurePelletCount(minimumPellets)
    }

    private func drawPellets(camera: Vector2) {
        let margin = 80.0
        let visibleWorldWidth = Double(frame.width) / cameraZoom + margin * 2
        let visibleWorldHeight = Double(frame.height) / cameraZoom + margin * 2
        let visibleRect = CGRect(
            x: camera.x - visibleWorldWidth / 2,
            y: camera.y - visibleWorldHeight / 2,
            width: visibleWorldWidth,
            height: visibleWorldHeight
        )
        var visibleIDs = Set<UUID>()

        for pellet in pellets {
            guard visibleRect.contains(CGPoint(x: pellet.position.x, y: pellet.position.y)) else { continue }
            visibleIDs.insert(pellet.id)
            let node = pelletNodes[pellet.id] ?? makePelletNode(pellet)
            node.position = screenPoint(for: pellet.position, camera: camera)
            pelletNodes[pellet.id] = node
        }

        for (id, node) in Array(pelletNodes) where !visibleIDs.contains(id) {
            node.removeFromParent()
            pelletNodes[id] = nil
        }
    }

    private func ensurePelletCount(_ count: Int) {
        while pellets.count < count {
            pellets.append(makePellet())
        }
    }

    private func makePellet() -> GrowthPellet {
        let colors: [NSColor] = [.systemPink, .systemYellow, .systemGreen, .systemBlue, .systemOrange, .systemPurple, .systemCyan]
        let angle = Double.random(in: 0...(Double.pi * 2))
        let speed = Double.random(in: 8...24)
        return GrowthPellet(
            id: UUID(),
            position: randomOpenArenaPoint(padding: 70, radius: 22),
            velocity: Vector2(x: cos(angle) * speed, y: sin(angle) * speed),
            color: colors.randomElement() ?? .white
        )
    }

    private func makePelletNode(_ pellet: GrowthPellet) -> SKNode {
        let node = SKSpriteNode(texture: pelletTexture(for: pellet.color))
        node.name = "growthPellet"
        node.size = CGSize(width: 24, height: 24)
        node.zPosition = -2
        addChild(node)
        return node
    }

    private func pelletTexture(for color: NSColor) -> SKTexture {
        let key = color.usingColorSpace(.deviceRGB)?.description ?? color.description
        if let cached = pelletTextureCache[key] {
            return cached
        }

        let size = NSSize(width: 32, height: 32)
        let image = NSImage(size: size)
        image.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high

        let rect = NSRect(origin: .zero, size: size)
        color.withAlphaComponent(0.14).setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2)).fill()

        color.withAlphaComponent(0.34).setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 7, dy: 7)).fill()

        color.setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 11, dy: 11)).fill()

        NSColor.white.withAlphaComponent(0.88).setFill()
        NSBezierPath(ovalIn: NSRect(x: 12, y: 18, width: 4, height: 4)).fill()

        image.unlockFocus()

        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        pelletTextureCache[key] = texture
        return texture
    }

    private func drawSkinControls() {
        childNode(withName: "skinControls")?.removeFromParent()
        skinButtonFrame = .zero
        skinPageButtonFrame = .zero
        skinOptionFrames.removeAll()
        skinMenuOpen = false
    }

    private func drawSkinMenu(on controls: SKNode) {
        let columns = 2
        let itemSize = CGSize(width: 172, height: 52)
        let spacing: CGFloat = 10
        let rows = Int(ceil(Double(trashSkins.count) / Double(columns)))
        let panelSize = CGSize(
            width: CGFloat(columns) * itemSize.width + CGFloat(columns + 1) * spacing,
            height: CGFloat(rows) * itemSize.height + CGFloat(rows + 1) * spacing + 34
        )
        let panelX = min(frame.width - panelSize.width - 22, max(22, skinButtonFrame.maxX - panelSize.width))
        let panelY = max(22, skinButtonFrame.minY - panelSize.height - 10)
        let panelFrame = CGRect(origin: CGPoint(x: panelX, y: panelY), size: panelSize)

        let panel = SKShapeNode(rectOf: panelSize, cornerRadius: 10)
        panel.position = CGPoint(x: panelFrame.midX, y: panelFrame.midY)
        panel.fillColor = NSColor.black.withAlphaComponent(0.88)
        panel.strokeColor = NSColor.white.withAlphaComponent(0.24)
        panel.lineWidth = 1.5
        controls.addChild(panel)

        let title = SKLabelNode(text: "Trash Skins")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = 16
        title.fontColor = .white
        title.horizontalAlignmentMode = .left
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: panelFrame.minX + spacing, y: panelFrame.maxY - 20)
        controls.addChild(title)

        for (index, skin) in trashSkins.enumerated() {
            let row = index / columns
            let column = index % columns
            let x = panelFrame.minX + spacing + CGFloat(column) * (itemSize.width + spacing)
            let y = panelFrame.maxY - 44 - CGFloat(row + 1) * itemSize.height - CGFloat(row) * spacing
            let itemFrame = CGRect(x: x, y: y, width: itemSize.width, height: itemSize.height)
            skinOptionFrames[index] = itemFrame
            drawSkinOption(skin, index: index, frame: itemFrame, on: controls)
        }
    }

    private func drawSkinOption(_ skin: TrashSkin, index: Int, frame: CGRect, on controls: SKNode) {
        let selected = index == selectedSkinIndex
        let item = SKShapeNode(rectOf: frame.size, cornerRadius: 8)
        item.position = CGPoint(x: frame.midX, y: frame.midY)
        item.fillColor = selected ? skin.accent.withAlphaComponent(0.28) : NSColor(calibratedWhite: 0.11, alpha: 1)
        item.strokeColor = selected ? skin.accent : NSColor.white.withAlphaComponent(0.18)
        item.lineWidth = selected ? 2.5 : 1
        controls.addChild(item)

        let preview = SKNode()
        preview.position = CGPoint(x: frame.minX + 27, y: frame.midY - 1)
        preview.setScale(0.58)
        addTrashSkinPreview(skin, to: preview)
        controls.addChild(preview)

        let name = SKLabelNode(text: skin.name)
        name.fontName = "AvenirNext-DemiBold"
        name.fontSize = 13
        name.fontColor = .white
        name.horizontalAlignmentMode = .left
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: frame.minX + 54, y: frame.midY + 8)
        controls.addChild(name)

        let detail = SKLabelNode(text: skin.face)
        detail.fontName = "AvenirNext-Heavy"
        detail.fontSize = 10
        detail.fontColor = skin.accent
        detail.horizontalAlignmentMode = .left
        detail.verticalAlignmentMode = .center
        detail.position = CGPoint(x: frame.minX + 54, y: frame.midY - 10)
        controls.addChild(detail)
    }

    private func addTrashSkinPreview(_ skin: TrashSkin, to container: SKNode) {
        let lid = SKShapeNode(rectOf: CGSize(width: 34, height: 8), cornerRadius: 0)
        lid.position = CGPoint(x: 0, y: 21)
        lid.fillColor = skin.lidColor
        lid.strokeColor = .white
        lid.lineWidth = 2
        container.addChild(lid)

        let handle = SKShapeNode(rectOf: CGSize(width: 13, height: 5), cornerRadius: 0)
        handle.position = CGPoint(x: 0, y: 28)
        handle.fillColor = skin.handleColor
        handle.strokeColor = .white
        handle.lineWidth = 1.5
        container.addChild(handle)

        let body = SKShapeNode(path: trashBodyPath())
        body.fillColor = skin.bodyColor
        body.strokeColor = .white
        body.lineWidth = 2
        container.addChild(body)

        for x in [-7.0, 0.0, 7.0] {
            let stripe = SKShapeNode(rectOf: CGSize(width: 2.2, height: 27), cornerRadius: 0)
            stripe.position = CGPoint(x: x, y: -2)
            stripe.fillColor = skin.stripeColor
            stripe.strokeColor = .clear
            container.addChild(stripe)
        }
    }

    private func addEditorParticleEffect(_ effect: String, accent: NSColor, to container: SKNode, now: TimeInterval) {
        guard effect != "Keine" else { return }

        func addCircle(x: CGFloat, y: CGFloat, radius: CGFloat, color: NSColor, alpha: CGFloat = 0.9) {
            let particle = SKShapeNode(circleOfRadius: radius)
            particle.position = CGPoint(x: x, y: y)
            particle.fillColor = color.withAlphaComponent(alpha)
            particle.strokeColor = .clear
            particle.zPosition = -1
            container.addChild(particle)
        }

        func addDiamond(x: CGFloat, y: CGFloat, size: CGFloat, color: NSColor) {
            let particle = SKShapeNode(rectOf: CGSize(width: size, height: size), cornerRadius: 0)
            particle.position = CGPoint(x: x, y: y)
            particle.zRotation = .pi / 4
            particle.fillColor = color
            particle.strokeColor = .clear
            particle.zPosition = 3
            container.addChild(particle)
        }

        let pulse = CGFloat(sin(now * 4) * 2)
        switch effect {
        case "Feuer":
            for (index, x) in [-22, -10, 4, 18].enumerated() {
                addCircle(x: CGFloat(x), y: -28 - CGFloat(index % 2) * 4 + pulse, radius: 4, color: .systemOrange)
                addCircle(x: CGFloat(x) + 2, y: -22 + pulse, radius: 2.5, color: .systemRed, alpha: 0.8)
            }
        case "Rauch":
            for (index, x) in [-24, -10, 8, 22].enumerated() {
                addCircle(x: CGFloat(x), y: -29 + CGFloat(index % 2) * 5 - pulse, radius: 5, color: .systemGray, alpha: 0.48)
            }
        case "Funken":
            for (index, point) in [(-26, 12), (-18, -24), (24, 9), (17, -25), (0, 32)].enumerated() {
                addDiamond(x: CGFloat(point.0), y: CGFloat(point.1) + CGFloat(index % 2) * pulse, size: 5, color: .systemYellow)
            }
        case "Blätter":
            for (index, point) in [(-27, 2), (-18, -24), (24, -2), (17, -25)].enumerated() {
                let leaf = SKShapeNode(ellipseOf: CGSize(width: 8, height: 4))
                leaf.position = CGPoint(x: CGFloat(point.0), y: CGFloat(point.1) + CGFloat(index % 2) * pulse)
                leaf.zRotation = CGFloat(index) * 0.7
                leaf.fillColor = .systemGreen
                leaf.strokeColor = .clear
                leaf.zPosition = 3
                container.addChild(leaf)
            }
        case "Schnee":
            for point in [(-24, 9), (-18, -21), (22, 12), (18, -22), (0, 34)] {
                addCircle(x: CGFloat(point.0), y: CGFloat(point.1) - pulse, radius: 2.8, color: .white, alpha: 0.9)
            }
        case "Sterne":
            for (index, point) in [(-27, 15), (-19, -22), (25, 15), (19, -22), (0, 35)].enumerated() {
                let star = SKLabelNode(text: "★")
                star.fontName = "AvenirNext-Heavy"
                star.fontSize = 9
                star.fontColor = .systemYellow
                star.verticalAlignmentMode = .center
                star.position = CGPoint(x: CGFloat(point.0), y: CGFloat(point.1) + CGFloat(index % 2) * pulse)
                star.zPosition = 3
                container.addChild(star)
            }
        case "Regenbogen":
            let colors: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple]
            for (index, color) in colors.enumerated() {
                let angle = CGFloat(index) / CGFloat(colors.count - 1) * .pi
                addCircle(x: cos(angle) * 30, y: sin(angle) * 18 + 4, radius: 3, color: color)
            }
        case "Giftwolke":
            for (index, point) in [(-25, -20), (-15, -30), (0, -24), (16, -30), (26, -18)].enumerated() {
                addCircle(x: CGFloat(point.0), y: CGFloat(point.1) + CGFloat(index % 2) * pulse, radius: 5, color: NSColor(hex: "#70E000"), alpha: 0.58)
            }
        default:
            addCircle(x: -22, y: -24, radius: 4, color: accent)
            addCircle(x: 22, y: -24, radius: 4, color: accent)
        }
    }

    private func drawDeathOverlay(now: TimeInterval) {
        childNode(withName: "deathOverlay")?.removeFromParent()
        guard isGameOver else {
            startButtonFrame = .zero
            leaveWorldFrame = .zero
            return
        }

        let overlay = SKNode()
        overlay.name = "deathOverlay"
        overlay.zPosition = 100

        let panel = SKShapeNode(rectOf: CGSize(width: 600, height: 420), cornerRadius: 16)
        panel.position = CGPoint(x: frame.midX, y: frame.midY)
        panel.fillColor = NSColor.black.withAlphaComponent(0.78)
        panel.strokeColor = NSColor.systemRed
        panel.lineWidth = 3
        overlay.addChild(panel)

        let training = latestMatchReward?.source == .botTraining
        let title = SKLabelNode(text: training ? "Training abgeschlossen" : "Match abgeschlossen")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = training ? 34 : 38
        title.fontColor = .white
        title.position = CGPoint(x: frame.midX, y: frame.midY + 128)
        overlay.addChild(title)

        let subtitle = SKLabelNode(text: training ? "Bot-Spiel: kein Fortschritt, keine Belohnungen" : (deathMessage ?? "Dein Deckel wurde getroffen"))
        subtitle.fontName = "AvenirNext-DemiBold"
        subtitle.fontSize = 17
        subtitle.fontColor = NSColor.white.withAlphaComponent(0.78)
        subtitle.position = CGPoint(x: frame.midX, y: frame.midY + 90)
        overlay.addChild(subtitle)

        if let reward = latestMatchReward {
            let rows: [(String, String)] = reward.source == .botTraining
                ? [
                    ("Eliminierungen", "\(reward.eliminations)"),
                    ("Überlebenszeit", formatDuration(reward.survivalTime)),
                    ("Coins", "0")
                ]
                : [
                    ("Teilnahme", "+\(formatCoins(reward.participationCoins))"),
                    ("Ausschaltungen", "\(reward.eliminations)  +\(formatCoins(reward.eliminationCoins))"),
                    ("Tägliche Belohnung", reward.dailyRewardCoins > 0 ? "+\(formatCoins(reward.dailyRewardCoins))" : "0"),
                    ("Verdiente Coins", "+\(formatCoins(reward.earnedCoins))"),
                    ("Gesamtguthaben", formatCoins(reward.totalBalance))
                ]

            for (index, row) in rows.enumerated() {
                let key = SKLabelNode(text: row.0)
                key.fontName = "AvenirNext-DemiBold"
                key.fontSize = 16
                key.fontColor = NSColor.white.withAlphaComponent(0.62)
                key.horizontalAlignmentMode = .left
                key.position = CGPoint(x: frame.midX - 210, y: frame.midY + 56 - CGFloat(index) * 26)
                overlay.addChild(key)

                let value = SKLabelNode(text: row.1)
                value.fontName = "AvenirNext-Heavy"
                value.fontSize = 17
                value.fontColor = row.0 == "Coins" || row.0 == "Verdiente Coins" ? .systemYellow : .white
                value.horizontalAlignmentMode = .right
                value.position = CGPoint(x: frame.midX + 210, y: frame.midY + 56 - CGFloat(index) * 26)
                overlay.addChild(value)
            }
        }

        startButtonFrame = CGRect(x: frame.midX - 170, y: frame.midY - 148, width: 340, height: 50)
        let button = SKShapeNode(rectOf: startButtonFrame.size, cornerRadius: 10)
        button.position = CGPoint(x: startButtonFrame.midX, y: startButtonFrame.midY)
        button.fillColor = NSColor.systemGreen
        button.strokeColor = .white
        button.lineWidth = 2
        overlay.addChild(button)

        let buttonLabel = SKLabelNode(text: training ? "NEUES TRAINING" : "NEUES MATCH")
        buttonLabel.fontName = "AvenirNext-Heavy"
        buttonLabel.fontSize = 20
        buttonLabel.fontColor = .black
        buttonLabel.verticalAlignmentMode = .center
        buttonLabel.position = CGPoint(x: startButtonFrame.midX, y: startButtonFrame.midY)
        overlay.addChild(buttonLabel)

        leaveWorldFrame = CGRect(x: frame.midX - 170, y: frame.midY - 205, width: 340, height: 46)
        let leaveButton = SKShapeNode(rectOf: leaveWorldFrame.size, cornerRadius: 10)
        leaveButton.position = CGPoint(x: leaveWorldFrame.midX, y: leaveWorldFrame.midY)
        leaveButton.fillColor = NSColor(calibratedWhite: 0.12, alpha: 1)
        leaveButton.strokeColor = NSColor.white.withAlphaComponent(0.75)
        leaveButton.lineWidth = 2
        overlay.addChild(leaveButton)

        let leaveLabel = SKLabelNode(text: "LEAVE")
        leaveLabel.fontName = "AvenirNext-Heavy"
        leaveLabel.fontSize = 19
        leaveLabel.fontColor = .white
        leaveLabel.verticalAlignmentMode = .center
        leaveLabel.position = CGPoint(x: leaveWorldFrame.midX, y: leaveWorldFrame.midY)
        overlay.addChild(leaveLabel)

        addChild(overlay)
    }

    private func updateBoost(currentTime: TimeInterval) {
        if nextBoostAt == nil {
            nextBoostAt = currentTime + boostInterval
            return
        }
        if let nextBoostAt, currentTime >= nextBoostAt {
            boostUntil = currentTime + boostDuration
            self.nextBoostAt = currentTime + boostInterval
        }
    }

    private func isBoostActive(_ now: TimeInterval) -> Bool {
        now < boostUntil
    }

    private func boostStatusText(now: TimeInterval) -> String {
        if isBoostActive(now) {
            return "BOOST \(max(0, Int(ceil(boostUntil - now))))s"
        }
        let remaining = max(0, Int(ceil((nextBoostAt ?? now + boostInterval) - now)))
        return "Boost in \(remaining)s"
    }

    private func drawDemo(_ currentTime: TimeInterval) {
        if childNode(withName: "demo") != nil { return }
        let demo = SKNode()
        demo.name = "demo"
        demo.zPosition = -5

        let arena = SKShapeNode(circleOfRadius: 240)
        arena.position = CGPoint(x: frame.midX, y: frame.midY)
        arena.strokeColor = NSColor.systemTeal
        arena.fillColor = NSColor.systemTeal.withAlphaComponent(0.08)
        arena.lineWidth = 4
        demo.addChild(arena)

        for index in 0..<4 {
            let angle = Double(index) * .pi / 2
            let cursor = SKShapeNode(circleOfRadius: 18)
            cursor.name = "demoCursor"
            cursor.position = CGPoint(x: frame.midX + cos(angle) * 130, y: frame.midY + sin(angle) * 130)
            cursor.fillColor = [NSColor.systemPink, .systemYellow, .systemGreen, .systemBlue][index]
            cursor.strokeColor = .white
            cursor.lineWidth = 2
            demo.addChild(cursor)
        }
        addChild(demo)
    }

    private func drawArena(_ snapshot: WorldSnapshot, camera: Vector2) {
        let arenaLayer: SKNode
        if let existing = childNode(withName: "arena") {
            arenaLayer = existing
        } else {
            arenaLayer = SKNode()
            arenaLayer.name = "arena"
            arenaLayer.zPosition = -30
            addChild(arenaLayer)
        }

        if arenaAreaNodes.isEmpty {
            let areas = expandedAreas(selectedMap.corridors) + expandedAreas(selectedMap.rooms)
            arenaAreaNodes = areas.map { area in
                let areaNode = SKShapeNode(rectOf: CGSize(width: area.width * cameraZoom, height: area.height * cameraZoom), cornerRadius: 0)
                areaNode.fillColor = NSColor(calibratedWhite: 0.070, alpha: 1)
                areaNode.strokeColor = .clear
                arenaLayer.addChild(areaNode)
                return (area, areaNode)
            }
            arenaEdgeNodes = boundarySegments(for: areas).map { segment in
                let isHorizontal = abs(segment.start.y - segment.end.y) < 0.001
                let length = CGFloat(segment.start.distance(to: segment.end)) * cameraZoom + 14
                let glowSize = isHorizontal
                    ? CGSize(width: length + 16, height: 18)
                    : CGSize(width: 18, height: length + 16)
                let coreSize = isHorizontal
                    ? CGSize(width: length, height: 7)
                    : CGSize(width: 7, height: length)

                let glow = SKShapeNode(rectOf: glowSize, cornerRadius: 0)
                glow.fillColor = NSColor.systemCyan.withAlphaComponent(0.24)
                glow.strokeColor = .clear
                glow.glowWidth = 10
                glow.zPosition = 1
                arenaLayer.addChild(glow)

                let edge = SKShapeNode(rectOf: coreSize, cornerRadius: 0)
                edge.fillColor = NSColor.systemCyan
                edge.strokeColor = NSColor.white.withAlphaComponent(0.72)
                edge.lineWidth = 1
                edge.glowWidth = 7
                edge.zPosition = 2
                arenaLayer.addChild(edge)
                return ArenaEdgeSegment(start: segment.start, end: segment.end, node: edge, glowNode: glow)
            }
        }

        for entry in arenaAreaNodes {
            entry.node.position = screenPoint(for: Vector2(x: entry.rect.midX, y: entry.rect.midY), camera: camera)
        }
        for entry in arenaEdgeNodes {
            let center = Vector2(x: (entry.start.x + entry.end.x) / 2, y: (entry.start.y + entry.end.y) / 2)
            let position = screenPoint(for: center, camera: camera)
            entry.node.position = position
            entry.glowNode.position = position
        }
    }

    private func drawDottedBackground(camera: Vector2) {
        let spacing = 90.0
        let visibleWorldWidth = Double(frame.width) / cameraZoom
        let visibleWorldHeight = Double(frame.height) / cameraZoom
        let startX = floor((camera.x - visibleWorldWidth / 2) / spacing) * spacing
        let endX = ceil((camera.x + visibleWorldWidth / 2) / spacing) * spacing
        let startY = floor((camera.y - visibleWorldHeight / 2) / spacing) * spacing
        let endY = ceil((camera.y + visibleWorldHeight / 2) / spacing) * spacing
        let bounds = CGRect(x: startX, y: startY, width: endX - startX, height: endY - startY)

        let background: SKNode
        if let existing = childNode(withName: "dottedBackground") {
            background = existing
        } else {
            background = SKNode()
            background.name = "dottedBackground"
            background.zPosition = -20
            addChild(background)
        }

        if dottedGridBounds != bounds {
            for entry in dottedBackgroundNodes {
                entry.node.removeFromParent()
            }
            dottedBackgroundNodes.removeAll(keepingCapacity: true)
            dottedGridBounds = bounds

            let dotRadius = 2.8
            var x = startX
            while x <= endX {
                var y = startY
                while y <= endY {
                    let worldPoint = Vector2(x: x, y: y)
                    if isPointOnWalkable(worldPoint) {
                        let dot = SKShapeNode(circleOfRadius: dotRadius)
                        dot.fillColor = NSColor.white.withAlphaComponent(0.58)
                        dot.strokeColor = .clear
                        background.addChild(dot)
                        dottedBackgroundNodes.append((worldPoint, dot))
                    }
                    y += spacing
                }
                x += spacing
            }
        }

        for entry in dottedBackgroundNodes {
            entry.node.position = screenPoint(for: entry.point, camera: camera)
        }
    }

    private func invalidateGameplayLayers() {
        for name in ["arena", "dottedBackground", "hud", "deathOverlay", "skinControls"] {
            childNode(withName: name)?.removeFromParent()
        }
        arenaAreaNodes.removeAll()
        arenaEdgeNodes.removeAll()
        dottedBackgroundNodes.removeAll()
        dottedGridBounds = nil
        hudLabel = nil
        hudStateLabel = nil
        skinButtonFrame = .zero
        skinPageButtonFrame = .zero
        accountCoinsFrame = .zero
        premiumActionFrame = .zero
        premiumManageFrame = .zero
        premiumRestoreFrame = .zero
        premiumTierFrames.removeAll()
        skinOptionFrames.removeAll()
        skinCategoryFrames.removeAll()
        unlockSkinFrame = .zero
        equipSkinFrame = .zero
        openEditorFrame = .zero
        dailyRewardFrame = .zero
        skinMenuOpen = false
    }

    private func movementDirection() -> Vector2 {
        var direction = Vector2.zero
        if pressedKeys.contains(126) || pressedKeys.contains(13) { direction.y += 1 }
        if pressedKeys.contains(125) || pressedKeys.contains(1) { direction.y -= 1 }
        if pressedKeys.contains(123) || pressedKeys.contains(0) { direction.x -= 1 }
        if pressedKeys.contains(124) || pressedKeys.contains(2) { direction.x += 1 }
        return direction.normalized()
    }

    private func botTarget(for bot: CursorPlayer, now: TimeInterval) -> Vector2 {
        let currentTarget = botTargets[bot.id]
        if let currentTarget, bot.position.distance(to: currentTarget) < 70 {
            let target = randomOpenArenaPoint(padding: 160, radius: bot.radius)
            botTargets[bot.id] = target
            nextBotTargetUpdate[bot.id] = now + Double.random(in: 0.9...1.8)
            return target
        }

        let shouldPickNewTarget = currentTarget == nil || now >= (nextBotTargetUpdate[bot.id] ?? 0)

        if shouldPickNewTarget {
            let target = randomOpenArenaPoint(padding: 160, radius: bot.radius)
            botTargets[bot.id] = target
            nextBotTargetUpdate[bot.id] = now + Double.random(in: 0.9...1.8)
            return target
        }

        return currentTarget!
    }

    private func botSeparation(for bot: CursorPlayer) -> Vector2 {
        var push = Vector2.zero
        for other in localWorld.players.values where other.id != bot.id && other.status == .alive {
            let delta = bot.position - other.position
            let distance = max(1, delta.length)
            let desiredDistance = bodyRadius(for: bot) + bodyRadius(for: other) + 6
            if distance < desiredDistance {
                push = push + delta.normalized() * ((desiredDistance - distance) / desiredDistance)
            }
        }
        return push.normalized()
    }

    private func botDecision(for bot: CursorPlayer, now: TimeInterval) -> Vector2 {
        if let cached = botDecisionCache[bot.id], cached.validUntil > now {
            return cached.direction
        }

        if let defense = deckDefense(for: bot) {
            let direction = defense * 4.0
            botDecisionCache[bot.id] = (now + 0.12, direction)
            return direction
        }

        var nearestThreat: CursorPlayer?
        var nearestThreatDistance = Double.greatestFiniteMagnitude
        var nearestDeckAttackTarget: CursorPlayer?
        var nearestDeckAttackDistance = Double.greatestFiniteMagnitude
        var nearestPellet: GrowthPellet?
        var nearestPelletDistance = Double.greatestFiniteMagnitude

        for candidate in localWorld.players.values where candidate.id != bot.id && candidate.status == .alive {
            if candidate.id == localPlayerID, isGameOver { continue }
            let distance = max(1, bot.position.distance(to: candidate.position))
            if candidate.radius > bot.radius * 1.12, distance < 240, distance < nearestThreatDistance {
                nearestThreat = candidate
                nearestThreatDistance = distance
            }
            if candidate.radius > bot.radius * 1.12, distance < 860, distance < nearestDeckAttackDistance {
                nearestDeckAttackTarget = candidate
                nearestDeckAttackDistance = distance
            }
        }

        for pellet in pellets {
            let distance = bot.position.distance(to: pellet.position)
            if distance < 620, distance < nearestPelletDistance {
                nearestPellet = pellet
                nearestPelletDistance = distance
            }
        }

        if let target = nearestDeckAttackTarget {
            let direction = (deckAttackPoint(for: target, from: bot.position) - bot.position).normalized() * 2.8
            botDecisionCache[bot.id] = (now + 0.20, direction)
            return direction
        }
        if let threat = nearestThreat {
            let escape = (bot.position - threat.position).normalized() * 1.8
            let deck = (deckAttackPoint(for: threat, from: bot.position) - bot.position).normalized() * 1.2
            let direction = escape + deck
            botDecisionCache[bot.id] = (now + 0.16, direction)
            return direction
        }
        if let pellet = nearestPellet {
            let direction = (pellet.position - bot.position).normalized() * 1.25
            botDecisionCache[bot.id] = (now + 0.24, direction)
            return direction
        }
        botDecisionCache[bot.id] = (now + 0.24, .zero)
        return .zero
    }

    private func deckDefense(for bot: CursorPlayer) -> Vector2? {
        let botScale = Double(playerScale(for: bot.radius))
        let dangerZone = lidHitZone(for: bot).insetBy(dx: -22 * botScale, dy: -22 * botScale)
        var strongestEscape = Vector2.zero

        for attacker in localWorld.players.values where attacker.id != bot.id && attacker.status == .alive {
            if attacker.id == localPlayerID, isGameOver { continue }
            let attackerReach = hitRadius(for: attacker) + max(10, attacker.velocity.length * 0.08)
            guard dangerZone.intersects(circleCenter: attacker.position, radius: attackerReach) else { continue }

            let lidCenter = Vector2(x: bot.position.x, y: bot.position.y + 25 * botScale)
            let awayFromAttacker = (lidCenter - attacker.position).normalized()
            let sideStep = Vector2(x: awayFromAttacker.x >= 0 ? 1 : -1, y: -0.45).normalized()
            strongestEscape = strongestEscape + (sideStep + (bot.position - attacker.position).normalized() * 0.8)
        }

        return strongestEscape.length > 0 ? strongestEscape.normalized() : nil
    }

    private func deckAttackPoint(for target: CursorPlayer, from attackerPosition: Vector2) -> Vector2 {
        let scale = Double(playerScale(for: target.radius))
        let top = Vector2(x: target.position.x, y: target.position.y + 32 * scale)
        let sideOffset = attackerPosition.x < target.position.x ? -18 * scale : 18 * scale
        return clampInsideArena(Vector2(x: top.x + sideOffset, y: top.y + 8 * scale), radius: 10)
    }

    private func resolveLidHits() {
        let now = lastUpdateTime ?? CACurrentMediaTime()
        let ids = Array(localWorld.players.keys)
        var bestHit: (victimID: UUID, attackerID: UUID, score: Double)?

        for attackerID in ids {
            guard let attacker = localWorld.players[attackerID], attacker.status == .alive else { continue }
            if attackerID == localPlayerID, isGameOver { continue }
            if isSpawnProtected(attackerID, now: now) { continue }

            for victimID in ids where victimID != attackerID {
                guard let victim = localWorld.players[victimID], victim.status == .alive else { continue }
                if victimID == localPlayerID, isGameOver { continue }
                if isSpawnProtected(victimID, now: now) { continue }

                guard canHitLid(attacker: attacker, victim: victim) else { continue }

                if lidHitZone(for: victim).intersects(attackContactZone(for: attacker)) {
                    let attackerScale = Double(playerScale(for: attacker.radius))
                    let verticalAdvantage = attacker.position.y - victim.position.y
                    let horizontalAlignment = abs(attacker.position.x - victim.position.x)
                    let score = verticalAdvantage - horizontalAlignment * 0.18 + attackerScale * 2
                    if bestHit == nil || score > bestHit!.score {
                        bestHit = (victimID, attackerID, score)
                    }
                }
            }
        }

        if let hit = bestHit {
            eat(victimID: hit.victimID, by: hit.attackerID, reason: "Deckel getroffen")
        }
    }

    private func resolveSolidBodyCollisions() {
        let ids = Array(localWorld.players.keys)
        for i in 0..<ids.count {
            for j in (i + 1)..<ids.count {
                let firstID = ids[i]
                let secondID = ids[j]
                guard var first = localWorld.players[firstID], var second = localWorld.players[secondID] else { continue }
                guard first.status == .alive, second.status == .alive else { continue }
                if isGameOver, (firstID == localPlayerID || secondID == localPlayerID) { continue }

                let delta = second.position - first.position
                let distance = max(1, delta.length)
                let minimumDistance = bodyRadius(for: first) + bodyRadius(for: second)
                guard distance < minimumDistance else { continue }

                let normal = delta / distance
                let overlap = minimumDistance - distance
                guard overlap > 1.2 else { continue }
                first.position = clampInsideArena(first.position - normal * (overlap * 0.28), radius: first.radius)
                second.position = clampInsideArena(second.position + normal * (overlap * 0.28), radius: second.radius)
                let firstIntoSecond = Vector2.dot(first.velocity, normal)
                let secondIntoFirst = Vector2.dot(second.velocity, normal * -1)
                if firstIntoSecond > 0 {
                    first.velocity = first.velocity - normal * firstIntoSecond * 0.65
                }
                if secondIntoFirst > 0 {
                    second.velocity = second.velocity + normal * secondIntoFirst * 0.65
                }
                localWorld.players[firstID] = first
                localWorld.players[secondID] = second
            }
        }
    }

    private func resolveEating() {
    }

    private func eliminateOnArenaEdge(_ playerID: UUID) {
        guard var player = localWorld.players[playerID], player.status == .alive else { return }
        if playerID == localPlayerID {
            guard !isGameOver else { return }
            player.status = .eliminated
            player.velocity = .zero
            localWorld.players[playerID] = player
            deathMessage = "Deckel am blauen Rand getroffen"
            finishLocalMatch()
            pressedKeys.removeAll()
        } else {
            respawnBot(playerID)
        }
    }

    private func eat(victimID: UUID, by eaterID: UUID, reason: String) {
        guard var eater = localWorld.players[eaterID], var victim = localWorld.players[victimID] else { return }
        let now = lastUpdateTime ?? CACurrentMediaTime()
        guard eater.status == .alive, victim.status == .alive else { return }
        guard !isSpawnProtected(eaterID, now: now), !isSpawnProtected(victimID, now: now) else { return }
        eater.radius += victim.radius
        localWorld.players[eaterID] = eater

        if victimID == localPlayerID {
            victim.status = .eliminated
            victim.velocity = .zero
            localWorld.players[victimID] = victim
            deathMessage = "\(reason) von \(eater.name)"
            finishLocalMatch()
            pressedKeys.removeAll()
        } else {
            if eaterID == localPlayerID {
                botEatCount += 1
                localMatchEliminations += 1
            }
            respawnBot(victimID)
        }
    }

    private func finishLocalMatch() {
        guard !isGameOver else { return }
        isGameOver = true
        let alive = localWorld.players.values.filter { $0.status == .alive }.count
        let placement = max(1, alive + 1)
        let survivalTime = max(0, (lastUpdateTime ?? CACurrentMediaTime()) - (matchStartedAt ?? (lastUpdateTime ?? CACurrentMediaTime())))
        let source: MatchRewardSource = localMatchType == .online ? .online : .botTraining
        latestLevelRewards = []
        if source == .online {
            latestMatchReward = model?.applyCompletedOnlineMatch(
                matchID: localMatchID,
                placement: placement,
                eliminations: localMatchEliminations,
                totalPlayers: activeBotCount + 1,
                survivalTime: survivalTime
            )
        } else {
            latestMatchReward = RewardService.botTrainingSummary(
                placement: placement,
                eliminations: localMatchEliminations,
                survivalTime: survivalTime,
                currentBalance: model?.profile.wallet.balance ?? 0
            )
        }
    }

    private func bodyRadius(for player: CursorPlayer) -> Double {
        max(13, 26 * playerScale(for: player.radius))
    }

    private func bodyHitRect(for player: CursorPlayer) -> CGRect {
        let scale = Double(playerScale(for: player.radius))
        let halfWidth = 18 * scale + 2
        let bottom = 23 * scale + 2
        let top = 31 * scale + 6
        return CGRect(
            x: player.position.x - halfWidth,
            y: player.position.y - bottom,
            width: halfWidth * 2,
            height: bottom + top
        )
    }

    private func hitRadius(for player: CursorPlayer) -> Double {
        max(10, bodyRadius(for: player) * 0.58)
    }

    private func canHitLid(attacker: CursorPlayer, victim: CursorPlayer) -> Bool {
        let victimScale = Double(playerScale(for: victim.radius))
        let attackerBottom = attacker.position.y - 24 * Double(playerScale(for: attacker.radius))
        let victimLid = lidHitZone(for: victim).insetBy(dx: -5 * victimScale, dy: -8 * victimScale)
        return attacker.position.y > victim.position.y + max(3, 3 * victimScale)
            && attackerBottom <= victimLid.maxY + 18 * victimScale
    }

    private func deckContactWinner(between first: CursorPlayer, and second: CursorPlayer) -> UUID? {
        let firstOverSecond = canHitLid(attacker: first, victim: second)
            && attackContactZone(for: first).intersects(lidHitZone(for: second).insetBy(dx: -8, dy: -8))
        let secondOverFirst = canHitLid(attacker: second, victim: first)
            && attackContactZone(for: second).intersects(lidHitZone(for: first).insetBy(dx: -8, dy: -8))

        if firstOverSecond && !secondOverFirst { return first.id }
        if secondOverFirst && !firstOverSecond { return second.id }
        if firstOverSecond && secondOverFirst {
            return first.position.y >= second.position.y ? first.id : second.id
        }

        let verticalGap = first.position.y - second.position.y
        let neededGap = max(8, 7 * Double(max(playerScale(for: first.radius), playerScale(for: second.radius))))
        let horizontalLimit = max(28, 24 * Double(max(playerScale(for: first.radius), playerScale(for: second.radius))))
        guard abs(first.position.x - second.position.x) <= horizontalLimit else { return nil }
        if verticalGap > neededGap { return first.id }
        if verticalGap < -neededGap { return second.id }
        return nil
    }

    private func attackContactZone(for player: CursorPlayer) -> CGRect {
        let scale = Double(playerScale(for: player.radius))
        let width = max(24, 38 * scale)
        let height = max(18, 32 * scale)
        let centerY = player.position.y - 8 * scale
        return CGRect(
            x: player.position.x - width / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
    }

    private func lidHitZone(for player: CursorPlayer) -> CGRect {
        lidHitZone(position: player.position, radius: player.radius)
    }

    private func lidHitZone(position: Vector2, radius: Double) -> CGRect {
        let scale = Double(playerScale(for: radius))
        let width = max(25, 38 * scale)
        let height = max(12, 17 * scale)
        let centerY = position.y + 24 * scale
        return CGRect(
            x: position.x - width / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
    }

    private func lidTouchesArenaEdge(_ player: CursorPlayer, at position: Vector2) -> Bool {
        let padding = CGFloat(arenaEdgeHazardPadding)
        let zone = lidHitZone(position: position, radius: player.radius).insetBy(dx: -padding, dy: -padding)
        return !rectInsideWalkable(zone)
    }

    private func respawnBot(_ id: UUID) {
        let replacementID = localWorld.players
            .filter { $0.key != localPlayerID && $0.value.status != .alive && $0.key != id }
            .map(\.key)
            .randomElement() ?? id

        if replacementID != id {
            localWorld.players[id]?.status = .eliminated
            localWorld.players[id]?.velocity = .zero
            localWorld.players[id]?.position = Vector2(x: 9999, y: 9999)
            botTargets[id] = nil
            nextBotTargetUpdate[id] = nil
            botDecisionCache[id] = nil
            spawnProtectionUntil[id] = nil
        }

        guard var bot = localWorld.players[replacementID] else { return }
        bot.radius = 10
        bot.position = randomOpenArenaPoint(padding: 140, radius: bot.radius)
        bot.velocity = .zero
        bot.maxSpeed = baseMoveSpeed
        bot.status = .alive
        localWorld.players[replacementID] = bot
        spawnProtectionUntil[replacementID] = (lastUpdateTime ?? CACurrentMediaTime()) + spawnProtectionDuration
        botTargets[replacementID] = randomOpenArenaPoint(padding: 180, radius: bot.radius)
        botDecisionCache[replacementID] = nil
        nextBotTargetUpdate[replacementID] = (lastUpdateTime ?? CACurrentMediaTime()) + Double.random(in: 1.0...2.4)
    }

    private func isSpawnProtected(_ id: UUID, now: TimeInterval) -> Bool {
        guard let until = spawnProtectionUntil[id] else { return false }
        return now < until
    }

    private func startNewGame() {
        isGameOver = false
        deathMessage = nil
        pressedKeys.removeAll()
        boostUntil = 0
        nextBoostAt = (lastUpdateTime ?? CACurrentMediaTime()) + boostInterval
        resetLocalWorld()
    }

    private func leaveToMainMenu() {
        onLeaveWorld?()
        isGameOver = false
        deathMessage = nil
        pressedKeys.removeAll()
        startButtonFrame = .zero
        leaveWorldFrame = .zero
        childNode(withName: "deathOverlay")?.removeFromParent()
        startPhase = .mainMenu
        startPageRevealStart = CACurrentMediaTime()
    }

    private func clampInsideArena(_ position: Vector2, radius: Double) -> Vector2 {
        let visualScale = Double(playerScale(for: radius))
        let halfWidth = max(10, 20 * visualScale + 4)
        let bottomInset = max(10, 23 * visualScale + 4)
        let topInset = max(16, 38 * visualScale + 6)
        let minX = -arenaHalfWidth + halfWidth + 3
        let maxX = arenaHalfWidth - halfWidth - 3
        let minY = -arenaHalfHeight + bottomInset + 3
        let maxY = arenaHalfHeight - topInset - 3
        return Vector2(
            x: clampValue(position.x, min: minX, max: maxX),
            y: clampValue(position.y, min: minY, max: maxY)
        )
    }

    private func clampValue(_ value: Double, min minValue: Double, max maxValue: Double) -> Double {
        guard minValue <= maxValue else {
            return (minValue + maxValue) / 2
        }
        return value.clamped(minValue...maxValue)
    }

    private func resolvePlayerWallCollisions() {
        for id in Array(localWorld.players.keys) {
            guard var player = localWorld.players[id], player.status == .alive else { continue }
            var position = player.position
            var velocity = player.velocity
            resolveWallCollision(position: &position, velocity: &velocity, player: player)
            player.position = clampInsideArena(position, radius: player.radius)
            player.velocity = velocity
            localWorld.players[id] = player
        }
    }

    private func resolveWallCollision(position: inout Vector2, velocity: inout Vector2, player: CursorPlayer) {
        let scale = playerScale(for: player.radius)
        let halfWidth = Double(18 * scale) + 2
        let bottom = Double(23 * scale) + 2
        let top = Double(36 * scale) + 6
        resolveWallCollision(position: &position, velocity: &velocity, halfWidth: halfWidth, bottom: bottom, top: top)
    }

    private func resolveWallCollision(position: inout Vector2, velocity: inout Vector2, radius: Double) {
        resolveWallCollision(position: &position, velocity: &velocity, halfWidth: radius, bottom: radius, top: radius)
    }

    private func bouncePellet(_ pellet: inout GrowthPellet, from oldPosition: Vector2) {
        let radius = 18.0
        guard !isInsideWalkable(pellet.position, halfWidth: radius, bottom: radius, top: radius) else { return }

        let safePosition = isInsideWalkable(oldPosition, halfWidth: radius, bottom: radius, top: radius)
            ? oldPosition
            : nearestWalkableCenter(to: oldPosition, halfWidth: radius, bottom: radius, top: radius)
        let wallNormal = (safePosition - pellet.position).normalized()
        let speed = max(12, pellet.velocity.length)

        for _ in 0..<24 {
            let angle = Double.random(in: 0...(Double.pi * 2))
            let direction = Vector2(x: cos(angle), y: sin(angle)).normalized()
            guard Vector2.dot(direction, wallNormal) > 0.18 else { continue }
            let candidate = safePosition + direction * 12
            if isInsideWalkable(candidate, halfWidth: radius, bottom: radius, top: radius) {
                pellet.position = candidate
                pellet.velocity = direction * speed
                return
            }
        }

        let fallback = wallNormal.length > 0 ? wallNormal : Vector2(x: 1, y: 0)
        pellet.position = nearestWalkableCenter(to: safePosition + fallback * 18, halfWidth: radius, bottom: radius, top: radius)
        pellet.velocity = fallback * speed
    }

    private func resolveWallCollision(position: inout Vector2, velocity: inout Vector2, halfWidth: Double, bottom: Double, top: Double) {
        if isInsideWalkable(position, halfWidth: halfWidth, bottom: bottom, top: top) {
            return
        }

        let previous = position - velocity * (1 / 60)
        if isInsideWalkable(previous, halfWidth: halfWidth, bottom: bottom, top: top) {
            position = previous
            velocity = .zero
            return
        }

        let clamped = nearestWalkableCenter(to: position, halfWidth: halfWidth, bottom: bottom, top: top)
        let normal = (clamped - position).normalized()
        position = clamped
        if normal.length > 0 {
            let intoWall = Vector2.dot(velocity, normal)
            if intoWall > 0 {
                velocity = velocity - normal * intoWall
            } else {
                velocity = .zero
            }
        } else {
            velocity = .zero
        }
    }

    private func randomArenaPoint() -> Vector2 {
        randomPoint(width: arenaHalfWidth * 2, height: arenaHalfHeight * 2, padding: 120)
    }

    private func randomArenaPoint(padding: Double) -> Vector2 {
        randomPoint(width: arenaHalfWidth * 2, height: arenaHalfHeight * 2, padding: padding)
    }

    private func randomOpenArenaPoint(padding: Double, radius: Double) -> Vector2 {
        for _ in 0..<90 {
            let area = walkableAreas().randomElement() ?? CGRect(x: -arenaHalfWidth + padding, y: -arenaHalfHeight + padding, width: (arenaHalfWidth - padding) * 2, height: (arenaHalfHeight - padding) * 2)
            guard area.width > padding * 2, area.height > padding * 2 else { continue }
            let point = Vector2(
                x: Double.random(in: (area.minX + padding)...(area.maxX - padding)),
                y: Double.random(in: (area.minY + padding)...(area.maxY - padding))
            )
            if isInsideWalkable(point, halfWidth: radius, bottom: radius, top: radius) {
                return point
            }
        }
        return nearestWalkableCenter(to: .zero, halfWidth: radius, bottom: radius, top: radius)
    }

    private func openCenterPoint() -> Vector2 {
        if isInsideWalkable(.zero, halfWidth: 35, bottom: 35, top: 35) {
            return .zero
        }

        let candidates = [
            Vector2(x: -420, y: 0),
            Vector2(x: 420, y: 0),
            Vector2(x: 0, y: -420),
            Vector2(x: 0, y: 420),
            Vector2(x: -720, y: -420),
            Vector2(x: 720, y: 420)
        ]
        return candidates.first { isInsideWalkable($0, halfWidth: 35, bottom: 35, top: 35) }
            ?? nearestWalkableCenter(to: .zero, halfWidth: 35, bottom: 35, top: 35)
    }

    private func isBlockedByWall(_ point: Vector2, radius: Double) -> Bool {
        !isInsideWalkable(point, halfWidth: radius + 6, bottom: radius + 6, top: radius + 6)
    }

    private func playerScale(for radius: Double) -> CGFloat {
        let score = max(1, radius)
        let growth = log10(1 + score / 20)
        let cappedScale = 0.78 + min(0.76, growth * 0.18)
        return CGFloat(cappedScale * cameraZoom)
    }

    private func walkableAreas() -> [CGRect] {
        if cachedWalkableMapIndex != selectedMapIndex {
            cachedWalkableAreas = expandedAreas(selectedMap.areas)
            cachedWalkableMapIndex = selectedMapIndex
        }
        return cachedWalkableAreas
    }

    private func expandedAreas(_ areas: [CGRect]) -> [CGRect] {
        areas.map { area in
            CGRect(
                x: max(-arenaHalfWidth, area.minX - pathExpansion),
                y: max(-arenaHalfHeight, area.minY - pathExpansion),
                width: min(arenaHalfWidth, area.maxX + pathExpansion) - max(-arenaHalfWidth, area.minX - pathExpansion),
                height: min(arenaHalfHeight, area.maxY + pathExpansion) - max(-arenaHalfHeight, area.minY - pathExpansion)
            )
        }
    }

    private func isPointOnWalkable(_ point: Vector2) -> Bool {
        pointInsideWalkableUnion(point)
    }

    private func isInsideWalkable(_ point: Vector2, halfWidth: Double, bottom: Double, top: Double) -> Bool {
        let corners = [
            Vector2(x: point.x - halfWidth, y: point.y - bottom),
            Vector2(x: point.x + halfWidth, y: point.y - bottom),
            Vector2(x: point.x - halfWidth, y: point.y + top),
            Vector2(x: point.x + halfWidth, y: point.y + top)
        ]
        return corners.allSatisfy { pointInsideWalkableUnion($0) }
    }

    private func pointInsideWalkableUnion(_ point: Vector2) -> Bool {
        walkableAreas().contains { $0.contains(CGPoint(x: point.x, y: point.y)) }
    }

    private func rectInsideWalkable(_ rect: CGRect) -> Bool {
        let points = [
            Vector2(x: rect.minX, y: rect.minY),
            Vector2(x: rect.midX, y: rect.minY),
            Vector2(x: rect.maxX, y: rect.minY),
            Vector2(x: rect.minX, y: rect.midY),
            Vector2(x: rect.midX, y: rect.midY),
            Vector2(x: rect.maxX, y: rect.midY),
            Vector2(x: rect.minX, y: rect.maxY),
            Vector2(x: rect.midX, y: rect.maxY),
            Vector2(x: rect.maxX, y: rect.maxY)
        ]
        return points.allSatisfy { pointInsideWalkableUnion($0) }
    }

    private func boundarySegments(for areas: [CGRect]) -> [(start: Vector2, end: Vector2)] {
        var segments: [(start: Vector2, end: Vector2)] = []
        let epsilon = 0.5

        for area in areas {
            addHorizontalBoundarySegments(
                y: area.minY,
                xRange: area.minX...area.maxX,
                outsideY: area.minY - epsilon,
                areas: areas,
                to: &segments
            )
            addHorizontalBoundarySegments(
                y: area.maxY,
                xRange: area.minX...area.maxX,
                outsideY: area.maxY + epsilon,
                areas: areas,
                to: &segments
            )
            addVerticalBoundarySegments(
                x: area.minX,
                yRange: area.minY...area.maxY,
                outsideX: area.minX - epsilon,
                areas: areas,
                to: &segments
            )
            addVerticalBoundarySegments(
                x: area.maxX,
                yRange: area.minY...area.maxY,
                outsideX: area.maxX + epsilon,
                areas: areas,
                to: &segments
            )
        }

        return segments.filter { $0.start.distance(to: $0.end) > 24 }
    }

    private func addHorizontalBoundarySegments(
        y: CGFloat,
        xRange: ClosedRange<CGFloat>,
        outsideY: CGFloat,
        areas: [CGRect],
        to segments: inout [(start: Vector2, end: Vector2)]
    ) {
        let cuts = sortedCuts(in: xRange, from: areas.flatMap { [$0.minX, $0.maxX] })
        for index in 0..<(cuts.count - 1) {
            let startX = cuts[index]
            let endX = cuts[index + 1]
            guard endX - startX > 8 else { continue }
            let midX = (startX + endX) / 2
            guard !pointInsideAreas(CGPoint(x: midX, y: outsideY), areas: areas) else { continue }
            segments.append((Vector2(x: startX, y: y), Vector2(x: endX, y: y)))
        }
    }

    private func addVerticalBoundarySegments(
        x: CGFloat,
        yRange: ClosedRange<CGFloat>,
        outsideX: CGFloat,
        areas: [CGRect],
        to segments: inout [(start: Vector2, end: Vector2)]
    ) {
        let cuts = sortedCuts(in: yRange, from: areas.flatMap { [$0.minY, $0.maxY] })
        for index in 0..<(cuts.count - 1) {
            let startY = cuts[index]
            let endY = cuts[index + 1]
            guard endY - startY > 8 else { continue }
            let midY = (startY + endY) / 2
            guard !pointInsideAreas(CGPoint(x: outsideX, y: midY), areas: areas) else { continue }
            segments.append((Vector2(x: x, y: startY), Vector2(x: x, y: endY)))
        }
    }

    private func sortedCuts(in range: ClosedRange<CGFloat>, from values: [CGFloat]) -> [CGFloat] {
        let cuts = values
            .filter { $0 > range.lowerBound && $0 < range.upperBound }
            .reduce(into: [range.lowerBound, range.upperBound]) { result, value in
                if !result.contains(where: { abs($0 - value) < 0.5 }) {
                    result.append(value)
                }
            }
        return cuts.sorted()
    }

    private func pointInsideAreas(_ point: CGPoint, areas: [CGRect]) -> Bool {
        areas.contains { $0.contains(point) }
    }

    private func nearestWalkableCenter(to point: Vector2, halfWidth: Double, bottom: Double, top: Double) -> Vector2 {
        var best = Vector2.zero
        var bestDistance = Double.greatestFiniteMagnitude

        for area in walkableAreas() {
            let minX = area.minX + halfWidth
            let maxX = area.maxX - halfWidth
            let minY = area.minY + bottom
            let maxY = area.maxY - top
            guard minX < maxX, minY < maxY else { continue }
            let candidate = Vector2(
                x: point.x.clamped(minX...maxX),
                y: point.y.clamped(minY...maxY)
            )
            let distance = point.distance(to: candidate)
            if distance < bestDistance {
                best = candidate
                bestDistance = distance
            }
        }

        if bestDistance < Double.greatestFiniteMagnitude {
            return best
        }

        if let largest = walkableAreas().max(by: { $0.width * $0.height < $1.width * $1.height }) {
            return Vector2(x: largest.midX, y: largest.midY)
        }

        return .zero
    }

    private func wallAvoidance(for position: Vector2, radius: Double) -> Vector2 {
        var direction = Vector2.zero
        if !isInsideWalkable(position, halfWidth: radius + 40, bottom: radius + 40, top: radius + 40) {
            direction = direction + (nearestWalkableCenter(to: position, halfWidth: radius + 40, bottom: radius + 40, top: radius + 40) - position).normalized() * 2.2
        }
        return direction.normalized()
    }

    private func screenPoint(for worldPosition: Vector2, camera: Vector2) -> CGPoint {
        CGPoint(
            x: frame.midX + (worldPosition.x - camera.x) * cameraZoom,
            y: frame.midY + (worldPosition.y - camera.y) * cameraZoom
        )
    }

    private func cameraPosition() -> Vector2 {
        smoothedCamera
    }

    private func updateCamera(deltaTime: TimeInterval) {
        let desired = localWorld.players[localPlayerID]?.position ?? .zero
        let visibleHalfWidth = Double(frame.width) / (2 * cameraZoom)
        let visibleHalfHeight = Double(frame.height) / (2 * cameraZoom)
        let maxX = max(0, arenaHalfWidth - visibleHalfWidth)
        let maxY = max(0, arenaHalfHeight - visibleHalfHeight)
        let clampedDesired = Vector2(
            x: desired.x.clamped((-maxX)...maxX),
            y: desired.y.clamped((-maxY)...maxY)
        )
        let delta = clampedDesired - smoothedCamera
        let deadzone = 14.0
        guard delta.length > deadzone else { return }

        let target = smoothedCamera + delta.normalized() * (delta.length - deadzone)
        let smoothing = min(1, deltaTime * 5.5)
        smoothedCamera = smoothedCamera + (target - smoothedCamera) * smoothing
        smoothedCamera = Vector2(
            x: smoothedCamera.x.clamped((-maxX)...maxX),
            y: smoothedCamera.y.clamped((-maxY)...maxY)
        )
    }

    private func updateLabels(on node: SKNode, player: CursorPlayer, scale: CGFloat) {
        let inverseScale = 1 / max(scale, 0.001)
        let nameLabel = node.childNode(withName: "nameLabel") as? SKLabelNode
        let sizeLabel = node.childNode(withName: "sizeLabel") as? SKLabelNode

        let premiumBadge = player.id == localPlayerID && (model?.profile.premium.isActive ?? false) ? "  P" : ""
        nameLabel?.text = player.name + premiumBadge
        nameLabel?.fontSize = 13
        nameLabel?.fontColor = .white
        nameLabel?.setScale(inverseScale)
        nameLabel?.position = CGPoint(x: 0, y: 31 + 20 * inverseScale)

        sizeLabel?.text = "\(Int(player.radius))"
        sizeLabel?.fontSize = 10
        sizeLabel?.fontColor = NSColor.white.withAlphaComponent(0.78)
        sizeLabel?.setScale(inverseScale)
        sizeLabel?.position = CGPoint(x: 0, y: 31 + 5 * inverseScale)
    }

    private func skin(for player: CursorPlayer) -> TrashSkin {
        if player.id == localPlayerID {
            return currentEquippedSkin()
        }
        return TrashSkin(
            id: "bot",
            name: "Bot",
            rarity: .free,
            coinPrice: 0,
            requiresPremium: false,
            description: "Temporäre Bot-Darstellung.",
            bodyColor: NSColor(hex: player.colorHex),
            lidColor: .systemGray,
            handleColor: .darkGray,
            stripeColor: NSColor.black.withAlphaComponent(0.20),
            face: "♻",
            accent: .white
        )
    }

    private func trashBodyPath() -> CGPath {
        let bodyPath = CGMutablePath()
        bodyPath.move(to: CGPoint(x: -18, y: 16))
        bodyPath.addLine(to: CGPoint(x: 18, y: 16))
        bodyPath.addLine(to: CGPoint(x: 17, y: -20))
        bodyPath.addLine(to: CGPoint(x: -17, y: -20))
        bodyPath.closeSubpath()
        return bodyPath
    }

    private func makeCursorNode(_ player: CursorPlayer) -> SKNode {
        let container = SKNode()
        let skin = skin(for: player)

        let lid = SKShapeNode(rectOf: CGSize(width: 34, height: 8), cornerRadius: 0)
        lid.position = CGPoint(x: 0, y: 21)
        lid.fillColor = skin.lidColor
        lid.strokeColor = .white
        lid.lineWidth = 2
        container.addChild(lid)

        let handle = SKShapeNode(rectOf: CGSize(width: 13, height: 5), cornerRadius: 0)
        handle.position = CGPoint(x: 0, y: 28)
        handle.fillColor = skin.handleColor
        handle.strokeColor = .white
        handle.lineWidth = 1.5
        container.addChild(handle)

        let body = SKShapeNode(path: trashBodyPath())
        body.fillColor = skin.bodyColor
        body.strokeColor = .white
        body.lineWidth = 2
        container.addChild(body)

        for x in [-7.0, 0.0, 7.0] {
            let stripe = SKShapeNode(rectOf: CGSize(width: 2.2, height: 27), cornerRadius: 0)
            stripe.position = CGPoint(x: x, y: -2)
            stripe.fillColor = skin.stripeColor
            stripe.strokeColor = .clear
            container.addChild(stripe)
        }

        if player.id == localPlayerID {
            addSkinDecoration(skin, to: container)
            if let customization = model?.profile.editorCustomization, model?.profile.premium.isActive == true {
                addEditorParticleEffect(customization.particleEffect, accent: skin.accent, to: container, now: CACurrentMediaTime())
            }
        }

        let face = SKLabelNode(text: skin.face)
        face.fontName = "AvenirNext-Heavy"
        face.fontSize = skin.face.count > 2 ? 8 : 13
        face.fontColor = .white
        face.verticalAlignmentMode = .center
        face.position = CGPoint(x: 0, y: -3)
        container.addChild(face)

        let nameLabel = SKLabelNode(text: player.name)
        nameLabel.name = "nameLabel"
        nameLabel.fontName = "AvenirNext-Heavy"
        nameLabel.fontSize = 13
        nameLabel.fontColor = .white
        nameLabel.verticalAlignmentMode = .center
        nameLabel.position = CGPoint(x: 0, y: 51)
        nameLabel.zPosition = 8
        container.addChild(nameLabel)

        let sizeLabel = SKLabelNode(text: "\(Int(player.radius))")
        sizeLabel.name = "sizeLabel"
        sizeLabel.fontName = "AvenirNext-DemiBold"
        sizeLabel.fontSize = 10
        sizeLabel.fontColor = NSColor.white.withAlphaComponent(0.78)
        sizeLabel.verticalAlignmentMode = .center
        sizeLabel.position = CGPoint(x: 0, y: 36)
        sizeLabel.zPosition = 8
        container.addChild(sizeLabel)

        addChild(container)
        return container
    }

    private func addSkinDecoration(_ skin: TrashSkin, to container: SKNode) {
        switch skin.name {
        case "Dragon Fire":
            let leftHorn = SKShapeNode(path: hornPath(left: true))
            leftHorn.fillColor = skin.accent
            leftHorn.strokeColor = .white
            leftHorn.lineWidth = 1.2
            container.addChild(leftHorn)

            let rightHorn = SKShapeNode(path: hornPath(left: false))
            rightHorn.fillColor = skin.accent
            rightHorn.strokeColor = .white
            rightHorn.lineWidth = 1.2
            container.addChild(rightHorn)
        case "Disco Bin":
            for (x, y) in [(-10.0, 6.0), (9.0, 3.0), (-2.0, -12.0)] {
                let sparkle = SKShapeNode(rectOf: CGSize(width: 4, height: 4), cornerRadius: 0)
                sparkle.position = CGPoint(x: x, y: y)
                sparkle.zRotation = .pi / 4
                sparkle.fillColor = skin.accent
                sparkle.strokeColor = .clear
                container.addChild(sparkle)
            }
        case "Royal Gold":
            let crown = SKLabelNode(text: "♛")
            crown.fontName = "AvenirNext-Heavy"
            crown.fontSize = 14
            crown.fontColor = skin.accent
            crown.verticalAlignmentMode = .center
            crown.position = CGPoint(x: 0, y: 39)
            container.addChild(crown)
        case "Ghost Bin":
            container.alpha = 0.88
        default:
            break
        }
    }

    private func hornPath(left: Bool) -> CGPath {
        let path = CGMutablePath()
        let sign: CGFloat = left ? -1 : 1
        path.move(to: CGPoint(x: sign * 11, y: 27))
        path.addLine(to: CGPoint(x: sign * 19, y: 39))
        path.addLine(to: CGPoint(x: sign * 4, y: 31))
        path.closeSubpath()
        return path
    }
}

extension NSColor {
    convenience init(hex: String) {
        let cleaned = hex.replacingOccurrences(of: "#", with: "")
        let value = Int(cleaned, radix: 16) ?? 0x4CC9F0
        self.init(red: CGFloat((value >> 16) & 0xFF) / 255, green: CGFloat((value >> 8) & 0xFF) / 255, blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }
}

private extension CGRect {
    func intersects(circleCenter center: Vector2, radius: Double) -> Bool {
        let closestX = center.x.clamped(minX...maxX)
        let closestY = center.y.clamped(minY...maxY)
        let dx = center.x - closestX
        let dy = center.y - closestY
        return dx * dx + dy * dy <= radius * radius
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
#else
print("macOSApp requires macOS with AppKit and SpriteKit.")
#endif
