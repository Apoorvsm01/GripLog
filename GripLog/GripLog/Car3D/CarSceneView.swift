import SwiftUI
import SceneKit

/// Low-poly SceneKit sports car (built in code) on a transparent background.
///
/// Camera is mostly top-down (≈20° tilt) with the nose pointing to the top of the view, framed so the four tires
/// sit where `CarDiagramCard`'s FL/FR/RL/RR labels expect them (1 scene unit ≈ 50 pt at the card's 250 pt height).
/// - `highlighted`: tires that glow in the accent colour.
/// - `pattern`: when it changes to a non-nil value every tire hops along an arc to its mapped position and back.
/// The scene is built once; SwiftUI updates go through the `Coordinator`.
struct CarSceneView: UIViewRepresentable {
    var highlighted: Set<TirePosition>
    var pattern: RotationPattern?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(highlighted: Set<TirePosition> = [], pattern: RotationPattern? = nil) {
        self.highlighted = highlighted
        self.pattern = pattern
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.cameraNode
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.isUserInteractionEnabled = false
        view.preferredFramesPerSecond = 60
        view.isAccessibilityElement = false
        context.coordinator.apply(highlighted: highlighted, pattern: pattern, reduceMotion: reduceMotion)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.apply(highlighted: highlighted, pattern: pattern, reduceMotion: reduceMotion)
    }

    // MARK: Coordinator (owns the scene)

    @MainActor
    final class Coordinator {
        let scene = SCNScene()
        let cameraNode = SCNNode()
        private let carRoot = SCNNode()
        private var tireNodes: [TirePosition: SCNNode] = [:]
        private var rubber: [TirePosition: SCNMaterial] = [:]
        private var rims: [TirePosition: SCNMaterial] = [:]
        private var glows: [TirePosition: SCNNode] = [:]

        private var appliedHighlight: Set<TirePosition>?
        private var appliedPattern: RotationPattern?
        private var appliedReduceMotion: Bool?
        private var hasApplied = false

        private static let accent = UIColor(red: 231 / 255, green: 96 / 255, blue: 17 / 255, alpha: 1)

        init() {
            scene.background.contents = UIColor.clear
            scene.lightingEnvironment.contents = Self.environmentImage()
            scene.lightingEnvironment.intensity = 1.1
            buildCamera()
            buildLights()
            scene.rootNode.addChildNode(carRoot)
            buildBody()
            buildTires()
        }

        // MARK: Update

        func apply(highlighted: Set<TirePosition>, pattern: RotationPattern?, reduceMotion: Bool) {
            if appliedReduceMotion != reduceMotion {
                appliedReduceMotion = reduceMotion
                updateSway(reduceMotion: reduceMotion)
            }
            if appliedHighlight != highlighted {
                setHighlighted(highlighted, animated: appliedHighlight != nil)
                appliedHighlight = highlighted
            }
            if appliedPattern != pattern || !hasApplied {
                let initial = !hasApplied
                appliedPattern = pattern
                if let pattern, !initial { play(pattern, reduceMotion: reduceMotion) }
            }
            hasApplied = true
        }

        private func setHighlighted(_ set: Set<TirePosition>, animated: Bool) {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = animated ? 0.3 : 0
            for p in TirePosition.allCases {
                let on = set.contains(p)
                rubber[p]?.emission.intensity = on ? 0.95 : 0
                rims[p]?.emission.intensity = on ? 0.95 : 0
                glows[p]?.opacity = on ? 1 : 0
            }
            SCNTransaction.commit()
        }

        private func updateSway(reduceMotion: Bool) {
            carRoot.removeAction(forKey: "sway")
            if reduceMotion {
                carRoot.runAction(.rotateTo(x: 0, y: 0, z: 0, duration: 0.2), forKey: "settle")
                return
            }
            let amplitude = CGFloat(4.0 * .pi / 180)
            let a = SCNAction.rotateTo(x: 0, y: amplitude, z: 0, duration: 3, usesShortestUnitArc: true)
            let b = SCNAction.rotateTo(x: 0, y: -amplitude, z: 0, duration: 3, usesShortestUnitArc: true)
            a.timingMode = .easeInEaseOut
            b.timingMode = .easeInEaseOut
            carRoot.runAction(.repeatForever(.sequence([a, b])), forKey: "sway")
        }

