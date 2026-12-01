import Foundation

public enum GameMode: String, Codable, CaseIterable, Sendable {
    case battleRoyale
    case knockout
    case teamBattle
    case coinRush
}

public enum WorldKind: String, Codable, CaseIterable, Sendable {
    case classicCircle
    case movingIslands
    case gravityChaos
    case peacefulHub
}

public enum RoundPhase: String, Codable, Sendable {
    case waiting
    case countdown
    case running
    case finished
}

public enum PlayerStatus: String, Codable, Sendable {
    case lobby
    case alive
    case spectator
    case eliminated
}

public enum CursorSkin: String, Codable, CaseIterable, Sendable {
    case classicArrow
    case circle
    case crosshair
    case pixelCursor
    case catPaw
    case rocket
    case sword
    case flask
    case crown
}

public enum Emote: String, Codable, CaseIterable, Sendable {
    case hello
    case gg
    case help
    case attack
    case laugh
    case angry
}

public enum Team: String, Codable, Sendable {
    case red
    case blue
    case none
}

public struct PlayerProfile: Codable, Sendable, Equatable {
    public var id: UUID
    public var name: String
    public var colorHex: String
    public var skin: CursorSkin
    public var preferredControl: String
    public var volume: Double
    public var hapticsEnabled: Bool
    public var stats: PlayerStats
    public var wallet: CoinWallet
    public var premium: PremiumStatus
    public var progression: PlayerProgression
    public var skinInventory: SkinInventory
    public var selectedCosmeticSkinID: String
    public var editorCustomization: SkinEditorCustomization
    public var rewardLedger: RewardLedger
    public var savedWorkshopDesigns: [WorkshopDesign]
    public var selectedWorkshopDesignID: UUID?
    public var processedStoreTransactionIDs: Set<String>

    public init(
        id: UUID = UUID(),
        name: String = "Cursor",
        colorHex: String = "#4CC9F0",
        skin: CursorSkin = .classicArrow,
        preferredControl: String = "auto",
        volume: Double = 0.8,
        hapticsEnabled: Bool = true,
        stats: PlayerStats = PlayerStats(),
        wallet: CoinWallet = CoinWallet(),
        premium: PremiumStatus = PremiumStatus(),
        progression: PlayerProgression = PlayerProgression(),
        skinInventory: SkinInventory = SkinInventory(),
        selectedCosmeticSkinID: String = SkinCatalog.defaultSkinID,
        editorCustomization: SkinEditorCustomization = SkinEditorCustomization(),
        rewardLedger: RewardLedger = RewardLedger(),
        savedWorkshopDesigns: [WorkshopDesign] = [],
        selectedWorkshopDesignID: UUID? = nil,
        processedStoreTransactionIDs: Set<String> = []
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.skin = skin
        self.preferredControl = preferredControl
        self.volume = volume
        self.hapticsEnabled = hapticsEnabled
        self.stats = stats
        self.wallet = wallet
        self.premium = premium
        self.progression = progression
        self.skinInventory = skinInventory
        self.selectedCosmeticSkinID = selectedCosmeticSkinID
        self.editorCustomization = editorCustomization
        self.rewardLedger = rewardLedger
        self.savedWorkshopDesigns = savedWorkshopDesigns
        self.selectedWorkshopDesignID = selectedWorkshopDesignID
        self.processedStoreTransactionIDs = processedStoreTransactionIDs
    }
}

public struct PlayerStats: Codable, Sendable, Equatable {
    public var roundsPlayed: Int
    public var wins: Int
    public var eliminations: Int
    public var longestSurvival: TimeInterval
    public var coinsCollected: Int

    public init(roundsPlayed: Int = 0, wins: Int = 0, eliminations: Int = 0, longestSurvival: TimeInterval = 0, coinsCollected: Int = 0) {
        self.roundsPlayed = roundsPlayed
        self.wins = wins
        self.eliminations = eliminations
        self.longestSurvival = longestSurvival
        self.coinsCollected = coinsCollected
    }
}

public struct CoinWallet: Codable, Sendable, Equatable {
    public var balance: Int

    public init(balance: Int = 0) {
        self.balance = max(0, balance)
    }

    public mutating func add(_ amount: Int) {
        balance = max(0, balance + max(0, amount))
    }

    @discardableResult
    public mutating func spend(_ amount: Int) -> Bool {
        guard amount >= 0, balance >= amount else { return false }
        balance -= amount
        return true
    }
}

public struct PremiumStatus: Codable, Sendable, Equatable {
    public var isActive: Bool
    public var monthlyPricePlaceholder: String
    public var unlockedRarity: SkinRarity?

