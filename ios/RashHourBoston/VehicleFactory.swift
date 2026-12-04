import SceneKit
import UIKit

// MARK: - SceneKit geometry builders: vehicles, people, Boston scenery.
// Everything is built from primitives with PBR-style materials so the game
// is true 3D (Metal-backed SceneKit) with no external model files needed.

enum Materials {
    static func pbr(color: UIColor, metalness: CGFloat = 0.1, roughness: CGFloat = 0.5) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.metalness.contents = metalness
        m.roughness.contents = roughness
        return m
    }

    static func emissive(color: UIColor, intensity: CGFloat = 1.0) -> SCNMaterial {
        let m = SCNMaterial()
        m.diffuse.contents = UIColor.black
        m.emission.contents = color
        m.emission.intensity = intensity
        return m
    }

    static let asphalt = pbr(color: UIColor(red: 0.13, green: 0.13, blue: 0.15, alpha: 1), roughness: 0.95)
    static let lanePaint = pbr(color: UIColor(white: 0.9, alpha: 1), roughness: 0.8)
    static let grass = pbr(color: UIColor(red: 0.16, green: 0.32, blue: 0.14, alpha: 1), roughness: 1)
    static let river = pbr(color: UIColor(red: 0.10, green: 0.25, blue: 0.38, alpha: 1), metalness: 0.6, roughness: 0.25)
    static let tyre = pbr(color: UIColor(white: 0.05, alpha: 1), roughness: 0.9)
    static let chrome = pbr(color: UIColor(white: 0.75, alpha: 1), metalness: 0.9, roughness: 0.2)
    static let darkGlass = pbr(color: UIColor(red: 0.05, green: 0.08, blue: 0.12, alpha: 1), metalness: 0.7, roughness: 0.15)
}

private func box(_ w: CGFloat, _ h: CGFloat, _ l: CGFloat, _ material: SCNMaterial) -> SCNNode {
    let g = SCNBox(width: w, height: h, length: l, chamferRadius: 0.02)
    g.materials = [material]
    return SCNNode(geometry: g)
}

private func cylinder(radius: CGFloat, height: CGFloat, material: SCNMaterial) -> SCNNode {
    let g = SCNCylinder(radius: radius, height: height)
    g.materials = [material]
    return SCNNode(geometry: g)
}

private func sphere(radius: CGFloat, material: SCNMaterial) -> SCNNode {
    let g = SCNSphere(radius: radius)
    g.materials = [material]
    return SCNNode(geometry: g)
}

enum VehicleFactory {

    // MARK: Motorcycle + rider