        /// Each tire hops along an eased arc to the slot of its mapped position, holds briefly, and comes back.
        private func play(_ pattern: RotationPattern, reduceMotion: Bool) {
            let mapping = pattern.mapping
            for (index, position) in TirePosition.allCases.enumerated() {
                guard let node = tireNodes[position], let destination = mapping[position] else { continue }
                node.removeAllActions()
                let start = Self.slot(position)
                let end = Self.slot(destination)
                // Different heights per tire so crossing arcs never intersect each other or the body.
                let lift: Float = reduceMotion ? 0 : 1.2 + 0.3 * Float(index)

                func leg(from a: SCNVector3, to b: SCNVector3, duration: TimeInterval) -> SCNAction {
                    SCNAction.customAction(duration: duration) { node, elapsed in
                        let t = Float(min(1, max(0, elapsed / CGFloat(duration))))
                        let e = t * t * (3 - 2 * t) // smoothstep ease in/out
                        node.position = SCNVector3(
                            a.x + (b.x - a.x) * e,
                            a.y + (b.y - a.y) * e + lift * sin(.pi * e),
                            a.z + (b.z - a.z) * e)
                    }
                }
                let out = leg(from: start, to: end, duration: reduceMotion ? 0.3 : 0.8)
                let back = leg(from: end, to: start, duration: reduceMotion ? 0.3 : 0.7)
                let settle = SCNAction.run { $0.position = start }
                node.runAction(.sequence([out, .wait(duration: 0.45), back, settle]), forKey: "rotate")
            }
        }

        // MARK: Scene construction

        static func slot(_ p: TirePosition) -> SCNVector3 {
            let left = p == .fl || p == .rl
            let front = p == .fl || p == .fr
            return SCNVector3(left ? -1.12 : 1.12, 0.5, front ? -1.04 : 1.04)
        }

        private func buildCamera() {
            let camera = SCNCamera()
            camera.fieldOfView = 20
            camera.zNear = 1
            camera.zFar = 60
            cameraNode.camera = camera
            let tilt = 20.0 * Double.pi / 180
            let distance = 14.2
            let target = SCNVector3(0, 0.4, 0)
            cameraNode.position = SCNVector3(
                target.x,
                target.y + Float(distance * cos(tilt)),
                target.z + Float(distance * sin(tilt)))
            cameraNode.eulerAngles = SCNVector3(Float(-(Double.pi / 2 - tilt)), 0, 0)
            scene.rootNode.addChildNode(cameraNode)
        }

        private func buildLights() {
            let ambient = SCNNode()
            ambient.light = SCNLight()
            ambient.light?.type = .ambient
            ambient.light?.intensity = 220
            ambient.light?.color = UIColor(white: 0.85, alpha: 1)
            scene.rootNode.addChildNode(ambient)

            // Key: warm, from above-front-left.
            let key = SCNNode()
            key.light = SCNLight()
            key.light?.type = .directional
            key.light?.intensity = 1300
            key.light?.color = UIColor(red: 1, green: 0.95, blue: 0.9, alpha: 1)
            key.eulerAngles = SCNVector3(-0.95, -0.5, 0)
            scene.rootNode.addChildNode(key)

            // Rim: cool, from behind-right so the edges of the body catch light.
            let rim = SCNNode()
            rim.light = SCNLight()
            rim.light?.type = .directional
            rim.light?.intensity = 900
            rim.light?.color = UIColor(red: 0.65, green: 0.78, blue: 1, alpha: 1)
            rim.eulerAngles = SCNVector3(-0.6, Float.pi - 0.5, 0)
            scene.rootNode.addChildNode(rim)
        }

        private static func bodyPath() -> UIBezierPath {
            // Top-down silhouette: x across, y along the car (nose = +y). Slightly narrower nose and tail.
            let p = UIBezierPath()
            p.move(to: CGPoint(x: -0.42, y: 1.92))
            p.addLine(to: CGPoint(x: 0.42, y: 1.92))
            p.addCurve(to: CGPoint(x: 0.80, y: 1.38), controlPoint1: CGPoint(x: 0.68, y: 1.92), controlPoint2: CGPoint(x: 0.78, y: 1.70))
            p.addCurve(to: CGPoint(x: 0.88, y: 0.50), controlPoint1: CGPoint(x: 0.82, y: 1.10), controlPoint2: CGPoint(x: 0.88, y: 0.85))
            p.addLine(to: CGPoint(x: 0.88, y: -0.70))
            p.addCurve(to: CGPoint(x: 0.76, y: -1.50), controlPoint1: CGPoint(x: 0.88, y: -1.00), controlPoint2: CGPoint(x: 0.82, y: -1.25))
            p.addCurve(to: CGPoint(x: 0.40, y: -1.92), controlPoint1: CGPoint(x: 0.70, y: -1.75), controlPoint2: CGPoint(x: 0.60, y: -1.92))
            p.addLine(to: CGPoint(x: -0.40, y: -1.92))
            p.addCurve(to: CGPoint(x: -0.76, y: -1.50), controlPoint1: CGPoint(x: -0.60, y: -1.92), controlPoint2: CGPoint(x: -0.70, y: -1.75))
            p.addCurve(to: CGPoint(x: -0.88, y: -0.70), controlPoint1: CGPoint(x: -0.82, y: -1.25), controlPoint2: CGPoint(x: -0.88, y: -1.00))
            p.addLine(to: CGPoint(x: -0.88, y: 0.50))
            p.addCurve(to: CGPoint(x: -0.80, y: 1.38), controlPoint1: CGPoint(x: -0.88, y: 0.85), controlPoint2: CGPoint(x: -0.82, y: 1.10))
            p.addCurve(to: CGPoint(x: -0.42, y: 1.92), controlPoint1: CGPoint(x: -0.78, y: 1.70), controlPoint2: CGPoint(x: -0.68, y: 1.92))
            p.close()
            return p
        }

