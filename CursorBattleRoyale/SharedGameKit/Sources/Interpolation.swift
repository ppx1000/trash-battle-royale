import Foundation

public struct SnapshotBuffer: Sendable {
    private var snapshots: [WorldSnapshot] = []
    public var interpolationDelay: TimeInterval = 0.1
    public var extrapolationLimit: TimeInterval = 0.2

    public init() {}

    public mutating func push(_ snapshot: WorldSnapshot) {
        snapshots.append(snapshot)
        snapshots.sort { $0.serverTime < $1.serverTime }
        if snapshots.count > 12 {
            snapshots.removeFirst(snapshots.count - 12)
        }
    }

    public func interpolatedPlayers(renderTime: TimeInterval) -> [CursorPlayer] {
        let targetTime = renderTime - interpolationDelay
        guard !snapshots.isEmpty else { return [] }
        guard snapshots.count >= 2 else {
            return extrapolated(from: snapshots[0], at: targetTime)
        }

        var previous = snapshots[0]
        for next in snapshots.dropFirst() {
            if previous.serverTime <= targetTime, targetTime <= next.serverTime {
                let span = max(0.001, next.serverTime - previous.serverTime)
                let t = ((targetTime - previous.serverTime) / span).clamped(0...1)
                return interpolate(from: previous, to: next, t: t)
            }
            previous = next
        }

        return extrapolated(from: snapshots.last!, at: targetTime)
    }

    private func interpolate(from a: WorldSnapshot, to b: WorldSnapshot, t: Double) -> [CursorPlayer] {
        var byID = Dictionary(uniqueKeysWithValues: a.players.map { ($0.id, $0) })
        for next in b.players {
            if var current = byID[next.id] {
                current.position = current.position + (next.position - current.position) * t
                current.velocity = current.velocity + (next.velocity - current.velocity) * t
                current.status = next.status
                current.emote = next.emote
                byID[next.id] = current
            } else {
                byID[next.id] = next
            }
        }
        return Array(byID.values)
    }

    private func extrapolated(from snapshot: WorldSnapshot, at targetTime: TimeInterval) -> [CursorPlayer] {
        let dt = (targetTime - snapshot.serverTime).clamped(0...extrapolationLimit)
        return snapshot.players.map { player in
            var copy = player
            copy.position = copy.position + copy.velocity * dt
            return copy
        }
    }
}
