import SwiftUI
@preconcurrency import SceneKit

/// Low-poly SceneKit sports car (built in code) on a transparent background.
///
/// Camera is mostly top-down (≈20° tilt) with the nose pointing to the top of the view, framed so the four tires
/// sit where `CarDiagramCard`'s FL/FR/RL/RR labels expect them (1 scene unit ≈ 50 pt at the card's 250 pt height).
/// - `highlighted`: tires that glow in the accent colour.
/// - `pattern`: when it changes to a non-nil value every tire lifts, travels along an arc to its mapped position and
///   settles with a small overshoot (staggered 70 ms per tire). Reduce Motion: tires fade out and back in at the new slot.
/// Highlighted tires breathe (emission 0.95 ↔ 0.6 over 2.2 s); with Reduce Motion the glow is steady at 0.95.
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
                if let current = appliedHighlight { updatePulse(highlighted: current, reduceMotion: reduceMotion) }
            }
            if appliedHighlight != highlighted {
                setHighlighted(highlighted, animated: appliedHighlight != nil)
                updatePulse(highlighted: highlighted, reduceMotion: reduceMotion)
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

        /// Slow breathing of the emissive highlight. The action lives on the ground-glow node (a tire's own actions are
        /// cleared by a swap). Stops, and the glow stays steady at 0.95, when not highlighted / Reduce Motion is on.
        private func updatePulse(highlighted: Set<TirePosition>, reduceMotion: Bool) {
            for p in TirePosition.allCases {
                guard let glow = glows[p] else { continue }
                glow.removeAction(forKey: "pulse")
                guard highlighted.contains(p) else { continue }
                if reduceMotion {
                    rubber[p]?.emission.intensity = 0.95
                    rims[p]?.emission.intensity = 0.95
                    continue
                }
                guard let tread = rubber[p], let rim = rims[p] else { continue }
                let period: CGFloat = 2.2
                let breathe = SCNAction.customAction(duration: period) { _, elapsed in
                    // 0.95 at the ends, 0.6 in the middle: cosine = ease-in-out both ways.
                    let value = 0.775 + 0.175 * cos(2 * .pi * elapsed / period)
                    tread.emission.intensity = value
                    rim.emission.intensity = value
                }
                // Start once the 0.3 s fade-in of the highlight has finished.
                glow.runAction(.sequence([.wait(duration: 0.3), .repeatForever(breathe)]), forKey: "pulse")
            }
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

        /// Staggered swap (70 ms per tire in FL, FR, RL, RR order, ~0.6 s each): every tire lifts a touch and grows 6%,
        /// travels along an arc to the slot of its mapped position and settles there with a small overshoot.
        /// Reduce Motion: no travel, the tire fades out, reappears at the new slot and fades back in (0.2 s each).
        /// The mapping is a permutation of identical tires, so once all four have landed the nodes are silently put
        /// back on their own slots and the scene looks exactly as it did before.
        private func play(_ pattern: RotationPattern, reduceMotion: Bool) {
            let mapping = pattern.mapping
            resetTires()
            scene.rootNode.removeAction(forKey: "swapReset")
            let stagger = 0.07
            let travel: TimeInterval = 0.6
            var finish: TimeInterval = 0

            for (index, position) in TirePosition.allCases.enumerated() {
                guard let node = tireNodes[position], let destination = mapping[position] else { continue }
                let start = Self.slot(position)
                let end = Self.slot(destination)
                let delay = stagger * Double(index)

                if reduceMotion {
                    let swap = SCNAction.sequence([
                        .fadeOut(duration: 0.2),
                        .run { $0.position = end },
                        .fadeIn(duration: 0.2)
                    ])
                    node.runAction(.sequence([.wait(duration: delay), swap]), forKey: "rotate")
                    finish = max(finish, delay + 0.4)
                    continue
                }

                // Different arc heights per tire so crossing paths never intersect each other or the body.
                let arc: Float = 1.2 + 0.3 * Float(index)
                let lift = SCNAction.customAction(duration: travel) { node, elapsed in
                    let t = Float(min(1, max(0, elapsed / CGFloat(travel))))
                    // easeOutBack: reaches the slot, overshoots ~4% and settles.
                    let c1: Float = 1.1, c3: Float = c1 + 1
                    let back = 1 + c3 * pow(t - 1, 3) + c1 * pow(t - 1, 2)
                    // Plain smoothstep drives the arc so the hop never dips below the start height.
                    let smooth = t * t * (3 - 2 * t)
                    let hump = sin(.pi * t)
                    node.position = SCNVector3(
                        start.x + (end.x - start.x) * back,
                        start.y + (end.y - start.y) * back + 0.08 * hump + arc * sin(.pi * smooth),
                        start.z + (end.z - start.z) * back)
                    let s = 1 + 0.06 * hump
                    node.scale = SCNVector3(s, s, s)
                }
                node.runAction(.sequence([
                    .wait(duration: delay),
                    lift,
                    .run { $0.position = end; $0.scale = SCNVector3(1, 1, 1) }
                ]), forKey: "rotate")
                finish = max(finish, delay + travel)
            }
            scene.rootNode.runAction(.sequence([
                .wait(duration: finish + 0.05),
                .run { [weak self] _ in Task { @MainActor in self?.resetTires() } }
            ]), forKey: "swapReset")
        }

        /// Puts every tire back on its own slot (invisible when all four tires have just swapped).
        private func resetTires() {
            for position in TirePosition.allCases {
                guard let node = tireNodes[position] else { continue }
                node.removeAction(forKey: "rotate")
                node.position = Self.slot(position)
                node.scale = SCNVector3(1, 1, 1)
                node.opacity = 1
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

        /// Builds a closed outline from the right-hand half (listed nose to tail) and mirrors it to the left.
        /// Each element is (end point, control1, control2); `nil` controls mean a straight line.
        private static func symmetricPath(
            noseHalfWidth: CGFloat, noseY: CGFloat, tailHalfWidth: CGFloat, tailY: CGFloat,
            right: [(end: CGPoint, c1: CGPoint?, c2: CGPoint?)]
        ) -> UIBezierPath {
            let p = UIBezierPath()
            p.move(to: CGPoint(x: -noseHalfWidth, y: noseY))
            p.addLine(to: CGPoint(x: noseHalfWidth, y: noseY))
            for seg in right {
                if let c1 = seg.c1, let c2 = seg.c2 { p.addCurve(to: seg.end, controlPoint1: c1, controlPoint2: c2) }
                else { p.addLine(to: seg.end) }
            }
            p.addLine(to: CGPoint(x: -tailHalfWidth, y: tailY))
            // Walk the right half back up, mirrored.
            let rev = Array(right.enumerated().reversed())
            for (i, seg) in rev {
                let to = i == 0 ? CGPoint(x: noseHalfWidth, y: noseY) : right[i - 1].end
                let m = CGPoint(x: -to.x, y: to.y)
                if let c1 = seg.c1, let c2 = seg.c2 {
                    p.addCurve(to: m, controlPoint1: CGPoint(x: -c2.x, y: c2.y), controlPoint2: CGPoint(x: -c1.x, y: c1.y))
                } else {
                    p.addLine(to: m)
                }
            }
            p.close()
            return p
        }

        /// Top-down silhouette (x across, y along the car, nose = +y): a narrow rounded nose, front fenders,
        /// a waist, wide rear haunches and a squarer tail.
        private static func bodyPath() -> UIBezierPath {
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
            return symmetricPath(
                noseHalfWidth: 0.36, noseY: 1.92, tailHalfWidth: 0.50, tailY: -1.92,
                right: [
                    (pt(0.62, 1.55), pt(0.52, 1.92), pt(0.60, 1.78)),
                    (pt(0.76, 0.90), pt(0.66, 1.30), pt(0.74, 1.08)),
                    (pt(0.80, 0.10), pt(0.78, 0.70), pt(0.80, 0.40)),
                    (pt(0.93, -0.90), pt(0.80, -0.30), pt(0.93, -0.55)),
                    (pt(0.80, -1.55), pt(0.93, -1.20), pt(0.88, -1.40)),
                    (pt(0.50, -1.92), pt(0.74, -1.75), pt(0.64, -1.92))
                ])
        }

        /// Glasshouse outline: narrow at the windshield, widest mid-cabin, tapering to the rear window.
        private static func cabinPath() -> UIBezierPath {
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
            return symmetricPath(
                noseHalfWidth: 0.38, noseY: 0.58, tailHalfWidth: 0.40, tailY: -1.0,
                right: [
                    (pt(0.58, 0.05), pt(0.52, 0.58), pt(0.58, 0.35)),
                    (pt(0.58, -0.45), nil, nil),
                    (pt(0.40, -1.0), pt(0.58, -0.80), pt(0.52, -1.0))
                ])
        }

        /// Painted roof panel, inset so a band of glass remains at the front, back and sides.
        private static func roofPath() -> UIBezierPath {
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
            return symmetricPath(
                noseHalfWidth: 0.30, noseY: 0.18, tailHalfWidth: 0.32, tailY: -0.62,
                right: [
                    (pt(0.44, -0.10), pt(0.40, 0.18), pt(0.44, 0.05)),
                    (pt(0.44, -0.40), nil, nil),
                    (pt(0.32, -0.62), pt(0.44, -0.55), pt(0.40, -0.62))
                ])
        }

        /// Extruded chamfered shape lying flat: path +y becomes world -z (the nose points to the top of the screen),
        /// extrusion goes up (+y). The measured underside lands exactly on `bottom`; returns the node and the
        /// measured world height of its top face.
        private func extrudedNode(path: UIBezierPath, depth: CGFloat, chamfer: CGFloat, bottom: Float,
                                  material: SCNMaterial) -> (node: SCNNode, top: Float) {
            path.flatness = 0.01
            let shape = SCNShape(path: path, extrusionDepth: depth)
            shape.chamferRadius = chamfer
            shape.chamferMode = .both
            shape.materials = [material]
            let node = SCNNode(geometry: shape)
            let (minV, maxV) = node.boundingBox
            node.pivot = SCNMatrix4MakeTranslation(0, 0, (minV.z + maxV.z) / 2)
            node.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
            let height = maxV.z - minV.z
            node.position = SCNVector3(0, bottom + height / 2, 0)
            return (node, bottom + height)
        }

        private func pbr(_ color: UIColor, metal: CGFloat, rough: CGFloat) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = color
            m.metalness.contents = metal
            m.roughness.contents = rough
            return m
        }

        private func detailBox(_ w: CGFloat, _ h: CGFloat, _ l: CGFloat, chamfer: CGFloat = 0,
                               material: SCNMaterial, at p: SCNVector3, yaw: Float = 0) -> SCNNode {
            let box = SCNBox(width: w, height: h, length: l, chamferRadius: chamfer)
            box.materials = [material]
            let node = SCNNode(geometry: box)
            node.position = p
            node.eulerAngles = SCNVector3(0, yaw, 0)
            return node
        }

        private func buildBody() {
            let paint = pbr(UIColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1), metal: 0.45, rough: 0.28)
            let roofPaint = pbr(UIColor(red: 0.26, green: 0.28, blue: 0.33, alpha: 1), metal: 0.5, rough: 0.25)
            let glass = pbr(UIColor(red: 0.05, green: 0.09, blue: 0.14, alpha: 1), metal: 0.6, rough: 0.08)
            let trim = pbr(UIColor(red: 0.07, green: 0.08, blue: 0.1, alpha: 1), metal: 0.2, rough: 0.6)

            // Lower body (opaque: no transparency, so there is no sorting / z-fighting between layers).
            let body = extrudedNode(path: Self.bodyPath(), depth: 0.44, chamfer: 0.1, bottom: 0.32, material: paint)
            carRoot.addChildNode(body.node)
            let deck = body.top

            // Glasshouse sunk 0.03 into the body so the seam is hidden, then the painted roof panel on top.
            let cabin = extrudedNode(path: Self.cabinPath(), depth: 0.2, chamfer: 0.07, bottom: deck - 0.03, material: glass)
            carRoot.addChildNode(cabin.node)
            let roof = extrudedNode(path: Self.roofPath(), depth: 0.05, chamfer: 0.025, bottom: cabin.top - 0.03,
                                    material: roofPaint)
            carRoot.addChildNode(roof.node)

            // Hood centre line and bonnet vents (thin dark inlays sitting 0.004 proud of the deck).
            let inlayY = deck + 0.004
            carRoot.addChildNode(detailBox(0.05, 0.008, 1.0, material: trim, at: SCNVector3(0, inlayY, -1.2)))
            for side: Float in [-1, 1] {
                for k in 0..<3 {
                    carRoot.addChildNode(detailBox(0.17, 0.008, 0.035, material: trim,
                                                   at: SCNVector3(side * 0.30, inlayY, -0.95 - Float(k) * 0.11),
                                                   yaw: side * 0.25))
                }
            }

            // Side mirrors, just ahead of the A-pillar.
            for side: Float in [-1, 1] {
                carRoot.addChildNode(detailBox(0.17, 0.07, 0.11, chamfer: 0.03, material: paint,
                                               at: SCNVector3(side * 0.82, deck + 0.03, -0.42), yaw: side * 0.3))
            }

            // Headlights (warm white) on the nose; tail-light strips (red) across the tail. All emissive.
            let headColor = UIColor(red: 1, green: 0.93, blue: 0.75, alpha: 1)
            let tailColor = UIColor(red: 0.95, green: 0.12, blue: 0.1, alpha: 1)
            for side: Float in [-1, 1] {
                carRoot.addChildNode(lightPill(color: headColor, size: SCNVector3(0.22, 0.014, 0.07),
                                               at: SCNVector3(side * 0.31, deck + 0.004, -1.72), yaw: side * -0.3))
                carRoot.addChildNode(lightPill(color: tailColor, size: SCNVector3(0.36, 0.014, 0.06),
                                               at: SCNVector3(side * 0.30, deck + 0.004, 1.80), yaw: 0))
                // Rear-face strip so the tail lights also read from the camera's slight rear tilt.
                carRoot.addChildNode(lightPill(color: tailColor, size: SCNVector3(0.36, 0.07, 0.03),
                                               at: SCNVector3(side * 0.30, 0.52, 1.93), yaw: 0))
            }
        }

        private func lightPill(color: UIColor, size: SCNVector3, at position: SCNVector3, yaw: Float) -> SCNNode {
            let box = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z),
                             chamferRadius: CGFloat(min(size.y, size.z)) * 0.3)
            let m = SCNMaterial()
            m.lightingModel = .constant
            m.diffuse.contents = color
            m.emission.contents = color
            box.materials = [m]
            let node = SCNNode(geometry: box)
            node.position = position
            node.eulerAngles = SCNVector3(0, yaw, 0)
            return node
        }

        private func buildTires() {
            let glowTexture = Self.glowImage()
            let groove = UIColor(red: 0x2A / 255, green: 0x2D / 255, blue: 0x33 / 255, alpha: 1)
            for p in TirePosition.allCases {
                let tire = SCNNode()
                tire.position = Self.slot(p)

                // Light grey tread (#E6E6EA) so the tires read as light pills against the dark body.
                let rubberMaterial = SCNMaterial()
                rubberMaterial.lightingModel = .physicallyBased
                rubberMaterial.diffuse.contents = UIColor(red: 0xE6 / 255, green: 0xE6 / 255, blue: 0xEA / 255, alpha: 1)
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

                let grooveMaterial = SCNMaterial()
                grooveMaterial.lightingModel = .physicallyBased
                grooveMaterial.diffuse.contents = groove
                grooveMaterial.roughness.contents = 0.9
                grooveMaterial.metalness.contents = 0.0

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
                // Thin dark tread grooves: two rings proud of the tread by 0.004.
                for y: Float in [-0.09, 0.09] {
                    let ring = SCNTube(innerRadius: 0.49, outerRadius: 0.504, height: 0.035)
                    ring.radialSegmentCount = 28
                    ring.materials = [grooveMaterial]
                    let node = SCNNode(geometry: ring)
                    node.position = SCNVector3(0, y, 0)
                    wheel.addChildNode(node)
                }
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
