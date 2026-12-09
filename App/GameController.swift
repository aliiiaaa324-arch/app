import SceneKit
import SwiftUI
import UIKit

/// Runs the driving game: builds the city, moves the car every frame,
/// follows it with the camera and keeps score.
final class GameController: NSObject, ObservableObject, SCNSceneRendererDelegate {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    @Published private(set) var score = 0
    @Published private(set) var timeLeft = GameController.roundLength
    @Published private(set) var speedKmh = 0
    @Published private(set) var best = UserDefaults.standard.integer(forKey: "best")
    @Published private(set) var phase: Phase = .title

    enum Phase { case title, playing, over }

    // Input, set by the on-screen buttons.
    var left = false
    var right = false
    var throttle = false
    var brake = false

    static let roundLength = 90
    private let half: Float = 218
    private let blockSpacing: Float = 40
    private let blockHalf: Float = 14

    private let car = SCNNode()
    private var wheels: [SCNNode] = []
    private var coins: [SCNNode] = []
    private var blocks: [(x: Float, z: Float)] = []
    private let sunLight = SCNNode()

    private var speed: Float = 0
    private var heading: Float = 0
    private var lastTime: TimeInterval = 0
    private var elapsed: Double = 0
    private var running = false

    override init() {
        super.init()
        buildScene()
        resetCar()
    }

    // MARK: - Game flow

    func start() {
        score = 0
        timeLeft = Self.roundLength
        elapsed = 0
        speed = 0
        resetCar()
        for coin in coins { placeCoin(coin) }
        running = true
        phase = .playing
    }

    private func finish() {
        running = false
        speed = 0
        if score > best {
            best = score
            UserDefaults.standard.set(score, forKey: "best")
        }
        phase = .over
    }

    private func resetCar() {
        heading = 0
        car.position = SCNVector3(20, 0, 20)
        car.eulerAngles = SCNVector3(0, heading, 0)
        placeCamera(snap: true)
    }

    // MARK: - Frame update

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt = Float(lastTime == 0 ? 0 : min(time - lastTime, 1.0 / 20.0))
        lastTime = time
        guard dt > 0 else { return }

        if running {
            drive(dt)
            collectCoins()
            elapsed += Double(dt)
            let remaining = max(0, Self.roundLength - Int(elapsed))
            let kmh = Int(abs(speed) * 3.6)
            if remaining != timeLeft || kmh != speedKmh {
                DispatchQueue.main.async {
                    self.timeLeft = remaining
                    self.speedKmh = kmh
                    if remaining == 0 && self.running { self.finish() }
                }
            }
        }
        placeCamera(snap: false, dt: dt)
        sunLight.position = SCNVector3(car.position.x + 40, 60, car.position.z + 30)
    }

    private func drive(_ dt: Float) {
        if throttle {
            speed += (speed < 0 ? 60 : 26) * dt
        } else if brake {
            speed -= (speed > 0 ? 55 : 14) * dt
        } else {
            speed -= speed * 0.9 * dt
            if abs(speed) < 0.2 { speed = 0 }
        }
        speed = min(max(speed, -14), 58)

        let steer: Float = (right ? 1 : 0) - (left ? 1 : 0)
        let grip = min(abs(speed) / 10, 1)
        heading -= steer * 1.9 * grip * dt * (speed < 0 ? -1 : 1)

        let fwd = forward()
        var next = car.position
        next.x += fwd.x * speed * dt
        next.z += fwd.z * speed * dt
        next.x = min(max(next.x, -half), half)
        next.z = min(max(next.z, -half), half)

        if hitsBlock(x: next.x, z: next.z) {
            speed = -speed * 0.3
            DispatchQueue.main.async { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
        } else {
            car.position = next
        }
        car.eulerAngles = SCNVector3(0, heading, 0)

        let spin = speed * dt / 0.38
        for wheel in wheels { wheel.eulerAngles.x -= spin }
    }

    private func hitsBlock(x: Float, z: Float) -> Bool {
        let r = blockHalf + 1.3
        for b in blocks where abs(x - b.x) < r && abs(z - b.z) < r { return true }
        return false
    }

    private func collectCoins() {
        let p = car.position
        for coin in coins {
            let dx = coin.position.x - p.x, dz = coin.position.z - p.z
            if dx * dx + dz * dz < 7 {
                placeCoin(coin)
                DispatchQueue.main.async {
                    self.score += 1
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
        }
    }

    private func forward() -> SCNVector3 {
        SCNVector3(-sin(heading), 0, -cos(heading))
    }

    private func placeCamera(snap: Bool, dt: Float = 0) {
        let fwd = forward()
        let p = car.position
        let back: Float = 9 + abs(speed) * 0.06
        let target = SCNVector3(p.x - fwd.x * back, 4.2, p.z - fwd.z * back)
        if snap {
            cameraNode.position = target
        } else {
            let k = min(1, dt * 5)
            var c = cameraNode.position
            c.x += (target.x - c.x) * k
            c.y += (target.y - c.y) * k
            c.z += (target.z - c.z) * k
            cameraNode.position = c
        }
        cameraNode.look(at: SCNVector3(p.x + fwd.x * 5, 1.2, p.z + fwd.z * 5))
    }

    // MARK: - World

    private func buildScene() {
        let sky = World.skyImage()
        scene.background.contents = sky
        scene.lightingEnvironment.contents = sky
        scene.lightingEnvironment.intensity = 1.2
        scene.fogStartDistance = 90
        scene.fogEndDistance = 330
        scene.fogColor = World.horizon

        let camera = SCNCamera()
        camera.zNear = 0.3
        camera.zFar = 700
        camera.fieldOfView = 68
        camera.wantsHDR = true
        camera.bloomIntensity = 0.7
        camera.bloomThreshold = 0.75
        camera.bloomBlurRadius = 10
        camera.vignettingIntensity = 0.4
        camera.vignettingPower = 0.6
        cameraNode.camera = camera
        scene.rootNode.addChildNode(cameraNode)

        let sun = SCNLight()
        sun.type = .directional
        sun.color = UIColor(red: 1, green: 0.72, blue: 0.52, alpha: 1)
        sun.intensity = 1500
        sun.castsShadow = true
        sun.shadowMode = .forward
        sun.shadowRadius = 4
        sun.shadowSampleCount = 8
        sun.shadowColor = UIColor(white: 0, alpha: 0.55)
        sun.orthographicScale = 70
        sun.zFar = 200
        sun.shadowMapSize = CGSize(width: 2048, height: 2048)
        sunLight.light = sun
        sunLight.eulerAngles = SCNVector3(-0.55, 0.95, 0)
        scene.rootNode.addChildNode(sunLight)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(red: 0.55, green: 0.42, blue: 0.75, alpha: 1)
        ambient.intensity = 380
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        World.addGround(to: scene.rootNode, half: half, spacing: blockSpacing)
        blocks = World.addCity(to: scene.rootNode, spacing: blockSpacing, blockHalf: blockHalf)

        wheels = World.buildCar(into: car)
        scene.rootNode.addChildNode(car)

        let coinTemplate = World.coin()
        for _ in 0..<30 {
            let coin = coinTemplate.clone()
            coin.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 2)))
            placeCoin(coin)
            scene.rootNode.addChildNode(coin)
            coins.append(coin)
        }
    }

    private func placeCoin(_ coin: SCNNode) {
        let road = Float(Int.random(in: -5...4)) * blockSpacing + 20
        let along = Float.random(in: -half + 6 ... half - 6)
        coin.position = Bool.random() ? SCNVector3(road, 1.4, along) : SCNVector3(along, 1.4, road)
    }
}
