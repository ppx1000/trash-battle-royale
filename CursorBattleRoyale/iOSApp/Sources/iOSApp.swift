#if canImport(SwiftUI) && canImport(SpriteKit) && canImport(UIKit)
import SpriteKit
import SwiftUI
import UIKit
#if !IOS_RUNNER
import SharedGameKit
#endif

public struct CursorBattleRoyaleIOSRoot: View {
    @StateObject private var model = TouchGameModel()

    public init(serverURLString: String = OnlineServerConfiguration.defaultServerURLString) {
        _model = StateObject(wrappedValue: TouchGameModel(serverURLString: serverURLString))
    }

    public var body: some View {
        ZStack {
            SpriteView(scene: TouchCursorScene(model: model))
                .ignoresSafeArea()

            VStack {
                HStack {
                    IOSStatusPill(snapshot: model.snapshot)
                    IOSTextPill(text: model.statusText)
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)

                Spacer()

                HStack(alignment: .bottom) {
                    TouchJoystick { direction in
                        model.setMoveDirection(direction)
                    }
                    .padding(.leading, 22)
                    .padding(.bottom, 18)

                    Spacer()

                    Button {
                        model.dash()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(.orange.opacity(0.92))
                                .overlay(Circle().stroke(.white.opacity(0.85), lineWidth: 3))
                                .shadow(color: .orange.opacity(0.32), radius: 12)
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 30, weight: .heavy))
                                .foregroundStyle(.white)
                        }
                        .frame(width: 86, height: 86)
                    }
                    .padding(.trailing, 26)
                    .padding(.bottom, 24)
                }
            }
        }
    }
}

private struct IOSStatusPill: View {
    let snapshot: WorldSnapshot?

    var body: some View {
        let alive = snapshot?.players.filter { $0.status == .alive }.count ?? 0
        Text("Spieler: \(alive)")
            .font(.system(size: 15, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(.black.opacity(0.46), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.16), lineWidth: 1))
    }
}

private struct IOSTextPill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(.black.opacity(0.46), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.16), lineWidth: 1))
    }
}

private struct TouchJoystick: View {
    var onChange: (Vector2) -> Void
    @State private var knobOffset: CGSize = .zero
    private let radius: CGFloat = 66
    private let knobRadius: CGFloat = 34

    var body: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.16))
                .overlay(Circle().stroke(.white.opacity(0.34), lineWidth: 3))
            ForEach(0..<4, id: \.self) { index in
                Image(systemName: "chevron.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.34))
                    .offset(y: -48)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
            Circle()
                .fill(.white.opacity(0.42))
                .overlay(Circle().stroke(.white.opacity(0.76), lineWidth: 2))
                .frame(width: knobRadius * 2, height: knobRadius * 2)
                .offset(knobOffset)
                .shadow(color: .black.opacity(0.25), radius: 8, y: 5)
        }
        .frame(width: radius * 2, height: radius * 2)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let clamped = clampedOffset(value.translation)
                    knobOffset = clamped
                    onChange(Vector2(x: clamped.width / radius, y: -clamped.height / radius))
                }
                .onEnded { _ in
                    knobOffset = .zero
                    onChange(.zero)
                }
        )
    }

    private func clampedOffset(_ translation: CGSize) -> CGSize {
        let length = max(0.001, sqrt(translation.width * translation.width + translation.height * translation.height))
        guard length > radius else { return translation }
        let scale = radius / length
        return CGSize(width: translation.width * scale, height: translation.height * scale)
    }
}

@MainActor
public final class TouchGameModel: ObservableObject {
    @Published public var snapshot: WorldSnapshot?
    @Published public var statusText = "Verbinden..."
    public let profile = PlayerProfile(name: UIDevice.current.name, skin: .classicArrow)
    private let serverURLString: String
    private var task: URLSessionWebSocketTask?
    private var worlds: [WorldInfo] = []
    private var activeWorldID = "classic"
    private var sequence = 0
    private var lastTarget: Vector2?
    private var moveDirection = Vector2.zero
    private var lastContinuousInputAt: TimeInterval = 0
    private var inputTimer: Timer?
    private var pingTimer: Timer?