    static func motorcycle(bodyColor: UIColor) -> SCNNode {
        let bike = SCNNode()
        let paint = Materials.pbr(color: bodyColor, metalness: 0.5, roughness: 0.3)

        // Wheels (torus tyres + hub discs), lying in the YZ plane.
        for z in [Float(0.85), Float(-0.85)] {
            let wheel = SCNNode()
            let tyreGeo = SCNTorus(ringRadius: 0.30, pipeRadius: 0.09)
            tyreGeo.materials = [Materials.tyre]
            let tyre = SCNNode(geometry: tyreGeo)
            tyre.rotation = SCNVector4(0, 1, 0, Float.pi / 2)
            wheel.addChildNode(tyre)
            let hub = cylinder(radius: 0.16, height: 0.07, material: Materials.chrome)
            hub.rotation = SCNVector4(0, 0, 1, Float.pi / 2)
            wheel.addChildNode(hub)
            wheel.position = SCNVector3(0, 0.39, z)
            wheel.name = z > 0 ? "frontWheel" : "rearWheel"
            bike.addChildNode(wheel)
        }

        // Frame / tank / tail / fairing.
        let tank = box(0.34, 0.28, 0.85, paint)
        tank.position = SCNVector3(0, 0.72, 0.05)
        bike.addChildNode(tank)
        let tail = box(0.26, 0.16, 0.55, paint)
        tail.position = SCNVector3(0, 0.82, -0.62)
        tail.rotation = SCNVector4(1, 0, 0, Float(-0.12))
        bike.addChildNode(tail)
        let fairing = box(0.38, 0.42, 0.45, paint)
        fairing.position = SCNVector3(0, 0.66, 0.62)
        bike.addChildNode(fairing)
        let engine = box(0.30, 0.30, 0.55, Materials.pbr(color: UIColor(white: 0.25, alpha: 1), metalness: 0.8, roughness: 0.35))
        engine.position = SCNVector3(0, 0.42, 0)
        bike.addChildNode(engine)
        let exhaust = cylinder(radius: 0.05, height: 0.7, material: Materials.chrome)
        exhaust.rotation = SCNVector4(1, 0, 0, Float.pi / 2)
        exhaust.position = SCNVector3(0.20, 0.38, -0.35)
        bike.addChildNode(exhaust)

        // Headlight + taillight.
        let head = sphere(radius: 0.09, material: Materials.emissive(color: UIColor(red: 1, green: 0.95, blue: 0.8, alpha: 1), intensity: 2))
        head.position = SCNVector3(0, 0.74, 0.88)
        bike.addChildNode(head)
        let tailLight = box(0.16, 0.06, 0.04, Materials.emissive(color: .red, intensity: 2))
        tailLight.position = SCNVector3(0, 0.86, -0.92)
        bike.addChildNode(tailLight)

        // Rider: leathers, boots, arms to bars, helmet with visor.
        let rider = SCNNode()
        let leathers = Materials.pbr(color: UIColor(white: 0.10, alpha: 1), roughness: 0.7)
        let torso = box(0.36, 0.55, 0.24, leathers)
        torso.position = SCNVector3(0, 1.18, -0.18)
        torso.rotation = SCNVector4(1, 0, 0, Float(0.45))
        rider.addChildNode(torso)
        for side in [Float(-1), Float(1)] {
            let arm = box(0.11, 0.11, 0.55, leathers)
            arm.position = SCNVector3(side * 0.24, 1.22, 0.18)
            arm.rotation = SCNVector4(1, 0, 0, Float(0.9))
            rider.addChildNode(arm)
            let leg = box(0.13, 0.5, 0.13, leathers)
            leg.position = SCNVector3(side * 0.22, 0.78, -0.05)
            leg.rotation = SCNVector4(1, 0, 0, Float(-0.5))
            rider.addChildNode(leg)
            // Punch / kick limb pivots (animated by the game controller).
            let fist = sphere(radius: 0.08, material: leathers)
            fist.position = SCNVector3(side * 0.26, 1.18, 0.48)
            fist.name = side < 0 ? "leftFist" : "rightFist"
            rider.addChildNode(fist)
        }
        let helmet = sphere(radius: 0.17, material: Materials.pbr(color: bodyColor, metalness: 0.4, roughness: 0.25))
        helmet.position = SCNVector3(0, 1.52, -0.02)
        rider.addChildNode(helmet)
        let visor = box(0.26, 0.09, 0.06, Materials.darkGlass)
        visor.position = SCNVector3(0, 1.54, 0.14)
        rider.addChildNode(visor)
        bike.addChildNode(rider)
        bike.name = "bike"
        return bike
    }

    // MARK: Traffic car

    static func car(color: UIColor) -> SCNNode {
        let car = SCNNode()
        let paint = Materials.pbr(color: color, metalness: 0.6, roughness: 0.3)
        let body = box(1.75, 0.55, 4.1, paint)
        body.position = SCNVector3(0, 0.55, 0)
        car.addChildNode(body)
        let cabin = box(1.55, 0.5, 2.0, Materials.darkGlass)
        cabin.position = SCNVector3(0, 1.05, -0.15)
        car.addChildNode(cabin)
        for x in [Float(-0.8), Float(0.8)] {
            for z in [Float(1.3), Float(-1.3)] {
                let wheel = cylinder(radius: 0.33, height: 0.22, material: Materials.tyre)
                wheel.rotation = SCNVector4(0, 0, 1, Float.pi / 2)
                wheel.position = SCNVector3(x, 0.33, z)
                car.addChildNode(wheel)
            }
        }
        for x in [Float(-0.6), Float(0.6)] {
            let hl = box(0.3, 0.12, 0.05, Materials.emissive(color: UIColor(red: 1, green: 0.96, blue: 0.85, alpha: 1), intensity: 1.6))
            hl.position = SCNVector3(x, 0.62, 2.06)
            car.addChildNode(hl)
            let tl = box(0.3, 0.10, 0.05, Materials.emissive(color: .red, intensity: 1.6))
            tl.position = SCNVector3(x, 0.66, -2.06)
            car.addChildNode(tl)
        }
        car.name = "car"
        return car
    }

    // MARK: Police cruiser (with light bar nodes the controller flashes)

