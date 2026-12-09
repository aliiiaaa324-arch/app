import SceneKit
import SwiftUI

struct ContentView: View {
    @StateObject private var game = GameController()

    var body: some View {
        ZStack {
            SceneView(
                scene: game.scene,
                pointOfView: game.cameraNode,
                options: [.rendersContinuously],
                preferredFramesPerSecond: 60,
                antialiasingMode: .multisampling4X,
                delegate: game
            )
            .ignoresSafeArea()

            switch game.phase {
            case .title: TitleCard(best: game.best) { game.start() }
            case .playing: HUD(game: game)
            case .over: OverCard(score: game.score, best: game.best) { game.start() }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            // Used by the screenshot job: start driving straight away.
            if ProcessInfo.processInfo.arguments.contains("-demo") {
                game.start()
                game.throttle = true
            }
        }
    }
}

// MARK: - In-game HUD and controls

private struct HUD: View {
    @ObservedObject var game: GameController

    var body: some View {
        VStack {
            HStack(spacing: 12) {
                Stat(title: "الحلقات", value: "\(game.score)")
                Spacer()
                Stat(title: "الوقت", value: "\(game.timeLeft)")
                    .foregroundStyle(game.timeLeft <= 10 ? Color.red : Color.white)
                Spacer()
                Stat(title: "كم/س", value: "\(game.speedKmh)")
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)

            Spacer()

            HStack(alignment: .bottom) {
                HStack(spacing: 18) {
                    HoldButton(symbol: "arrow.left", size: 84) { game.left = $0 }
                    HoldButton(symbol: "arrow.right", size: 84) { game.right = $0 }
                }
                Spacer()
                HStack(alignment: .bottom, spacing: 18) {
                    HoldButton(symbol: "arrow.down", size: 74) { game.brake = $0 }
                    HoldButton(symbol: "arrow.up", size: 96) { game.throttle = $0 }
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 22)
        }
    }
}

private struct Stat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Text(title).font(.caption.bold()).opacity(0.8)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 14))
    }
}

/// A round button that reports when a finger goes down and comes up.
private struct HoldButton: View {
    let symbol: String
    let size: CGFloat
    let onChange: (Bool) -> Void
    @State private var pressed = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.38, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(.white.opacity(pressed ? 0.4 : 0.16)))
            .overlay(Circle().stroke(.white.opacity(0.55), lineWidth: 2))
            .scaleEffect(pressed ? 0.92 : 1)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !pressed { pressed = true; onChange(true) }
                    }
                    .onEnded { _ in
                        pressed = false
                        onChange(false)
                    }
            )
    }
}

// MARK: - Title and game-over cards

private struct TitleCard: View {
    let best: Int
    let play: () -> Void

    var body: some View {
        Card {
            Image("Logo")
                .resizable()
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 22))
            Text("سباق الغروب").font(.system(size: 40, weight: .black, design: .rounded))
            Text("سق في المدينة واجمع الحلقات الذهبية قبل ما يخلص الوقت")
                .multilineTextAlignment(.center)
                .opacity(0.85)
            if best > 0 { Text("أفضل نتيجة: \(best)").font(.headline) }
            PlayButton(title: "ابدأ", action: play)
        }
    }
}

private struct OverCard: View {
    let score: Int
    let best: Int
    let again: () -> Void

    var body: some View {
        Card {
            Text("خلص الوقت").font(.system(size: 36, weight: .black, design: .rounded))
            Text("\(score)").font(.system(size: 72, weight: .heavy, design: .rounded))
            Text(score >= best && score > 0 ? "رقم قياسي جديد!" : "أفضل نتيجة: \(best)")
                .font(.headline)
            PlayButton(title: "العب مرة ثانية", action: again)
        }
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 14) { content }
            .foregroundStyle(.white)
            .padding(28)
            .frame(maxWidth: 440)
            .background(.ultraThinMaterial.opacity(0.9), in: RoundedRectangle(cornerRadius: 28))
            .background(Color(red: 0.2, green: 0.06, blue: 0.3).opacity(0.55), in: RoundedRectangle(cornerRadius: 28))
            .padding()
    }
}

private struct PlayButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title2.bold())
                .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 0.95, green: 0.2, blue: 0.45))
    }
}