    public init(serverURLString: String = OnlineServerConfiguration.defaultServerURLString) {
        self.serverURLString = serverURLString
        connect()
        inputTimer = Timer.scheduledTimer(withTimeInterval: 1 / 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.sendContinuousMovement(now: Date().timeIntervalSince1970)
            }
        }
    }

    public func move(to target: Vector2?) {
        lastTarget = target
        sequence += 1
        send(.playerInput(PlayerInputMessage(sequence: sequence, target: target)))
    }

    public func setMoveDirection(_ direction: Vector2) {
        moveDirection = direction.length > 0.04 ? direction.clamped(max: 1) : .zero
        if moveDirection == .zero {
            move(to: nil)
        }
    }

    public func dash() {
        sequence += 1
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        send(.playerInput(PlayerInputMessage(sequence: sequence, target: lastTarget, moveDirection: moveDirection, wantsDash: true)))
    }

    private func connect() {
        guard let url = URL(string: serverURLString) else {
            statusText = "Serveradresse falsch"
            return
        }
        statusText = "Online..."
        task = URLSession.shared.webSocketTask(with: url)
        task?.resume()
        receiveLoop()
        send(.connectRequest(ConnectRequest(profile: profile)))
        startPing()
    }

    private func joinDefaultWorld() {
        let world = worlds.first(where: { $0.id == activeWorldID }) ?? worlds.first
        guard let world else {
            statusText = "Keine Welt"
            return
        }
        activeWorldID = world.id
        send(.joinWorldRequest(JoinWorldRequest(worldID: world.id, code: world.code)))
        statusText = "Welt: \(world.name)"
    }

    private func sendContinuousMovement(now: TimeInterval) {
        guard moveDirection.length > 0 else { return }
        guard now - lastContinuousInputAt >= 1 / 30 else { return }
        guard let player = snapshot?.players.first(where: { $0.id == profile.id }) else { return }
        lastContinuousInputAt = now
        sequence += 1
        let target = player.position + moveDirection.normalized() * 480
        lastTarget = target
        send(.playerInput(PlayerInputMessage(sequence: sequence, target: target, moveDirection: moveDirection)))
    }

    private func send(_ envelope: NetworkEnvelope) {
        guard let text = try? NetworkCodec.encode(envelope) else { return }
        task?.send(.string(text)) { [weak self] error in
            guard let error else { return }
            Task { @MainActor in
                self?.statusText = "Getrennt"
                print("WebSocket send failed: \(error.localizedDescription)")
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
                    self.statusText = "Getrennt"
                    self.task = nil
                    print("WebSocket receive failed: \(error.localizedDescription)")
                }
            }
        }
    }

    private func handle(_ text: String) {
        guard let envelope = try? NetworkCodec.decode(text) else { return }
        switch envelope {
        case .connectResponse(let response):
            worlds = response.worlds
            joinDefaultWorld()
        case .worldSnapshot(let snapshot):
            self.snapshot = snapshot
        case .pong(let pong):
            statusText = "Online \(Int((Date().timeIntervalSince1970 - pong.sentAt) * 1000)) ms"
        case .error(let error):
            statusText = error.message
        default:
            break
        }
    }

    private func startPing() {
        pingTimer?.invalidate()
        pingTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.send(.ping(PingMessage(sentAt: Date().timeIntervalSince1970)))
            }
        }
    }
}

public final class TouchCursorScene: SKScene {
    private weak var model: TouchGameModel?
    private var nodesByID: [UUID: SKShapeNode] = [:]
    private var arenaNode: SKShapeNode?
    private var arenaNodeRadius: Double?
    private var lastTapAt: TimeInterval = 0

    public init(model: TouchGameModel) {
        self.model = model
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.08, alpha: 1)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if touches.count > 1 || Date().timeIntervalSince1970 - lastTapAt < 0.28 {
            model?.dash()
        }
        lastTapAt = Date().timeIntervalSince1970
        updateTarget(touches)
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        updateTarget(touches)
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        model?.move(to: nil)
    }

    public override func update(_ currentTime: TimeInterval) {
        guard let snapshot = model?.snapshot else { return }
        let arena: SKShapeNode
        if let existing = arenaNode, arenaNodeRadius == snapshot.arenaRadius {
            arena = existing
        } else {
            arenaNode?.removeFromParent()
            arena = SKShapeNode(circleOfRadius: snapshot.arenaRadius)
            arena.name = "arena"
            arena.strokeColor = .white
            arena.fillColor = UIColor.white.withAlphaComponent(0.04)
            arena.lineWidth = 3
            arena.zPosition = -10
            addChild(arena)
            arenaNode = arena
            arenaNodeRadius = snapshot.arenaRadius
        }
        arena.position = CGPoint(x: frame.midX, y: frame.midY)
        for player in snapshot.players {
            let node = nodesByID[player.id] ?? SKShapeNode(circleOfRadius: player.radius)
            if node.parent == nil {
                node.fillColor = UIColor(hex: player.colorHex)
                node.strokeColor = .white
                node.lineWidth = 2
                addChild(node)
            }
            let visualOffset = player.id == model?.profile.id ? CGPoint(x: 18, y: 24) : .zero
            node.position = CGPoint(x: frame.midX + player.position.x + visualOffset.x, y: frame.midY + player.position.y + visualOffset.y)
            nodesByID[player.id] = node
        }
    }

    private func updateTarget(_ touches: Set<UITouch>) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)
        model?.move(to: Vector2(x: p.x - frame.midX, y: p.y - frame.midY))
    }
}

private extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.replacingOccurrences(of: "#", with: "")
        let value = Int(cleaned, radix: 16) ?? 0x4CC9F0
        self.init(red: CGFloat((value >> 16) & 0xFF) / 255, green: CGFloat((value >> 8) & 0xFF) / 255, blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }
}
#else
public struct CursorBattleRoyaleIOSRoot {
    public init() {}
}
#endif