    static func policeCruiser() -> SCNNode {
        let cruiser = car(color: UIColor(white: 0.92, alpha: 1))
        cruiser.name = "cop"
        let stripe = box(1.78, 0.2, 4.12, Materials.pbr(color: UIColor(red: 0.05, green: 0.08, blue: 0.25, alpha: 1), metalness: 0.4, roughness: 0.4))
        stripe.position = SCNVector3(0, 0.48, 0)
        cruiser.addChildNode(stripe)
        let barBase = box(1.1, 0.07, 0.3, Materials.pbr(color: UIColor(white: 0.08, alpha: 1)))
        barBase.position = SCNVector3(0, 1.36, -0.15)
        cruiser.addChildNode(barBase)
        let redLight = box(0.5, 0.12, 0.26, Materials.emissive(color: .red, intensity: 3))
        redLight.position = SCNVector3(-0.28, 1.45, -0.15)
        redLight.name = "lightRed"
        cruiser.addChildNode(redLight)
        let blueLight = box(0.5, 0.12, 0.26, Materials.emissive(color: .blue, intensity: 3))
        blueLight.position = SCNVector3(0.28, 1.45, -0.15)
        blueLight.name = "lightBlue"
        cruiser.addChildNode(blueLight)
        let spot = SCNNode()
        let light = SCNLight()
        light.type = .spot
        light.color = UIColor(red: 0.6, green: 0.7, blue: 1, alpha: 1)
        light.intensity = 0 // flashed by the controller
        spot.light = light
        spot.position = SCNVector3(0, 1.6, 0)
        spot.name = "copSpot"
        cruiser.addChildNode(spot)
        return cruiser
    }
}

// MARK: - Scenery builders

enum SceneryFactory {

    static func tree() -> SCNNode {
        let tree = SCNNode()
        let trunk = cylinder(radius: 0.14, height: 1.6, material: Materials.pbr(color: UIColor(red: 0.30, green: 0.20, blue: 0.12, alpha: 1), roughness: 1))
        trunk.position = SCNVector3(0, 0.8, 0)
        tree.addChildNode(trunk)
        let leafMat = Materials.pbr(color: UIColor(red: 0.15, green: 0.35, blue: 0.13, alpha: 1), roughness: 1)
        for (y, r) in [(Float(2.2), CGFloat(1.1)), (Float(3.0), CGFloat(0.85)), (Float(3.7), CGFloat(0.6))] {
            let blob = sphere(radius: r, material: leafMat)
            blob.position = SCNVector3(0, y, 0)
            tree.addChildNode(blob)
        }
        return tree
    }

    static func lamp() -> SCNNode {
        let lamp = SCNNode()
        let pole = cylinder(radius: 0.06, height: 5.2, material: Materials.pbr(color: UIColor(white: 0.2, alpha: 1), metalness: 0.7, roughness: 0.4))
        pole.position = SCNVector3(0, 2.6, 0)
        lamp.addChildNode(pole)
        let bulb = sphere(radius: 0.16, material: Materials.emissive(color: UIColor(red: 1, green: 0.75, blue: 0.4, alpha: 1), intensity: 2.5))
        bulb.position = SCNVector3(0, 5.25, 0)
        lamp.addChildNode(bulb)
        let glow = SCNNode()
        let light = SCNLight()
        light.type = .omni
        light.color = UIColor(red: 1, green: 0.7, blue: 0.4, alpha: 1)
        light.intensity = 120
        light.attenuationEndDistance = 14
        glow.light = light
        glow.position = SCNVector3(0, 5.2, 0)
        lamp.addChildNode(glow)
        return lamp
    }

    /// Spectator / pedestrian figure for the Esplanade.
    static func person(shirt: UIColor) -> SCNNode {
        let p = SCNNode()
        let legs = box(0.26, 0.7, 0.16, Materials.pbr(color: UIColor(white: 0.15, alpha: 1), roughness: 0.9))
        legs.position = SCNVector3(0, 0.35, 0)
        p.addChildNode(legs)
        let torso = box(0.34, 0.55, 0.18, Materials.pbr(color: shirt, roughness: 0.9))
        torso.position = SCNVector3(0, 0.97, 0)
        p.addChildNode(torso)
        let head = sphere(radius: 0.13, material: Materials.pbr(color: UIColor(red: 0.85, green: 0.65, blue: 0.5, alpha: 1), roughness: 0.7))
        head.position = SCNVector3(0, 1.42, 0)
        p.addChildNode(head)
        return p
    }