        /// Extruded chamfered shape lying flat: path +y becomes world -z (the nose points to the top of the screen),
        /// extrusion goes up (+y). `bottom` is the world height of the underside.
        private func extrudedNode(path: UIBezierPath, depth: CGFloat, chamfer: CGFloat, bottom: Float,
                                  material: SCNMaterial, order: Int) -> SCNNode {
            path.flatness = 0.01
            let shape = SCNShape(path: path, extrusionDepth: depth)
            shape.chamferRadius = chamfer
            shape.chamferMode = .both
            shape.materials = [material]
            let node = SCNNode(geometry: shape)
            let (minV, maxV) = node.boundingBox
            node.pivot = SCNMatrix4MakeTranslation(0, 0, (minV.z + maxV.z) / 2)
            node.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
            node.position = SCNVector3(0, bottom + Float(depth) / 2, 0)
            node.renderingOrder = order
            return node
        }

        private func buildBody() {
            // Dark graphite, translucent, soft glossy finish (low roughness + environment reflections).
            let paint = SCNMaterial()
            paint.lightingModel = .physicallyBased
            paint.diffuse.contents = UIColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1)
            paint.metalness.contents = 0.45
            paint.roughness.contents = 0.28
            paint.transparency = 0.9
            paint.isDoubleSided = false

            let glass = SCNMaterial()
            glass.lightingModel = .physicallyBased
            glass.diffuse.contents = UIColor(red: 0.12, green: 0.2, blue: 0.3, alpha: 1)
            glass.metalness.contents = 0.7
            glass.roughness.contents = 0.08
            glass.transparency = 0.62

            let roof = SCNMaterial()
            roof.lightingModel = .physicallyBased
            roof.diffuse.contents = UIColor(red: 0.16, green: 0.17, blue: 0.2, alpha: 1)
            roof.metalness.contents = 0.5
            roof.roughness.contents = 0.3
            roof.transparency = 0.95

            // Lower body.
            carRoot.addChildNode(extrudedNode(path: Self.bodyPath(), depth: 0.46, chamfer: 0.1,
                                              bottom: 0.32, material: paint, order: 1))

            // Glasshouse: rounded rect sitting a little behind centre, with a roof panel on top.
            let cabin = UIBezierPath(roundedRect: CGRect(x: -0.58, y: -0.87, width: 1.16, height: 1.5), cornerRadius: 0.42)
            carRoot.addChildNode(extrudedNode(path: cabin, depth: 0.26, chamfer: 0.08,
                                              bottom: 0.76, material: glass, order: 2))
            let roofPath = UIBezierPath(roundedRect: CGRect(x: -0.46, y: -0.62, width: 0.92, height: 0.78), cornerRadius: 0.3)
            carRoot.addChildNode(extrudedNode(path: roofPath, depth: 0.05, chamfer: 0.03,
                                              bottom: 1.0, material: roof, order: 3))

            // Lights: warm headlights at the nose (-z), red tail lights at the rear (+z).
            for side: Float in [-1, 1] {
                carRoot.addChildNode(lightPill(color: UIColor(red: 1, green: 0.93, blue: 0.75, alpha: 1),
                                               at: SCNVector3(side * 0.52, 0.6, -1.9)))
                carRoot.addChildNode(lightPill(color: UIColor(red: 0.95, green: 0.12, blue: 0.1, alpha: 1),
                                               at: SCNVector3(side * 0.5, 0.6, 1.9)))
            }
        }

        private func lightPill(color: UIColor, at position: SCNVector3) -> SCNNode {
            let box = SCNBox(width: 0.3, height: 0.08, length: 0.06, chamferRadius: 0.03)
            let m = SCNMaterial()
            m.lightingModel = .constant
            m.diffuse.contents = color
            m.emission.contents = color
            box.materials = [m]
            let node = SCNNode(geometry: box)
            node.position = position
            node.renderingOrder = 4
            return node
        }

