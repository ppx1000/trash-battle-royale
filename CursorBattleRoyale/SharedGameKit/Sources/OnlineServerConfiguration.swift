import Foundation

public enum OnlineServerConfiguration {
    public static let defaultPort: UInt16 = 8080
    public static let defaultServerURLString = "ws://127.0.0.1:8080"
    public static let environmentURLKey = "TRASH_BATTLE_SERVER_URL"

    public static var configuredServerURLString: String {
        let value = ProcessInfo.processInfo.environment[environmentURLKey]?.trimmingCharacters(in: .whitespacesAndNewlines)
        return value?.isEmpty == false ? value! : defaultServerURLString
    }
}
