import SceneKit
import UIKit

/// Builds the pieces of the sunset city: sky, ground, buildings, palms, car and coins.
enum World {
    static let horizon = UIColor(red: 1.0, green: 0.55, blue: 0.42, alpha: 1)

    private static let palette: [UIColor] = [
        UIColor(red: 0.98, green: 0.62, blue: 0.70, alpha: 1),
        UIColor(red: 0.45, green: 0.85, blue: 0.82, alpha: 1),
        UIColor(red: 1.00, green: 0.80, blue: 0.62, alpha: 1),
        UIColor(red: 0.74, green: 0.66, blue: 0.95, alpha: 1),
        UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1),
        UIColor(red: 0.55, green: 0.70, blue: 0.98, alpha: 1),
    ]

    // MARK: Sky

    /// An equirectangular gradient with a low sun, used as background and lighting.
    static func skyImage() -> UIImage {
        let size = CGSize(width: 1024, height: 512)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let colors = [
                UIColor(red: 0.10, green: 0.04, blue: 0.24, alpha: 1).cgColor,
                UIColor(red: 0.52, green: 0.16, blue: 0.48, alpha: 1).cgColor,
                horizon.cgColor,
                UIColor(red: 0.22, green: 0.10, blue: 0.26, alpha: 1).cgColor,
            ]
            let space = CGColorSpaceCreateDeviceRGB()
            if let g = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.32, 0.5, 0.62]) {
                cg.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            for (r, a) in [(90.0, 0.12), (60.0, 0.25), (38.0, 1.0)] {
                UIColor(red: 1, green: 0.85, blue: 0.55, alpha: a).setFill()
                cg.fillEllipse(in: CGRect(x: 512 - r, y: 236 - r, width: r * 2, height: r * 2))
            }
        }
    }

    private static func windowTexture() -> UIImage {
        let size = CGSize(width: 128, height: 128)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            for row in 0..<8 {
                for col in 0..<8 {
                    let lit = Int.random(in: 0..<10) < 4
                    (lit ? UIColor(red: 1, green: 0.8, blue: 0.5, alpha: 1) : UIColor(white: 0.06, alpha: 1)).setFill()
                    ctx.fill(CGRect(x: col * 16 + 4, y: row * 16 + 3, width: 8, height: 10))
                }
            }
        }
    }

    // MARK: Ground and city

    static func addGround(to root: SCNNode, half: Float, spacing: Float) {
        let plane = SCNPlane(width: CGFloat(half * 2 + 400), height: CGFloat(half * 2 + 400))
        plane.firstMaterial?.diffuse.contents = UIColor(red: 0.17, green: 0.15, blue: 0.22, alpha: 1)
        plane.firstMaterial?.roughness.contents = 0.85
        let ground = SCNNode(geometry: plane)
        ground.eulerAngles.x = -.pi / 2
        root.addChildNode(ground)

        let lineMaterial = SCNMaterial()
        lineMaterial.diffuse.contents = UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        lineMaterial.emission.contents = UIColor(red: 0.5, green: 0.4, blue: 0.15, alpha: 1)
        for k in -5...4 {
            let c = Float(k) * spacing + 20
            let along = SCNBox(width: 0.3, height: 0.02, length: CGFloat(half * 2), chamferRadius: 0)
            along.materials = [lineMaterial]
            let a = SCNNode(geometry: along)
            a.position = SCNVector3(c, 0.02, 0)
            root.addChildNode(a)
            let across = SCNBox(width: CGFloat(half * 2), height: 0.02, length: 0.3, chamferRadius: 0)
            across.materials = [lineMaterial]
            let b = SCNNode(geometry: across)
            b.position = SCNVector3(0, 0.02, c)
            root.addChildNode(b)
        }
    }

    /// Adds one city block per grid cell and returns the block centres for collisions.
    static func addCity(to root: SCNNode, spacing: Float, blockHalf: Float) -> [(x: Float, z: Float)] {
        var centres: [(x: Float, z: Float)] = []
        let windows = windowTexture()
        let palm = palmTree()

        let walk = SCNMaterial()
        walk.diffuse.contents = UIColor(red: 0.55, green: 0.49, blue: 0.60, alpha: 1)

        for i in -5...5 {
            for j in -5...5 {
                let x = Float(i) * spacing, z = Float(j) * spacing
                centres.append((x, z))

                let pad = SCNBox(width: CGFloat(blockHalf * 2), height: 0.25,
                                 length: CGFloat(blockHalf * 2), chamferRadius: 0.1)
                pad.materials = [walk]
                let padNode = SCNNode(geometry: pad)
                padNode.position = SCNVector3(x, 0.125, z)
                root.addChildNode(padNode)

                let w = Float.random(in: 12...22), d = Float.random(in: 12...22)
                let tall = (i == 0 && j == -2) ? Float(90) : Float.random(in: 10...55)
                let box = SCNBox(width: CGFloat(w), height: CGFloat(tall), length: CGFloat(d), chamferRadius: 0.4)
                let m = SCNMaterial()
                m.lightingModel = .physicallyBased
                m.diffuse.contents = palette.randomElement()
                m.roughness.contents = 0.6
                m.emission.contents = windows
                m.emission.intensity = 0.9
                m.emission.wrapS = .repeat
                m.emission.wrapT = .repeat
                m.emission.contentsTransform = SCNMatrix4MakeScale(max(w, d) / 6, tall / 6, 1)
                box.materials = [m]
                let building = SCNNode(geometry: box)
                building.position = SCNVector3(x + Float.random(in: -1.5...1.5), tall / 2 + 0.25, z + Float.random(in: -1.5...1.5))
                building.castsShadow = true
                root.addChildNode(building)

                for (cx, cz) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] where Bool.random() {
                    let p = palm.clone()
                    p.position = SCNVector3(x + Float(cx) * (blockHalf - 1.2), 0.25, z + Float(cz) * (blockHalf - 1.2))
                    p.eulerAngles.y = Float.random(in: 0...(2 * .pi))
                    root.addChildNode(p)
                }
            }
        }
        return centres
    }

    private static func palmTree() -> SCNNode {
        let node = SCNNode()
        let trunk = SCNCylinder(radius: 0.28, height: 8)
        trunk.firstMaterial?.diffuse.contents = UIColor(red: 0.42, green: 0.28, blue: 0.22, alpha: 1)
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position = SCNVector3(0, 4, 0)
        node.addChildNode(trunkNode)

        let leaf = SCNBox(width: 0.9, height: 0.08, length: 4.2, chamferRadius: 0.04)
        leaf.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.45, blue: 0.32, alpha: 1)
        for k in 0..<7 {
            let holder = SCNNode()
            holder.position = SCNVector3(0, 8, 0)
            holder.eulerAngles.y = Float(k) * (2 * .pi / 7)
            let l = SCNNode(geometry: leaf)
            l.position = SCNVector3(0, -0.5, 1.9)
            l.eulerAngles.x = 0.35
            holder.addChildNode(l)
            node.addChildNode(holder)
        }
        return node
    }

    // MARK: Car and coins

    /// Builds the car under `car` and returns the wheel nodes to spin.
    static func buildCar(into car: SCNNode) -> [SCNNode] {
        let paint = SCNMaterial()
        paint.lightingModel = .physicallyBased
        paint.diffuse.contents = UIColor(red: 0.95, green: 0.18, blue: 0.42, alpha: 1)
        paint.metalness.contents = 0.7
        paint.roughness.contents = 0.25

        let body = SCNBox(width: 2.0, height: 0.6, length: 4.2, chamferRadius: 0.25)
        body.materials = [paint]
        let bodyNode = SCNNode(geometry: body)
        bodyNode.position = SCNVector3(0, 0.75, 0)
        car.addChildNode(bodyNode)

        let glass = SCNMaterial()
        glass.lightingModel = .physicallyBased
        glass.diffuse.contents = UIColor(red: 0.08, green: 0.06, blue: 0.14, alpha: 1)
        glass.metalness.contents = 0.9
        glass.roughness.contents = 0.1
        let cabin = SCNBox(width: 1.7, height: 0.55, length: 2.0, chamferRadius: 0.22)
        cabin.materials = [glass]
        let cabinNode = SCNNode(geometry: cabin)
        cabinNode.position = SCNVector3(0, 1.28, 0.25)
        car.addChildNode(cabinNode)

        let head = SCNMaterial()
        head.emission.contents = UIColor(red: 1, green: 0.95, blue: 0.8, alpha: 1)
        let tail = SCNMaterial()
        tail.emission.contents = UIColor(red: 1, green: 0.1, blue: 0.2, alpha: 1)
        for side: Float in [-0.65, 0.65] {
            let h = SCNBox(width: 0.45, height: 0.16, length: 0.06, chamferRadius: 0.03)
            h.materials = [head]
            let hn = SCNNode(geometry: h)
            hn.position = SCNVector3(side, 0.8, -2.11)
            car.addChildNode(hn)
            let t = SCNBox(width: 0.5, height: 0.14, length: 0.06, chamferRadius: 0.03)
            t.materials = [tail]
            let tn = SCNNode(geometry: t)
            tn.position = SCNVector3(side, 0.85, 2.11)
            car.addChildNode(tn)
        }

        let beam = SCNLight()
        beam.type = .spot
        beam.color = UIColor(red: 1, green: 0.95, blue: 0.85, alpha: 1)
        beam.intensity = 900
        beam.spotInnerAngle = 20
        beam.spotOuterAngle = 55
        beam.attenuationEndDistance = 30
        let beamNode = SCNNode()
        beamNode.light = beam
        beamNode.position = SCNVector3(0, 1, -2.2)
        beamNode.eulerAngles.x = -0.15
        car.addChildNode(beamNode)

        let tyre = SCNCylinder(radius: 0.38, height: 0.32)
        tyre.firstMaterial?.diffuse.contents = UIColor(white: 0.08, alpha: 1)
        var wheels: [SCNNode] = []
        for (x, z) in [(-1.0, -1.35), (1.0, -1.35), (-1.0, 1.35), (1.0, 1.35)] as [(Float, Float)] {
            let axle = SCNNode()
            axle.position = SCNVector3(x, 0.38, z)
            let t = SCNNode(geometry: tyre)
            t.eulerAngles.z = .pi / 2
            axle.addChildNode(t)
            let hub = SCNBox(width: 0.34, height: 0.5, length: 0.12, chamferRadius: 0.04)
            hub.firstMaterial?.diffuse.contents = UIColor(white: 0.85, alpha: 1)
            axle.addChildNode(SCNNode(geometry: hub))
            car.addChildNode(axle)
            wheels.append(axle)
        }
        car.enumerateChildNodes { node, _ in node.castsShadow = true }
        return wheels
    }

    static func coin() -> SCNNode {
        let ring = SCNTorus(ringRadius: 0.9, pipeRadius: 0.2)
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(red: 1, green: 0.78, blue: 0.25, alpha: 1)
        m.metalness.contents = 1.0
        m.roughness.contents = 0.2
        m.emission.contents = UIColor(red: 0.9, green: 0.6, blue: 0.1, alpha: 1)
        ring.materials = [m]
        let ringNode = SCNNode(geometry: ring)
        ringNode.eulerAngles.x = .pi / 2
        let holder = SCNNode()
        holder.addChildNode(ringNode)
        return holder
    }
}