    public init(isActive: Bool = false, monthlyPricePlaceholder: String = "1,99 € / Monat", unlockedRarity: SkinRarity? = nil) {
        self.isActive = isActive
        self.monthlyPricePlaceholder = monthlyPricePlaceholder
        self.unlockedRarity = unlockedRarity
    }

    public func unlocks(_ rarity: SkinRarity) -> Bool {
        guard rarity != .free else { return true }
        guard isActive else { return false }
        return activeUnlockRank >= rarity.unlockRank
    }

    public var activeUnlockRank: Int {
        guard isActive else { return 0 }
        return max(1, unlockedRarity?.unlockRank ?? 1)
    }
}

public struct PlayerProgression: Codable, Sendable, Equatable {
    public var level: Int
    public var xp: Int
    public var claimedDailyRewardDay: Int?

    public init(level: Int = 1, xp: Int = 0, claimedDailyRewardDay: Int? = nil) {
        self.level = max(1, level)
        self.xp = max(0, xp)
        self.claimedDailyRewardDay = claimedDailyRewardDay
    }
}

public struct LevelUpReward: Codable, Sendable, Equatable {
    public var newLevel: Int
    public var coins: Int

    public init(newLevel: Int, coins: Int) {
        self.newLevel = newLevel
        self.coins = coins
    }
}

public enum ProgressionRules {
    public static let matchXP = 80
    public static let winXP = 160
    public static let eliminationXP = 20
    public static let dailyCoins = 250

    public static func xpRequired(for level: Int) -> Int {
        400 + max(0, level - 1) * 120
    }

    public static func levelCoins(for level: Int) -> Int {
        150 + max(0, level - 1) * 50
    }

    public static func matchXP(placement: Int, eliminations: Int) -> Int {
        matchXP + (placement == 1 ? winXP : 0) + max(0, eliminations) * eliminationXP
    }

    public static func addXP(_ xp: Int, to progression: inout PlayerProgression) -> [LevelUpReward] {
        var rewards: [LevelUpReward] = []
        progression.xp += max(0, xp)
        while progression.xp >= xpRequired(for: progression.level) {
            progression.xp -= xpRequired(for: progression.level)
            progression.level += 1
            rewards.append(LevelUpReward(newLevel: progression.level, coins: levelCoins(for: progression.level)))
        }
        return rewards
    }
}

public enum SkinRarity: String, Codable, CaseIterable, Sendable {
    case free = "Free"
    case common = "Common"
    case rare = "Rare"
    case epic = "Epic"
    case legendary = "Legendary"
    case mythic = "Mythic"

    public var unlockRank: Int {
        switch self {
        case .free: return 0
        case .common, .rare: return 1
        case .epic: return 2
        case .legendary: return 3
        case .mythic: return 4
        }
    }
}

public struct CosmeticSkin: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var rarity: SkinRarity
    public var coinPrice: Int
    public var requiresPremium: Bool
    public var description: String
    public var bodyHex: String
    public var lidHex: String
    public var handleHex: String
    public var stripeHex: String
    public var face: String
    public var accentHex: String

    public init(id: String, name: String, rarity: SkinRarity, coinPrice: Int, requiresPremium: Bool, bodyHex: String, lidHex: String, handleHex: String, stripeHex: String, face: String, accentHex: String, description: String = "Kosmetischer Skin ohne spielerischen Vorteil.") {
        self.id = id
        self.name = name
        self.rarity = rarity
        self.coinPrice = coinPrice
        self.requiresPremium = requiresPremium
        self.description = description
        self.bodyHex = bodyHex
        self.lidHex = lidHex
        self.handleHex = handleHex
        self.stripeHex = stripeHex
        self.face = face
        self.accentHex = accentHex
    }
}

public struct SkinInventory: Codable, Sendable, Equatable {
    public var unlockedSkinIDs: Set<String>

    public init(unlockedSkinIDs: Set<String> = Set(SkinCatalog.freeSkinIDs)) {
        self.unlockedSkinIDs = unlockedSkinIDs.union(SkinCatalog.freeSkinIDs)
    }

    public func isUnlocked(_ skinID: String) -> Bool {
        unlockedSkinIDs.contains(skinID)
    }

    public mutating func unlock(_ skinID: String) {
        unlockedSkinIDs.insert(skinID)
    }
}

public struct SkinEditorCustomization: Codable, Sendable, Equatable {
    public var lid: String
    public var body: String
    public var wheels: String
    public var sticker: String
    public var glowEffect: String
    public var particleEffect: String