        private func buildTires() {
            let glowTexture = Self.glowImage()
            for p in TirePosition.allCases {
                let tire = SCNNode()
                tire.position = Self.slot(p)

                let rubberMaterial = SCNMaterial()
                rubberMaterial.lightingModel = .physicallyBased
                rubberMaterial.diffuse.contents = UIColor(white: 0.9, alpha: 1)
                rubberMaterial.roughness.contents = 0.85
                rubberMaterial.metalness.contents = 0.0
                rubberMaterial.emission.contents = Self.accent
                rubberMaterial.emission.intensity = 0

                let rimMaterial = SCNMaterial()
                rimMaterial.lightingModel = .physicallyBased
                rimMaterial.diffuse.contents = UIColor(white: 0.55, alpha: 1)
                rimMaterial.metalness.contents = 1.0
                rimMaterial.roughness.contents = 0.3
                rimMaterial.emission.contents = Self.accent
                rimMaterial.emission.intensity = 0

                let tube = SCNTube(innerRadius: 0.3, outerRadius: 0.5, height: 0.42)
                tube.radialSegmentCount = 28
                tube.materials = [rubberMaterial]
                let rim = SCNCylinder(radius: 0.32, height: 0.40)
                rim.radialSegmentCount = 24
                rim.materials = [rimMaterial]

                let wheel = SCNNode()
                wheel.eulerAngles = SCNVector3(0, 0, Float.pi / 2) // tube axis y -> x (rolls along the car)
                wheel.addChildNode(SCNNode(geometry: tube))
                wheel.addChildNode(SCNNode(geometry: rim))
                tire.addChildNode(wheel)
                carRoot.addChildNode(tire)

                // Soft accent glow on the ground under a highlighted tire.
                let plane = SCNPlane(width: 2.1, height: 2.1)
                let gm = SCNMaterial()
                gm.lightingModel = .constant
                gm.diffuse.contents = glowTexture
                gm.blendMode = .add
                gm.writesToDepthBuffer = false
                plane.materials = [gm]
                let glow = SCNNode(geometry: plane)
                glow.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
                glow.position = SCNVector3(Self.slot(p).x, 0.02, Self.slot(p).z)
                glow.opacity = 0
                glow.renderingOrder = 0
                carRoot.addChildNode(glow)

                tireNodes[p] = tire
                rubber[p] = rubberMaterial
                rims[p] = rimMaterial
                glows[p] = glow
            }
        }

        // MARK: Generated textures

        /// Dark studio-ish environment with a soft box light, used for reflections on the clearcoat.
        private static func environmentImage() -> UIImage {
            let size = CGSize(width: 512, height: 256)
            return UIGraphicsImageRenderer(size: size).image { ctx in
                let cg = ctx.cgContext
                let space = CGColorSpaceCreateDeviceRGB()
                let colors = [UIColor(white: 0.42, alpha: 1).cgColor, UIColor(white: 0.12, alpha: 1).cgColor,
                              UIColor(white: 0.05, alpha: 1).cgColor] as CFArray
                if let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.55, 1]) {
                    cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
                }
                UIColor(white: 1, alpha: 0.9).setFill()
                UIBezierPath(roundedRect: CGRect(x: 150, y: 40, width: 220, height: 34), cornerRadius: 17).fill()
                UIColor(red: 1, green: 0.55, blue: 0.3, alpha: 0.5).setFill()
                UIBezierPath(roundedRect: CGRect(x: 20, y: 90, width: 70, height: 20), cornerRadius: 10).fill()
            }
        }

        private static func glowImage() -> UIImage {
            let size = CGSize(width: 128, height: 128)
            return UIGraphicsImageRenderer(size: size).image { ctx in
                let space = CGColorSpaceCreateDeviceRGB()
                let colors = [accent.withAlphaComponent(0.75).cgColor, accent.withAlphaComponent(0).cgColor] as CFArray
                guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) else { return }
                let c = CGPoint(x: 64, y: 64)
                ctx.cgContext.drawRadialGradient(gradient, startCenter: c, startRadius: 0, endCenter: c, endRadius: 64, options: [])
            }
        }
    }
}

#Preview("CarSceneView") {
    struct Demo: View {
        @State private var pattern: RotationPattern?
        var body: some View {
            VStack(spacing: 12) {
                CarSceneView(highlighted: [.rl, .rr], pattern: pattern)
                    .frame(height: 250)
                    .background(GL.inkGradient, in: RoundedRectangle(cornerRadius: GL.carCardRadius, style: .continuous))
                HStack {
                    ForEach(RotationPattern.allCases) { p in
                        Button(p.title) { pattern = nil; pattern = p }
                    }
                }
            }
            .padding()
        }
    }
    return Demo()
}
