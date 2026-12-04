import UIKit
import SceneKit
import CoreMotion

/// Steering mode chosen on the start screen (Touch / Tilt / Both).
enum SteeringMode: Int { case touch, tilt, both }

final class GameViewController: UIViewController, SCNSceneRendererDelegate {

    // MARK: Scene
    private var scnView: SCNView!
    private var scene: SCNScene!
    private var cameraRig = SCNNode()
    private var playerNode: SCNNode!
    private var copNode: SCNNode?
    private var copActive = false

    // MARK: Entities
    private struct Rival {
        var name: String
        var distance: Double
        var lateral: Double
        var speedKmh: Double
        var state = RiderState()
        var node: SCNNode
        var finishSeconds: Double?
        var wreckTimer: Double = 0
    }
    private struct TrafficCar {
        var distance: Double
        var lateral: Double
        var speedKmh: Double
        var node: SCNNode
    }
    private var rivals: [Rival] = []
    private var traffic: [TrafficCar] = []

    // MARK: Game state
    private var race = RaceState(routeLengthMeters: Route1.totalLength)
    private var countdown: Double = 3.0
    private var lastTime: TimeInterval = 0
    private var lateral: Double = 0          // player offset from road centre, meters
    private var steerInput: Double = 0        // -1...1 touch steering
    private var tiltInput: Double = 0         // -1...1 from CoreMotion
    private var nitroHeld = false
    private var brakeHeld = false
    private var blockHeld = false
    private var crashCooldown: Double = 0
    private var combatCooldown: Double = 0
    private var steeringMode: SteeringMode = .both
    private let motion = CMMotionManager()
    private let haptics = UIImpactFeedbackGenerator(style: .medium)

    // MARK: HUD
    private var positionLabel = UILabel()
    private var speedLabel = UILabel()
    private var cashLabel = UILabel()
    private var heatLabel = UILabel()
    private var landmarkLabel = UILabel()
    private var countdownLabel = UILabel()
    private var healthBar = UIProgressView(progressViewStyle: .bar)
    private var bikeBar = UIProgressView(progressViewStyle: .bar)
    private var progressBar = UIProgressView(progressViewStyle: .bar)
    private var tiltGauge = UIProgressView(progressViewStyle: .bar)
    private var controlButtons: [UIButton] = []
    private var startOverlay = UIView()
    private var resultsOverlay = UIView()
    private var resultsText = UILabel()
    private var steeringControl = UISegmentedControl(items: ["Touch", "Tilt", "Both"])