    public init(
        lid: String = "Metall",
        body: String = "Standard",
        wheels: String = "Gummi",
        sticker: String = "Recycling",
        glowEffect: String = "Kein Leuchten",
        particleEffect: String = "Keine"
    ) {
        self.lid = lid
        self.body = body
        self.wheels = wheels
        self.sticker = sticker
        self.glowEffect = glowEffect
        self.particleEffect = particleEffect
    }
}

public struct WorkshopDesign: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var name: String
    public var customization: SkinEditorCustomization

    public init(id: UUID = UUID(), name: String, customization: SkinEditorCustomization) {
        self.id = id
        self.name = name
        self.customization = customization
    }
}

public struct RewardLedger: Codable, Sendable, Equatable {
    public var rewardedMatchIDs: Set<String>
    public var lastDailyRewardDay: Int?
    public var completedOnlineRewardDay: Int?

    public init(rewardedMatchIDs: Set<String> = [], lastDailyRewardDay: Int? = nil, completedOnlineRewardDay: Int? = nil) {
        self.rewardedMatchIDs = rewardedMatchIDs
        self.lastDailyRewardDay = lastDailyRewardDay
        self.completedOnlineRewardDay = completedOnlineRewardDay
    }
}

public struct CoinPurchaseProduct: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var coins: Int
    public var fallbackPrice: String

    public init(id: String, coins: Int, fallbackPrice: String) {
        self.id = id
        self.coins = coins
        self.fallbackPrice = fallbackPrice
    }
}

public enum StoreProductIDs {
    public static let trashPassMonthly = "trashbattle.trashpass.monthly"
    public static let coinPackages: [CoinPurchaseProduct] = [
        .init(id: "trashbattle.coins.500", coins: 500, fallbackPrice: "0,99 €"),
        .init(id: "trashbattle.coins.1200", coins: 1_200, fallbackPrice: "1,99 €"),
        .init(id: "trashbattle.coins.3250", coins: 3_250, fallbackPrice: "4,99 €"),
        .init(id: "trashbattle.coins.7000", coins: 7_000, fallbackPrice: "9,99 €"),
        .init(id: "trashbattle.coins.15000", coins: 15_000, fallbackPrice: "19,99 €")
    ]
}

public enum SkinEditorTemplates {
    public static let lids = ["Metall", "Holz", "Gold", "Lava", "Eis", "Diamant"]
    public static let bodies = ["Standard", "Recycling", "Rost", "Holz", "Papier", "Kristall", "Galaxie"]
    public static let wheels = ["Gummi", "Metall", "Gold", "Eis", "Feuer"]
    public static let stickers = ["Totenkopf", "Flammen", "Biohazard", "Recycling", "Sterne", "Blitz", "Graffiti", "Smileys"]
    public static let glowEffects = ["Kein Leuchten", "Feuer", "Gift", "Eis", "Neon", "Kosmisch"]
    public static let particleEffects = ["Keine", "Feuer", "Rauch", "Funken", "Blätter", "Schnee", "Sterne", "Regenbogen", "Giftwolke"]
}