    /// Downtown skyline silhouette block with lit windows.
    static func tower(height: Float, width: Float, tint: UIColor) -> SCNNode {
        let tower = SCNNode()
        let body = box(CGFloat(width), CGFloat(height), CGFloat(width), Materials.pbr(color: tint, roughness: 0.85))
        body.position = SCNVector3(0, height / 2, 0)
        tower.addChildNode(body)
        let windowMat = Materials.emissive(color: UIColor(red: 1, green: 0.8, blue: 0.45, alpha: 1), intensity: 0.9)
        var rng = SystemRandomNumberGenerator()
        for row in 0..<Int(height / 1.6) {
            for col in 0..<3 where Bool.random(using: &rng) {
                let win = box(0.5, 0.6, 0.05, windowMat)
                win.position = SCNVector3(Float(col - 1) * width * 0.28, 1.2 + Float(row) * 1.6, width / 2 + 0.03)
                tower.addChildNode(win)
            }
        }
        return tower
    }

    /// Hatch Shell: open bandshell arc + stage slab.
    static func hatchShell() -> SCNNode {
        let shell = SCNNode()
        let stage = box(10, 0.5, 6, Materials.pbr(color: UIColor(white: 0.55, alpha: 1), roughness: 0.9))
        stage.position = SCNVector3(0, 0.25, 0)
        shell.addChildNode(stage)
        let arcGeo = SCNTorus(ringRadius: 4.2, pipeRadius: 0.55)
        arcGeo.materials = [Materials.pbr(color: UIColor(red: 0.75, green: 0.68, blue: 0.55, alpha: 1), roughness: 0.8)]
        let arc = SCNNode(geometry: arcGeo)
        arc.position = SCNVector3(0, 0.4, -1.5)
        shell.addChildNode(arc)
        return shell
    }

    /// Suspension-bridge tower pair + cables (Mass Ave / Zakim-style set piece).
    static func bridge() -> SCNNode {
        let bridge = SCNNode()
        let towerMat = Materials.pbr(color: UIColor(white: 0.65, alpha: 1), metalness: 0.3, roughness: 0.6)
        for x in [Float(-5.5), Float(5.5)] {
            let pillar = box(1.0, 26, 1.0, towerMat)
            pillar.position = SCNVector3(x, 13, 0)
            bridge.addChildNode(pillar)
        }
        let cross = box(12, 1.0, 1.0, towerMat)
        cross.position = SCNVector3(0, 24, 0)
        bridge.addChildNode(cross)
        let cableMat = Materials.pbr(color: UIColor(white: 0.8, alpha: 1), metalness: 0.8, roughness: 0.3)
        for x in [Float(-5.5), Float(5.5)] {
            let cable = cylinder(radius: 0.07, height: 30, material: cableMat)
            cable.position = SCNVector3(x, 12, 14)
            cable.rotation = SCNVector4(1, 0, 0, Float(0.72))
            bridge.addChildNode(cable)
        }
        return bridge
    }

    /// Overhead road sign gantry with a landmark name plate.
    static func signGantry(text: String) -> SCNNode {
        let gantry = SCNNode()
        let mat = Materials.pbr(color: UIColor(white: 0.3, alpha: 1), metalness: 0.6, roughness: 0.5)
        for x in [Float(-6.5), Float(6.5)] {
            let post = box(0.3, 6.5, 0.3, mat)
            post.position = SCNVector3(x, 3.25, 0)
            gantry.addChildNode(post)
        }
        let beam = box(13.5, 0.35, 0.35, mat)
        beam.position = SCNVector3(0, 6.4, 0)
        gantry.addChildNode(beam)
        let plate = box(6.5, 1.5, 0.12, Materials.pbr(color: UIColor(red: 0.05, green: 0.35, blue: 0.2, alpha: 1), roughness: 0.6))
        plate.position = SCNVector3(0, 5.3, 0)
        gantry.addChildNode(plate)
        // Text rendered as a texture-free SCNText for the landmark name.
        let textGeo = SCNText(string: text, extrusionDepth: 0.05)
        textGeo.font = UIFont.boldSystemFont(ofSize: 0.9)
        textGeo.materials = [Materials.pbr(color: .white, roughness: 0.6)]
        let label = SCNNode(geometry: textGeo)
        let (minB, maxB) = textGeo.boundingBox
        label.position = SCNVector3(-(maxB.x - minB.x) / 2, 4.85, 0.1)
        gantry.addChildNode(label)
        return gantry
    }
}