    private let rivalNames = ["Vex", "Marlowe", "Duke", "Sable", "Rocco", "Ivy", "Tank"]
    private let rivalColors: [UIColor] = [.red, .orange, .purple, .cyan, .yellow, .magenta, .green]
    private let trafficColors: [UIColor] = [.gray, .white, .blue, .darkGray, .brown]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.10, green: 0.16, blue: 0.25, alpha: 1)
        buildScene()
        buildHUD()
        buildStartOverlay()
        buildResultsOverlay()
        startTiltUpdates()
    }

    override var shouldAutorotate: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .all }

    // MARK: - Scene construction

    private func buildScene() {
        scene = SCNScene()
        scene.background.contents = UIColor(red: 0.98, green: 0.55, blue: 0.30, alpha: 1) // sunset
        scene.fogStartDistance = 60
        scene.fogEndDistance = 240
        scene.fogColor = UIColor(red: 0.95, green: 0.55, blue: 0.38, alpha: 1)

        scnView = SCNView(frame: view.bounds)
        scnView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scnView.scene = scene
        scnView.delegate = self
        scnView.isPlaying = true
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 120
        view.addSubview(scnView)

        // Sunset sun + ambient fill.
        let sun = SCNNode()
        let sunLight = SCNLight()
        sunLight.type = .directional
        sunLight.color = UIColor(red: 1.0, green: 0.62, blue: 0.38, alpha: 1)
        sunLight.intensity = 900
        sunLight.castsShadow = true
        sunLight.shadowColor = UIColor(white: 0, alpha: 0.35)
        sun.light = sunLight
        sun.eulerAngles = SCNVector3(-Float.pi / 3.2, Float.pi / 5, 0)
        scene.rootNode.addChildNode(sun)
        let ambient = SCNNode()
        let amb = SCNLight()
        amb.type = .ambient
        amb.color = UIColor(red: 0.45, green: 0.35, blue: 0.45, alpha: 1)
        amb.intensity = 500
        ambient.light = amb
        scene.rootNode.addChildNode(ambient)

        buildRoadAndScenery()

        // Player + camera rig.
        playerNode = VehicleFactory.motorcycle(bodyColor: UIColor(red: 0.05, green: 0.45, blue: 0.55, alpha: 1))
        scene.rootNode.addChildNode(playerNode)
        let camera = SCNCamera()
        camera.fieldOfView = 68
        camera.zFar = 600
        cameraRig.camera = camera
        scene.rootNode.addChildNode(cameraRig)
        scnView.pointOfView = cameraRig

        spawnRivals()
        spawnTraffic()
    }

    private func buildRoadAndScenery() {
        let chunk: Double = 25
        var d = 0.0
        var index = 0
        while d < Route1.totalLength {
            let centre = RoadMath.centreX(atDistance: d + chunk / 2)
            let z = RoadMath.z(forDistance: d + chunk / 2)
            let roadGeo = SCNBox(width: CGFloat(RoadMath.roadWidth), height: 0.1, length: CGFloat(chunk) + 0.15, chamferRadius: 0)
            roadGeo.materials = [Materials.asphalt]
            let road = SCNNode(geometry: roadGeo)
            road.position = SCNVector3(centre, -0.05, z)
            road.eulerAngles.y = Float(-Route1.curve(atMeters: d) * 0.06)
            scene.rootNode.addChildNode(road)

            // Lane dashes.
            if index % 1 == 0 {
                for laneX in [Float(-1.9), Float(1.9)] {
                    let dashGeo = SCNBox(width: 0.18, height: 0.02, length: 3.2, chamferRadius: 0)
                    dashGeo.materials = [Materials.lanePaint]
                    let dash = SCNNode(geometry: dashGeo)
                    dash.position = SCNVector3(centre + laneX, 0.02, z)
                    scene.rootNode.addChildNode(dash)
                }
            }

            // Verges: grass / Esplanade on the left, Charles River on the right.
            let grassGeo = SCNPlane(width: 26, height: CGFloat(chunk) + 0.15)
            grassGeo.materials = [Materials.grass]
            let grass = SCNNode(geometry: grassGeo)
            grass.eulerAngles.x = -Float.pi / 2
            grass.position = SCNVector3(centre - RoadMath.roadWidth / 2 - 13, -0.08, z)
            scene.rootNode.addChildNode(grass)
            let riverGeo = SCNPlane(width: 60, height: CGFloat(chunk) + 0.15)
            riverGeo.materials = [Materials.river]
            let river = SCNNode(geometry: riverGeo)
            river.eulerAngles.x = -Float.pi / 2
            river.position = SCNVector3(centre + RoadMath.roadWidth / 2 + 30, -0.35, z)
            scene.rootNode.addChildNode(river)

            // Scenery every ~75 m: trees + lamps on the park side, people on the Esplanade.
            if index % 3 == 0 {
                let tree = SceneryFactory.tree()
                tree.position = SCNVector3(centre - 8.5, 0, z - 6)
                scene.rootNode.addChildNode(tree)
                let lamp = SceneryFactory.lamp()
                lamp.position = SCNVector3(centre + 6.4, 0, z + 4)
                scene.rootNode.addChildNode(lamp)
                if index % 6 == 0 {
                    let person = SceneryFactory.person(shirt: [UIColor.orange, .cyan, .yellow, .white][(index / 6) % 4])
                    person.position = SCNVector3(centre - 7.2, 0, z + 8)
                    person.eulerAngles.y = Float.pi / 2
                    scene.rootNode.addChildNode(person)
                }
            }
            // Skyline towers far left, every ~200 m.
            if index % 8 == 0 {
                let tower = SceneryFactory.tower(height: Float(18 + (index % 5) * 6), width: 9,
                                                 tint: UIColor(red: 0.20, green: 0.18, blue: 0.28, alpha: 1))
                tower.position = SCNVector3(centre - 42, 0, z - 20)
                scene.rootNode.addChildNode(tower)
            }
            d += chunk
            index += 1
        }

        // Landmark set pieces.
        let shell = SceneryFactory.hatchShell()
        shell.position = SCNVector3(RoadMath.centreX(atDistance: 1500) - 13, 0, RoadMath.z(forDistance: 1500))
        shell.eulerAngles.y = Float.pi / 2.6
        scene.rootNode.addChildNode(shell)
        let bridge = SceneryFactory.bridge()
        bridge.position = SCNVector3(RoadMath.centreX(atDistance: 2600), 0, RoadMath.z(forDistance: 2600))
        scene.rootNode.addChildNode(bridge)
        for landmark in Route1.landmarks {
            let gantry = SceneryFactory.signGantry(text: landmark.name)
            gantry.position = SCNVector3(RoadMath.centreX(atDistance: landmark.atMeters), 0, RoadMath.z(forDistance: landmark.atMeters))
            scene.rootNode.addChildNode(gantry)
        }
        // Finish banner.
        let finish = SceneryFactory.signGantry(text: "FINISH")
        finish.position = SCNVector3(RoadMath.centreX(atDistance: Route1.totalLength), 0, RoadMath.z(forDistance: Route1.totalLength))
        scene.rootNode.addChildNode(finish)
    }

    private func spawnRivals() {
        rivals.removeAll()
        for i in 0..<rivalNames.count {
            let node = VehicleFactory.motorcycle(bodyColor: rivalColors[i])
            scene.rootNode.addChildNode(node)
            rivals.append(Rival(name: rivalNames[i],
                                distance: Double(i) * 6 - 10,
                                lateral: Double((i % 3) - 1) * 2.6,
                                speedKmh: 148 + Double(i) * 5,
                                node: node))
        }
    }

    private func spawnTraffic() {
        traffic.removeAll()
        for i in 0..<14 {
            let node = VehicleFactory.car(color: trafficColors[i % trafficColors.count])
            scene.rootNode.addChildNode(node)
            traffic.append(TrafficCar(distance: 120 + Double(i) * 300 + Double(i % 3) * 40,
                                      lateral: Double([-3.4, 0, 3.4][i % 3]),
                                      speedKmh: 72 + Double(i % 4) * 9,
                                      node: node))
        }
    }

    // MARK: - Tilt

    private func startTiltUpdates() {
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            let roll = data.attitude.roll
            self.tiltInput = max(-1, min(1, roll * 1.6))
            self.tiltGauge.progress = Float(self.tiltInput * 0.5 + 0.5)
        }
    }

    // MARK: - HUD & overlays

    private func styleLabel(_ label: UILabel, size: CGFloat = 17) {
        label.font = .boldSystemFont(ofSize: size)
        label.textColor = .white
        label.shadowColor = UIColor(white: 0, alpha: 0.6)
        label.shadowOffset = CGSize(width: 0, height: 1)
    }

    private func makeButton(_ title: String, action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .boldSystemFont(ofSize: 15)
        b.setTitleColor(.white, for: .normal)
        b.backgroundColor = UIColor(white: 0, alpha: 0.45)
        b.layer.cornerRadius = 12
        b.addTarget(self, action: action, for: .touchUpInside)
        controlButtons.append(b)
        return b
    }

    private func holdButton(_ title: String, down: @escaping (Bool) -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .boldSystemFont(ofSize: 20)
        b.setTitleColor(.white, for: .normal)
        b.backgroundColor = UIColor(white: 0, alpha: 0.45)
        b.layer.cornerRadius = 12
        b.addAction(UIAction { _ in down(true) }, for: .touchDown)
        b.addAction(UIAction { _ in down(false) }, for: .touchUpInside)
        b.addAction(UIAction { _ in down(false) }, for: .touchUpOutside)
        b.addAction(UIAction { _ in down(false) }, for: .touchCancel)
        controlButtons.append(b)
        return b
    }

    private func buildHUD() {
        for label in [positionLabel, speedLabel, cashLabel, heatLabel, landmarkLabel] { styleLabel(label) }
        styleLabel(countdownLabel, size: 72)
        countdownLabel.textAlignment = .center
        healthBar.progressTintColor = .green
        bikeBar.progressTintColor = .orange
        progressBar.progressTintColor = .cyan
        tiltGauge.progressTintColor = .yellow
        for v in [positionLabel, speedLabel, cashLabel, heatLabel, landmarkLabel, countdownLabel,
                  healthBar, bikeBar, progressBar, tiltGauge] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = true // frames set in layoutHUD()
            view.addSubview(v)
        }
        let punch = makeButton("👊 Punch", action: #selector(punchTapped))
        let kick = makeButton("🦵 Kick", action: #selector(kickTapped))
        let block = holdButton("🛡 Block") { [weak self] held in self?.blockHeld = held }
        let nitro = holdButton("🔥 Nitro") { [weak self] held in self?.nitroHeld = held }
        let brake = holdButton("Brake") { [weak self] held in self?.brakeHeld = held }
        let steerL = holdButton("◀") { [weak self] held in self?.steerInput = held ? -1 : 0 }
        let steerR = holdButton("▶") { [weak self] held in self?.steerInput = held ? 1 : 0 }
        for b in [punch, kick, block, nitro, brake, steerL, steerR] {
            b.translatesAutoresizingMaskIntoConstraints = true // frames set in layoutHUD()
            view.addSubview(b)
            b.accessibilityLabel = b.title(for: .normal)
        }
        punch.accessibilityIdentifier = "punch"
        kick.accessibilityIdentifier = "kick"
        block.accessibilityIdentifier = "block"
        nitro.accessibilityIdentifier = "nitro"
        brake.accessibilityIdentifier = "brake"
        steerL.accessibilityIdentifier = "steerLeft"
        steerR.accessibilityIdentifier = "steerRight"
        layoutHUD()
    }

    /// Frames are set from bounds so portrait and landscape both get a
    /// purpose-built layout (controls under thumbs, HUD in safe corners).
    private func layoutHUD() {
        let w = view.bounds.width, h = view.bounds.height
        guard w > 0 else { return }
        let landscape = w > h
        positionLabel.frame = CGRect(x: 16, y: 14, width: 150, height: 26)
        cashLabel.frame = CGRect(x: 16, y: 42, width: 190, height: 24)
        heatLabel.frame = CGRect(x: 16, y: 68, width: 190, height: 24)
        landmarkLabel.frame = CGRect(x: 16, y: landscape ? 94 : 118, width: min(w - 32, 420), height: 24)
        speedLabel.frame = CGRect(x: w - 166, y: 14, width: 150, height: 30)
        speedLabel.textAlignment = .right
        healthBar.frame = CGRect(x: w - 166, y: 50, width: 150, height: 8)
        bikeBar.frame = CGRect(x: w - 166, y: 64, width: 150, height: 8)
        progressBar.frame = CGRect(x: 16, y: h - (landscape ? 118 : 168), width: w - 32, height: 8)
        tiltGauge.frame = CGRect(x: w / 2 - 60, y: progressBar.frame.minY - 18, width: 120, height: 6)
        countdownLabel.frame = CGRect(x: w / 2 - 100, y: h / 3, width: 200, height: 90)

        let byId = Dictionary(uniqueKeysWithValues: controlButtons.map { ($0.accessibilityIdentifier ?? "", $0) })
        let bw: CGFloat = landscape ? 92 : 78
        let bh: CGFloat = 56
        let bottom = h - bh - 16
        byId["steerLeft"]?.frame = CGRect(x: 14, y: bottom, width: bw, height: bh)
        byId["steerRight"]?.frame = CGRect(x: 14 + bw + 10, y: bottom, width: bw, height: bh)
        byId["brake"]?.frame = CGRect(x: 14, y: bottom - bh - 10, width: bw, height: bh)
        byId["punch"]?.frame = CGRect(x: w - bw - 14, y: bottom, width: bw, height: bh)
        byId["kick"]?.frame = CGRect(x: w - bw - 14, y: bottom - bh - 10, width: bw, height: bh)
        byId["block"]?.frame = CGRect(x: w - (bw + 10) * 2 - 14, y: bottom, width: bw, height: bh)
        byId["nitro"]?.frame = CGRect(x: w - (bw + 10) * 2 - 14, y: bottom - bh - 10, width: bw, height: bh)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scnView.frame = view.bounds
        layoutHUD()
        startOverlay.frame = view.bounds
        resultsOverlay.frame = view.bounds
    }

    private func buildStartOverlay() {
        startOverlay.backgroundColor = UIColor(white: 0, alpha: 0.55)
        let title = UILabel()
        title.text = "RASH HOUR: BOSTON"
        title.font = .systemFont(ofSize: 34, weight: .black)
        title.textColor = UIColor(red: 1, green: 0.72, blue: 0.35, alpha: 1)
        title.textAlignment = .center
        let sub = UILabel()
        sub.text = "Route 1 — Storrow Drive · Sunset\nCombat racing: punch, kick, block, grab the win."
        sub.numberOfLines = 2
        sub.font = .systemFont(ofSize: 16)
        sub.textColor = .white
        sub.textAlignment = .center
        steeringControl.selectedSegmentIndex = 2
        steeringControl.addTarget(self, action: #selector(steeringChanged), for: .valueChanged)
        let start = UIButton(type: .system)
        start.setTitle("🏁  START RACE", for: .normal)
        start.titleLabel?.font = .boldSystemFont(ofSize: 22)
        start.setTitleColor(.black, for: .normal)
        start.backgroundColor = UIColor(red: 1, green: 0.72, blue: 0.35, alpha: 1)
        start.layer.cornerRadius = 14
        start.addTarget(self, action: #selector(startRace), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [title, sub, steeringControl, start])
        stack.axis = .vertical
        stack.spacing = 18
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        startOverlay.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: startOverlay.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: startOverlay.centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualTo: startOverlay.widthAnchor, multiplier: 0.9),
            start.widthAnchor.constraint(equalToConstant: 260),
            start.heightAnchor.constraint(equalToConstant: 56),
        ])
        view.addSubview(startOverlay)
    }

    private func buildResultsOverlay() {
        resultsOverlay.backgroundColor = UIColor(white: 0, alpha: 0.65)
        resultsOverlay.isHidden = true
        resultsText.numberOfLines = 0
        resultsText.font = .monospacedSystemFont(ofSize: 16, weight: .medium)
        resultsText.textColor = .white
        let again = UIButton(type: .system)
        again.setTitle("↻  RACE AGAIN", for: .normal)
        again.titleLabel?.font = .boldSystemFont(ofSize: 20)
        again.setTitleColor(.black, for: .normal)
        again.backgroundColor = UIColor(red: 1, green: 0.72, blue: 0.35, alpha: 1)
        again.layer.cornerRadius = 12
        again.addTarget(self, action: #selector(startRace), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [resultsText, again])
        stack.axis = .vertical
        stack.spacing = 16
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        resultsOverlay.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: resultsOverlay.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: resultsOverlay.centerYAnchor),
            again.widthAnchor.constraint(equalToConstant: 240),
            again.heightAnchor.constraint(equalToConstant: 52),
        ])
        view.addSubview(resultsOverlay)
    }

    // MARK: - Actions

    @objc private func steeringChanged() {
        steeringMode = SteeringMode(rawValue: steeringControl.selectedSegmentIndex) ?? .both
    }

    @objc private func startRace() {
        race = RaceState(routeLengthMeters: Route1.totalLength)
        race.rivalDistances = rivals.map { $0.distance }
        countdown = 3.0
        lateral = 0
        crashCooldown = 0
        combatCooldown = 0
        for i in rivals.indices {
            rivals[i].distance = Double(i) * 6 - 10
            rivals[i].state.repairFull()
            rivals[i].finishSeconds = nil
            rivals[i].wreckTimer = 0
        }
        spawnTrafficPositions()
        startOverlay.isHidden = true
        resultsOverlay.isHidden = true
    }

    private func spawnTrafficPositions() {
        for i in traffic.indices {
            traffic[i].distance = race.distanceMeters + 120 + Double(i) * 300 + Double(i % 3) * 40
        }
    }

    @objc private func punchTapped() { attemptHit(kick: false) }
    @objc private func kickTapped() { attemptHit(kick: true) }

    private func attemptHit(kick: Bool) {
        guard race.phase == .racing, combatCooldown <= 0 else { return }
        combatCooldown = 0.45
        animateFist(kick: kick)
        // Nearest rival within striking range alongside the player.
        var bestIndex: Int?
        var bestGap = Double.greatestFiniteMagnitude
        for i in rivals.indices {
            let gap = abs(rivals[i].distance - race.distanceMeters)
            if gap < 3.2 && abs(rivals[i].lateral - lateral) < 2.4 && gap < bestGap {
                bestGap = gap
                bestIndex = i
            }
        }
        guard let idx = bestIndex else { return }
        if blockHeld { return } // blocked swings whiff — keep it fair
        rivals[idx].state.applyHit()
        let wrecked = rivals[idx].state.isWrecked
        if wrecked { rivals[idx].wreckTimer = 4 }
        race.registerHitLanded(rivalWrecked: wrecked)
        haptics.impactOccurred()
    }

    private func animateFist(kick: Bool) {
        let fistName = lateral >= 0 ? "rightFist" : "leftFist"
        guard let fist = playerNode.childNode(withName: fistName, recursively: true) else { return }
        let original = fist.position
        var out = original
        out.x += lateral >= 0 ? 0.45 : -0.45
        if kick { out.y -= 0.25 }
        fist.runAction(SCNAction.sequence([
            SCNAction.move(to: out, duration: 0.08),
            SCNAction.move(to: original, duration: 0.14),
        ]))
    }

    // MARK: - Simulation

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt = lastTime == 0 ? 0.016 : min(0.05, time - lastTime)
        lastTime = time
        DispatchQueue.main.async { [weak self] in self?.step(dt: dt, time: time) }
    }

    private func step(dt: Double, time: TimeInterval) {
        crashCooldown = max(0, crashCooldown - dt)
        combatCooldown = max(0, combatCooldown - dt)

        if race.phase == .countdown {
            countdown -= dt
            countdownLabel.text = countdown > 0.5 ? "\(Int(ceil(countdown)))" : "GO!"
            if countdown <= 0 {
                race.phase = .racing
                countdownLabel.text = ""
            }
        } else {
            countdownLabel.text = ""
        }

        // Steering: touch and/or tilt per setting.
        var steer = 0.0
        if steeringMode != .tilt { steer += steerInput }
        if steeringMode != .touch { steer += tiltInput }
        steer = max(-1, min(1, steer))

        // Speed model.
        let maxSpeed = nitroHeld && race.phase == .racing ? 235.0 : 198.0
        if race.phase == .racing {
            race.speedKmh = min(maxSpeed, race.speedKmh + (nitroHeld ? 55 : 26) * dt)
            if brakeHeld { race.speedKmh = max(0, race.speedKmh - 90 * dt) }
        } else {
            race.speedKmh = max(0, race.speedKmh - 60 * dt)
        }
        race.speedKmh = max(0, race.speedKmh - race.speedKmh * 0.12 * dt) // drag

        lateral += steer * dt * (4.5 + race.speedKmh * 0.02)
        lateral = max(-4.4, min(4.4, lateral))

        race.rivalDistances = rivals.map { $0.distance }
        race.advance(seconds: dt)
        updateRivals(dt: dt)
        updateTraffic(dt: dt)
        updateCop(dt: dt, time: time)
        placeNodes(time: time)
        updateHUD()

        if race.phase == .finished || race.phase == .wrecked {
            showResults()
        }
    }

    private func updateRivals(dt: Double) {
        for i in rivals.indices {
            if rivals[i].wreckTimer > 0 {
                rivals[i].wreckTimer -= dt
                rivals[i].speedKmh = max(0, rivals[i].speedKmh - 120 * dt)
            } else {
                // Rubber-banding keeps the fight close.
                let gap = rivals[i].distance - race.distanceMeters
                let target = 168 + Double(i) * 3 + (gap < -30 ? 22 : 0) - (gap > 60 ? 18 : 0)
                rivals[i].speedKmh += (target - rivals[i].speedKmh) * min(1, dt * 0.8)
            }
            rivals[i].distance += rivals[i].speedKmh / 3.6 * dt
            rivals[i].lateral += sin(rivals[i].distance * 0.01 + Double(i)) * dt * 1.2
            rivals[i].lateral = max(-4.2, min(4.2, rivals[i].lateral))
            if rivals[i].finishSeconds == nil && rivals[i].distance >= Route1.totalLength {
                rivals[i].finishSeconds = race.elapsedSeconds
            }
            // Rivals fight back when alongside the player.
            if abs(rivals[i].distance - race.distanceMeters) < 2.6,
               abs(rivals[i].lateral - lateral) < 2.0,
               race.phase == .racing, crashCooldown <= 0,
               Int(race.elapsedSeconds * 2) % 7 == 0 {
                race.rider.applyHit()
                crashCooldown = 1.0
                haptics.impactOccurred()
            }
        }
    }

    private func updateTraffic(dt: Double) {
        for i in traffic.indices {
            traffic[i].distance += traffic[i].speedKmh / 3.6 * dt
            // Recycle cars that fall far behind the player.
            if traffic[i].distance < race.distanceMeters - 40 {
                traffic[i].distance = race.distanceMeters + 500 + Double.random(in: 0...500)
                traffic[i].lateral = Double([-3.4, 0, 3.4].randomElement() ?? 0)
            }
            // Near miss + collision.
            let dz = traffic[i].distance - race.distanceMeters
            let dx = abs(traffic[i].lateral - lateral)
            if race.phase == .racing && crashCooldown <= 0 {
                if abs(dz) < 2.4 && dx < 1.25 {
                    race.registerCrash(intoTraffic: true)
                    crashCooldown = 1.0
                    haptics.impactOccurred(intensity: 1.0)
                } else if abs(dz) < 2.4 && dx < 2.3 {
                    race.registerNearMiss()
                    crashCooldown = 0.8 // one payout per car pass
                }
            }
        }
    }

    private func updateCop(dt: Double, time: TimeInterval) {
        let shouldBeActive = race.heat.stars >= 2 && race.phase == .racing
        if shouldBeActive && copNode == nil {
            copNode = VehicleFactory.policeCruiser()
            scene.rootNode.addChildNode(copNode!)
        }
        copActive = shouldBeActive
        guard let cop = copNode else { return }
        cop.isHidden = !copActive
        guard copActive else { return }
        // Cop sits ~14 m behind the player, matching speed.
        let copDistance = race.distanceMeters - 14
        let centre = RoadMath.centreX(atDistance: max(0, copDistance))
        cop.position = SCNVector3(centre + Float(lateral * 0.7), 0, RoadMath.z(forDistance: max(0, copDistance)))
        let flash = sin(time * 14) > 0
        cop.childNode(withName: "lightRed", recursively: true)?.isHidden = !flash
        cop.childNode(withName: "lightBlue", recursively: true)?.isHidden = flash
        if let spot = cop.childNode(withName: "copSpot", recursively: true)?.light {
            spot.intensity = flash ? 300 : 60
        }
    }

    private func placeNodes(time: TimeInterval) {
        let d = race.distanceMeters
        let centre = RoadMath.centreX(atDistance: d)
        playerNode.position = SCNVector3(centre + Float(lateral), 0, RoadMath.z(forDistance: d))
        // Lean into steering + curve.
        let curve = Route1.curve(atMeters: d)
        playerNode.eulerAngles = SCNVector3(0, Float(-curve * 0.10), Float(-(steerForLean()) * 0.38))
        spinWheels(node: playerNode, speedKmh: race.speedKmh, time: time)

        for rival in rivals {
            let c = RoadMath.centreX(atDistance: max(0, rival.distance))
            rival.node.position = SCNVector3(c + Float(rival.lateral), 0, RoadMath.z(forDistance: max(0, rival.distance)))
            rival.node.eulerAngles.z = Float(sin(rival.distance * 0.02) * 0.08)
            spinWheels(node: rival.node, speedKmh: rival.speedKmh, time: time)
        }
        for car in traffic {
            let c = RoadMath.centreX(atDistance: max(0, car.distance))
            car.node.position = SCNVector3(c + Float(car.lateral), 0, RoadMath.z(forDistance: max(0, car.distance)))
        }
        // Chase camera: behind + above, FOV widens slightly with speed.
        let camPos = SCNVector3(centre + Float(lateral * 0.82), 3.1, RoadMath.z(forDistance: d) + 7.6)
        cameraRig.position = camPos
        cameraRig.look(at: SCNVector3(centre + Float(lateral), 1.0, RoadMath.z(forDistance: d) - 18))
        cameraRig.camera?.fieldOfView = CGFloat(68 + min(10, race.speedKmh * 0.04))
    }

    private func steerForLean() -> Double {
        var steer = 0.0
        if steeringMode != .tilt { steer += steerInput }
        if steeringMode != .touch { steer += tiltInput }
        return max(-1, min(1, steer))
    }

    private func spinWheels(node: SCNNode, speedKmh: Double, time: TimeInterval) {
        let angle = Float(time * speedKmh * 0.11)
        for name in ["frontWheel", "rearWheel"] {
            node.childNode(withName: name, recursively: true)?.eulerAngles.x = angle
        }
    }

    // MARK: - HUD / results

    private func updateHUD() {
        positionLabel.text = "POS \(race.position)/8"
        speedLabel.text = "\(race.speedMph) MPH"
        cashLabel.text = "💵 $\(race.cash)"
        heatLabel.text = "🚔 Heat: " + String(repeating: "★", count: race.heat.stars) + String(repeating: "☆", count: 5 - race.heat.stars)
        if let next = Route1.nextLandmark(afterMeters: race.distanceMeters) {
            landmarkLabel.text = "➜ \(next.name) · \(Int(next.metersAway)) m"
        } else {
            landmarkLabel.text = "➜ Finish"
        }
        healthBar.progress = Float(race.rider.health / 100)
        bikeBar.progress = Float(race.rider.bikeHealth / 100)
        progressBar.progress = Float(race.progress)
    }

    private func showResults() {
        guard resultsOverlay.isHidden else { return }
        let rows = StandingsBuilder.build(
            playerName: "YOU",
            player: race,
            rivals: rivals.map { (name: $0.name, distance: $0.distance, finishSeconds: $0.finishSeconds) })
        var lines = [race.phase == .wrecked ? "💥 WRECKED" : "🏁 FINISH — POS \(race.position)/8", ""]
        lines.append("Time \(String(format: "%.1f", race.elapsedSeconds))s · Cash $\(race.cash)")
        lines.append("Takedowns \(race.takedowns) · Hits \(race.hitsLanded) · Near misses \(race.nearMisses)")
        lines.append("")
        for (i, row) in rows.enumerated() {
            let t = row.finishSeconds.map { String(format: "%.1fs", $0) } ?? "DNF"
            lines.append("\(i + 1). \(row.name)\(row.isPlayer ? " ★" : "") — \(t)")
        }
        resultsText.text = lines.joined(separator: "\n")
        resultsOverlay.isHidden = false
    }
}