public enum SkinCatalog {
    public static let defaultSkinID = "classic_green"
    public static let all: [CosmeticSkin] = [
        skin("classic_green", "Classic Green", .free, 0, false, "#38B000", "#2D6A4F", "#1B4332", "#95D5B2", "BIO", "#52B788", "Der klassische grüne Start-Skin."),
        skin("ocean_blue", "Ocean Blue", .free, 0, false, "#168AAD", "#1A759F", "#184E77", "#B5E2FA", "SEA", "#48CAE4", "Kostenloser blauer Recycling-Look."),
        skin("hot_red", "Hot Red", .free, 0, false, "#D00000", "#9D0208", "#370617", "#FFBA08", "HOT", "#F48C06", "Kostenloser roter Starter-Skin."),
        basic("bubblegum_bin", "Bubblegum Bin", 250, "#FF5D8F", "#F72585", "#7209B7", "#FFC2D1", "POP"),
        basic("construction_can", "Construction Can", 300, "#FFBE0B", "#FB8500", "#7F4F24", "#222222", "Bau"),
        basic("cardboard_warrior", "Cardboard Warrior", 300, "#B08968", "#7F4F24", "#432818", "#E6CCB2", "BOX"),
        basic("sticker_bomb", "Sticker Bomb", 350, "#3A86FF", "#8338EC", "#111111", "#FF006E", "TAG"),
        basic("rust_bucket", "Rust Bucket", 350, "#8D5524", "#6F4518", "#432818", "#C1773D", "RST"),
        basic("graffiti_bin", "Graffiti Bin", 400, "#00BBF9", "#F72585", "#10002B", "#70E000", "GFX"),
        basic("sporty_trash", "Sporty Trash", 400, "#EF476F", "#FFD166", "#073B4C", "#FFFFFF", "77"),
        basic("camo_can", "Camo Can", 450, "#606C38", "#283618", "#1B1B1B", "#DDA15E", "CAM"),
        basic("beach_bin", "Beach Bin", 450, "#48CAE4", "#FFBE0B", "#0077B6", "#FFE8D6", "SUN"),
        basic("chef_trash", "Chef Trash", 500, "#F8F9FA", "#ADB5BD", "#212529", "#E63946", "KOCH"),
        basic("trash_student", "Trash Student", 500, "#577590", "#277DA1", "#1D3557", "#F1FAEE", "UNI"),
        basic("punk_bin", "Punk Bin", 600, "#222222", "#FF006E", "#000000", "#00F5D4", "PUNK"),
        rare("raccoon_raider", "Raccoon Raider", 900, "#6C757D", "#343A40", "#212529", "#F8F9FA", "RR"),
        rare("pirate_barrel", "Pirate Barrel", 950, "#7F4F24", "#1B1B1B", "#370617", "#FFD166", "ARR"),
        rare("disco_dumpster", "Disco Dumpster", 1_000, "#7209B7", "#4CC9F0", "#10002B", "#F72585", "DIS"),
        rare("royal_trash", "Royal Trash", 1_050, "#5A189A", "#FFD166", "#240046", "#FFF3B0", "CROWN"),
        rare("nuclear_waste", "Nuclear Waste", 1_100, "#70E000", "#38B000", "#004B23", "#CCFF33", "NUK"),
        rare("possessed_bin", "Possessed Bin", 1_150, "#240046", "#C9184A", "#10002B", "#FFCCD5", "BOO"),
        rare("frozen_garbage", "Frozen Garbage", 1_200, "#90E0EF", "#48CAE4", "#0077B6", "#CAF0F8", "ICE"),
        rare("candy_crusher", "Candy Crusher", 1_250, "#FFAFCC", "#FFC8DD", "#A2D2FF", "#BDE0FE", "SWEET"),
        rare("bee_bin", "Bee Bin", 1_300, "#FFBE0B", "#111111", "#000000", "#FFFFFF", "BEE"),
        rare("cactus_can", "Cactus Can", 1_350, "#2D6A4F", "#40916C", "#1B4332", "#FFAFCC", "CACT"),
        rare("knight_bin", "Knight Bin", 1_400, "#ADB5BD", "#6C757D", "#343A40", "#FFD166", "KN"),
        rare("vampire_trash", "Vampire Trash", 1_450, "#370617", "#9D0208", "#03071E", "#FFFFFF", "VAM"),
        rare("mad_scientist", "Mad Scientist", 1_500, "#D8F3DC", "#80ED99", "#1B4332", "#4CC9F0", "LAB"),
        rare("zombie_can", "Zombie Can", 1_600, "#6A994E", "#386641", "#283618", "#BC4749", "ZOM"),
        rare("shark_bite", "Shark Bite", 1_700, "#277DA1", "#577590", "#073B4C", "#F94144", "SHK"),
        epic("kraken_can", "Kraken Can", 2_400, "#3A0CA3", "#7209B7", "#10002B", "#4CC9F0", "KRK"),
        epic("alien_abduction", "Alien Abduction", 2_500, "#70E000", "#240046", "#10002B", "#CCFF33", "UFO"),
        epic("trash_reaper", "Trash Reaper", 2_600, "#111111", "#3C096C", "#000000", "#C77DFF", "RIP"),
        epic("lava_bucket", "Lava Bucket", 2_700, "#D00000", "#E85D04", "#370617", "#FFBA08", "LAVA"),
        epic("storm_chaser", "Storm Chaser", 2_800, "#495057", "#ADB5BD", "#212529", "#4CC9F0", "STRM"),
        epic("samurai_scrap", "Samurai Scrap", 2_900, "#780000", "#C1121F", "#1B1B1B", "#FDF0D5", "SAM"),
        epic("ghost_garbage", "Ghost Garbage", 3_000, "#E0FBFC", "#98C1D9", "#293241", "#FFFFFF", "GHO"),
        epic("toxic_slime", "Toxic Slime", 3_100, "#31572C", "#4F772D", "#132A13", "#ECF39E", "TOX"),
        epic("moon_wolf", "Moon Wolf", 3_200, "#5E6472", "#B8F2E6", "#03071E", "#FAF3DD", "MOON"),
        epic("steampunk_bin", "Steampunk Bin", 3_300, "#7F4F24", "#B08968", "#432818", "#D4A373", "STM"),
        epic("deep_sea_terror", "Deep Sea Terror", 3_400, "#073B4C", "#118AB2", "#03045E", "#48CAE4", "SEA"),
        epic("crystal_crusher", "Crystal Crusher", 3_500, "#B8F2E6", "#AED9E0", "#5E6472", "#FAF3DD", "DIA"),
        epic("thunder_viking", "Thunder Viking", 3_600, "#264653", "#E9C46A", "#1B1B1B", "#2A9D8F", "THR"),
        epic("pharaoh_trash", "Pharaoh Trash", 3_700, "#D4AF37", "#184E77", "#3D2B1F", "#F8F9FA", "PHR"),
        epic("spider_can", "Spider Can", 3_800, "#10002B", "#240046", "#000000", "#F72585", "WEB"),
        legendary("mimic_chest", "Mimic Chest", 5_500, "#7F4F24", "#FFD166", "#432818", "#F94144", "BITE"),
        legendary("mecha_crusher", "Mecha Crusher", 6_000, "#495057", "#ADB5BD", "#212529", "#00BBF9", "MX"),
        legendary("dragon_fire", "Dragon Fire", 6_500, "#C1121F", "#F77F00", "#780000", "#FCBF49", "DRG"),
        legendary("celestial_guardian", "Celestial Guardian", 6_800, "#3A0CA3", "#F8F9FA", "#10002B", "#FFD166", "CELE"),
        legendary("demon_dumpster", "Demon Dumpster", 7_000, "#6A040F", "#D00000", "#03071E", "#FF5400", "DMN"),
        legendary("cyber_assassin", "Cyber Assassin", 7_200, "#111111", "#00F5D4", "#000000", "#FF006E", "CYB"),
        legendary("ice_titan", "Ice Titan", 7_400, "#90E0EF", "#CAF0F8", "#0077B6", "#FFFFFF", "TIT"),
        legendary("jungle_temple", "Jungle Temple", 7_600, "#386641", "#BC6C25", "#1B4332", "#DDA15E", "TMP"),
        legendary("golden_emperor", "Golden Emperor", 7_800, "#F77F00", "#FFD166", "#7F4F24", "#FFF3B0", "EMP"),
        legendary("clockwork_monster", "Clockwork Monster", 8_000, "#B08968", "#495057", "#212529", "#E6CCB2", "CLK"),
        legendary("volcano_beast", "Volcano Beast", 8_200, "#9D0208", "#E85D04", "#370617", "#FFBA08", "VOL"),
        legendary("void_samurai", "Void Samurai", 8_500, "#10002B", "#5A189A", "#000000", "#E0AAFF", "VOID"),
        mythic("black_hole_bin", "Black Hole Bin", 11_000, "#03071E", "#370617", "#000000", "#9D4EDD", "VOID"),
        mythic("eternal_dragon", "Eternal Dragon", 11_500, "#D00000", "#FFB703", "#370617", "#FF7B00", "ED"),
        mythic("trash_god", "Trash God", 12_000, "#FFD166", "#F72585", "#240046", "#FFFFFF", "GOD"),
        mythic("world_eater", "World Eater", 12_500, "#2A9D8F", "#264653", "#1B4332", "#E9C46A", "EAT"),
        mythic("phoenix_reborn", "Phoenix Reborn", 13_000, "#C1121F", "#F77F00", "#780000", "#FFD166", "PHX"),
        mythic("time_breaker", "Time Breaker", 13_500, "#495057", "#ADB5BD", "#212529", "#00BBF9", "TIME"),
        mythic("cosmic_serpent", "Cosmic Serpent", 14_000, "#3C096C", "#9D4EDD", "#10002B", "#F72585", "COS"),
        mythic("king_of_the_dead", "King of the Dead", 14_500, "#111111", "#6A040F", "#000000", "#C77DFF", "KOD"),
        mythic("reality_glitch", "Reality Glitch", 15_000, "#00F5D4", "#FF006E", "#10002B", "#FFFFFF", "GLT"),
        mythic("primordial_slime", "Primordial Slime", 15_500, "#70E000", "#31572C", "#004B23", "#CCFF33", "SLM"),
        mythic("heaven_and_hell", "Heaven and Hell", 16_000, "#F8F9FA", "#9D0208", "#03071E", "#FFD166", "HH"),
        mythic("galaxy_emperor", "Galaxy Emperor", 16_500, "#3A0CA3", "#7209B7", "#10002B", "#4CC9F0", "GAL"),
        mythic("trash_leviathan", "Trash Leviathan", 17_000, "#073B4C", "#118AB2", "#03045E", "#80ED99", "LEV")
    ]

    private static func basic(_ id: String, _ name: String, _ price: Int, _ body: String, _ lid: String, _ handle: String, _ stripe: String, _ face: String) -> CosmeticSkin {
        skin(id, name, .common, price, false, body, lid, handle, stripe, face, "#BFC7D5", "Basis-Skin mit klarer Silhouette und sauberem Look.")
    }

    private static func rare(_ id: String, _ name: String, _ price: Int, _ body: String, _ lid: String, _ handle: String, _ stripe: String, _ face: String) -> CosmeticSkin {
        skin(id, name, .rare, price, false, body, lid, handle, stripe, face, "#3A86FF", "Seltener Skin mit stärkerer Vorschau und kleinen kosmetischen Effekten.")
    }

    private static func epic(_ id: String, _ name: String, _ price: Int, _ body: String, _ lid: String, _ handle: String, _ stripe: String, _ face: String) -> CosmeticSkin {
        skin(id, name, .epic, price, true, body, lid, handle, stripe, face, "#9D4EDD", "Epischer Skin mit auffälligen Teilen, Fahrspur und Effekt-Look.")
    }

    private static func legendary(_ id: String, _ name: String, _ price: Int, _ body: String, _ lid: String, _ handle: String, _ stripe: String, _ face: String) -> CosmeticSkin {
        skin(id, name, .legendary, price, true, body, lid, handle, stripe, face, "#FFD166", "Legendärer Skin mit reaktiv wirkenden kosmetischen Details.")
    }

    private static func mythic(_ id: String, _ name: String, _ price: Int, _ body: String, _ lid: String, _ handle: String, _ stripe: String, _ face: String) -> CosmeticSkin {
        skin(id, name, .mythic, price, true, body, lid, handle, stripe, face, "#F72585", "Mythischer Skin mit hochwertiger temporärer Vorschau, Trail- und Spawn-Look.")
    }

    private static func skin(_ id: String, _ name: String, _ rarity: SkinRarity, _ price: Int, _ requiresPremium: Bool, _ body: String, _ lid: String, _ handle: String, _ stripe: String, _ face: String, _ accent: String, _ description: String) -> CosmeticSkin {
        CosmeticSkin(id: id, name: name, rarity: rarity, coinPrice: price, requiresPremium: requiresPremium, bodyHex: body, lidHex: lid, handleHex: handle, stripeHex: stripe, face: face, accentHex: accent, description: description)
    }

    public static let freeSkinIDs = Set(all.filter { $0.rarity == .free }.map(\.id))

    public static func skin(id: String) -> CosmeticSkin? {
        all.first { $0.id == id }
    }
}

public enum MatchRewardSource: String, Codable, Sendable {
    case online
    case botTraining
}

public struct MatchRewardSummary: Codable, Sendable, Equatable {
    public var matchID: String
    public var source: MatchRewardSource
    public var placement: Int
    public var eliminations: Int
    public var survivalTime: TimeInterval
    public var participationCoins: Int
    public var placementCoins: Int
    public var eliminationCoins: Int
    public var dailyRewardCoins: Int
    public var premiumBonusCoins: Int
    public var earnedCoins: Int
    public var totalBalance: Int

    public init(
        matchID: String = "",
        source: MatchRewardSource,
        placement: Int,
        eliminations: Int,
        survivalTime: TimeInterval = 0,
        participationCoins: Int,
        placementCoins: Int,
        eliminationCoins: Int,
        dailyRewardCoins: Int = 0,
        premiumBonusCoins: Int,
        earnedCoins: Int,
        totalBalance: Int
    ) {
        self.matchID = matchID
        self.source = source
        self.placement = placement
        self.eliminations = eliminations
        self.survivalTime = survivalTime
        self.participationCoins = participationCoins
        self.placementCoins = placementCoins
        self.eliminationCoins = eliminationCoins
        self.dailyRewardCoins = dailyRewardCoins
        self.premiumBonusCoins = premiumBonusCoins
        self.earnedCoins = earnedCoins
        self.totalBalance = totalBalance
    }
}

public enum CoinRewardRules {
    public static let participation = 20
    public static let perElimination = 5
    public static let maxEliminationCoins = 50
    public static let topHalf = 10
    public static let topThree = 30
    public static let win = 60
    public static let dailyCoins = 100

    public static func placementCoins(for placement: Int, totalPlayers: Int) -> Int {
        let safePlacement = max(1, placement)
        if safePlacement == 1 { return win }
        if safePlacement <= 3 { return topThree }
        if safePlacement <= max(1, totalPlayers / 2) { return topHalf }
        return 0
    }

    public static func reward(
        matchID: String = "",
        source: MatchRewardSource,
        placement: Int,
        eliminations: Int,
        totalPlayers: Int = 16,
        survivalTime: TimeInterval = 0,
        completedNormally: Bool = true,
        currentBalance: Int,
        dailyRewardCoins: Int = 0
    ) -> MatchRewardSummary {
        guard source == .online, completedNormally else {
            return MatchRewardSummary(
                matchID: matchID,
                source: source,
                placement: placement,
                eliminations: eliminations,
                survivalTime: survivalTime,
                participationCoins: 0,
                placementCoins: 0,
                eliminationCoins: 0,
                dailyRewardCoins: 0,
                premiumBonusCoins: 0,
                earnedCoins: 0,
                totalBalance: currentBalance
            )
        }

        let safeEliminations = max(0, eliminations)
        let placementReward = placementCoins(for: placement, totalPlayers: totalPlayers)
        let eliminationReward = min(maxEliminationCoins, safeEliminations * perElimination)
        let base = participation + placementReward + eliminationReward + max(0, dailyRewardCoins)
        let premiumBonus = 0
        let earned = base + premiumBonus
        return MatchRewardSummary(
            matchID: matchID,
            source: source,
            placement: placement,
            eliminations: safeEliminations,
            survivalTime: survivalTime,
            participationCoins: participation,
            placementCoins: placementReward,
            eliminationCoins: eliminationReward,
            dailyRewardCoins: max(0, dailyRewardCoins),
            premiumBonusCoins: premiumBonus,
            earnedCoins: earned,
            totalBalance: currentBalance + earned
        )
    }
}

public enum RewardService {
    public static func applyCompletedOnlineMatch(
        matchID: String,
        placement: Int,
        eliminations: Int,
        totalPlayers: Int,
        survivalTime: TimeInterval = 0,
        day: Int,
        to profile: inout PlayerProfile
    ) -> MatchRewardSummary? {
        guard !profile.rewardLedger.rewardedMatchIDs.contains(matchID) else { return nil }
        let daily = profile.rewardLedger.lastDailyRewardDay == day ? 0 : CoinRewardRules.dailyCoins
        let summary = CoinRewardRules.reward(
            matchID: matchID,
            source: .online,
            placement: placement,
            eliminations: eliminations,
            totalPlayers: totalPlayers,
            survivalTime: survivalTime,
            completedNormally: true,
            currentBalance: profile.wallet.balance,
            dailyRewardCoins: daily
        )
        profile.rewardLedger.rewardedMatchIDs.insert(matchID)
        profile.rewardLedger.completedOnlineRewardDay = day
        if daily > 0 {
            profile.rewardLedger.lastDailyRewardDay = day
        }
        profile.wallet.add(summary.earnedCoins)
        profile.stats.coinsCollected += summary.earnedCoins
        profile.stats.roundsPlayed += 1
        profile.stats.eliminations += max(0, eliminations)
        profile.stats.longestSurvival = max(profile.stats.longestSurvival, survivalTime)
        if placement == 1 {
            profile.stats.wins += 1
        }
        var storedSummary = summary
        storedSummary.totalBalance = profile.wallet.balance
        return storedSummary
    }

    public static func botTrainingSummary(placement: Int, eliminations: Int, survivalTime: TimeInterval, currentBalance: Int) -> MatchRewardSummary {
        CoinRewardRules.reward(source: .botTraining, placement: placement, eliminations: eliminations, survivalTime: survivalTime, completedNormally: true, currentBalance: currentBalance)
    }
}

public struct CursorPlayer: Codable, Identifiable, Sendable, Equatable {
    public var id: UUID
    public var name: String
    public var position: Vector2
    public var velocity: Vector2
    public var target: Vector2?
    public var radius: Double
    public var mass: Double
    public var maxSpeed: Double
    public var dashStrength: Double
    public var knockbackFactor: Double
    public var status: PlayerStatus
    public var lives: Int
    public var team: Team
    public var colorHex: String
    public var skin: CursorSkin
    public var score: Int
    public var lastDashAt: TimeInterval
    public var outOfArenaSince: TimeInterval?
    public var emote: Emote?
    public var isBot: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        position: Vector2,
        velocity: Vector2 = .zero,
        target: Vector2? = nil,
        radius: Double = GameConstants.playerRadius,
        mass: Double = 1,
        maxSpeed: Double = GameConstants.maxSpeed,
        dashStrength: Double = GameConstants.dashStrength,
        knockbackFactor: Double = GameConstants.knockbackFactor,
        status: PlayerStatus = .lobby,
        lives: Int = 3,
        team: Team = .none,
        colorHex: String = "#4CC9F0",
        skin: CursorSkin = .classicArrow,
        score: Int = 0,
        lastDashAt: TimeInterval = -999,
        outOfArenaSince: TimeInterval? = nil,
        emote: Emote? = nil,
        isBot: Bool = false
    ) {
        self.id = id
        self.name = name
        self.position = position
        self.velocity = velocity
        self.target = target
        self.radius = radius
        self.mass = mass
        self.maxSpeed = maxSpeed
        self.dashStrength = dashStrength
        self.knockbackFactor = knockbackFactor
        self.status = status
        self.lives = lives
        self.team = team
        self.colorHex = colorHex
        self.skin = skin
        self.score = score
        self.lastDashAt = lastDashAt
        self.outOfArenaSince = outOfArenaSince
        self.emote = emote
        self.isBot = isBot
    }
}

public struct WorldDefinition: Codable, Identifiable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var kind: WorldKind
    public var mode: GameMode
    public var arenaRadius: Double
    public var minArenaRadius: Double
    public var maxPlayers: Int
    public var isPublic: Bool
    public var region: String
    public var safeZones: [SafeZone]
    public var gravityChangeInterval: TimeInterval

    public init(
        id: String,
        name: String,
        kind: WorldKind,
        mode: GameMode,
        arenaRadius: Double,
        minArenaRadius: Double,
        maxPlayers: Int,
        isPublic: Bool = true,
        region: String = "local",
        safeZones: [SafeZone] = [],
        gravityChangeInterval: TimeInterval = 12
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.mode = mode
        self.arenaRadius = arenaRadius
        self.minArenaRadius = minArenaRadius
        self.maxPlayers = maxPlayers
        self.isPublic = isPublic
        self.region = region
        self.safeZones = safeZones
        self.gravityChangeInterval = gravityChangeInterval
    }

    public static let defaults: [WorldDefinition] = [
        .init(id: "classic", name: "Classic Circle", kind: .classicCircle, mode: .battleRoyale, arenaRadius: 520, minArenaRadius: 180, maxPlayers: 16),
        .init(id: "islands", name: "Moving Islands", kind: .movingIslands, mode: .battleRoyale, arenaRadius: 560, minArenaRadius: 220, maxPlayers: 12, safeZones: [
            SafeZone(center: .init(x: -180, y: 0), radius: 170),
            SafeZone(center: .init(x: 180, y: 0), radius: 170),
            SafeZone(center: .init(x: 0, y: 210), radius: 150)
        ]),
        .init(id: "gravity", name: "Gravity Chaos", kind: .gravityChaos, mode: .battleRoyale, arenaRadius: 520, minArenaRadius: 200, maxPlayers: 12),
        .init(id: "hub", name: "Peaceful Hub", kind: .peacefulHub, mode: .battleRoyale, arenaRadius: 620, minArenaRadius: 620, maxPlayers: 32)
    ]
}

public struct SafeZone: Codable, Sendable, Equatable {
    public var center: Vector2
    public var radius: Double

    public init(center: Vector2, radius: Double) {
        self.center = center
        self.radius = radius
    }
}

public struct WorldInfo: Codable, Identifiable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var mode: GameMode
    public var kind: WorldKind
    public var playerCount: Int
    public var maxPlayers: Int
    public var isPublic: Bool
    public var code: String?
    public var region: String
    public var phase: RoundPhase

    public init(id: String, name: String, mode: GameMode, kind: WorldKind, playerCount: Int, maxPlayers: Int, isPublic: Bool, code: String?, region: String, phase: RoundPhase) {
        self.id = id
        self.name = name
        self.mode = mode
        self.kind = kind
        self.playerCount = playerCount
        self.maxPlayers = maxPlayers
        self.isPublic = isPublic
        self.code = code
        self.region = region
        self.phase = phase
    }
}

public enum GameConstants {
    public static let playerRadius = 18.0
    public static let maxSpeed = 360.0
    public static let acceleration = 1550.0
    public static let friction = 8.0
    public static let dashStrength = 720.0
    public static let dashCooldown = 1.1
    public static let knockbackFactor = 0.7
    public static let maxImpulse = 520.0
    public static let eliminationGrace = 2.0
    public static let snapshotRate = 20.0
    public static let roundDuration = 180.0
}
