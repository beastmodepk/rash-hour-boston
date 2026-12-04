import Foundation

// MARK: - Route 1: Storrow Drive, Boston (stylised, compressed geography)

struct TrackSegment {
    /// Length of this segment in meters.
    let length: Double
    /// Lateral curve: -1 (hard left) ... 1 (hard right), applied gradually.
    let curve: Double
    /// Roadside flavour for scenery placement.
    enum Side: Equatable { case river, park, brownstones, highway }
    let leftSide: Side
    let rightSide: Side
}

struct Landmark {
    let name: String
    /// Distance along the route where the landmark sits.
    let atMeters: Double
    let side: TrackSegment.Side
}

enum Route1 {
    static let name = "Storrow Drive"
    static let segments: [TrackSegment] = [
        TrackSegment(length: 500, curve: 0.10, leftSide: .highway, rightSide: .river),      // Leverett Connector start
        TrackSegment(length: 700, curve: -0.25, leftSide: .park, rightSide: .river),        // Esplanade bend
        TrackSegment(length: 600, curve: 0.05, leftSide: .park, rightSide: .river),         // Hatch Shell straight
        TrackSegment(length: 650, curve: 0.35, leftSide: .brownstones, rightSide: .river),   // Back Bay sweep
        TrackSegment(length: 700, curve: -0.15, leftSide: .brownstones, rightSide: .river),  // Mass Ave Bridge
        TrackSegment(length: 650, curve: 0.20, leftSide: .park, rightSide: .river),         // Kenmore run
        TrackSegment(length: 600, curve: -0.30, leftSide: .highway, rightSide: .river),      // BU Bridge finish approach
    ]

    static var totalLength: Double { segments.reduce(0) { $0 + $1.length } }

    static let landmarks: [Landmark] = [
        Landmark(name: "Leverett Connector", atMeters: 60, side: .highway),
        Landmark(name: "Charles River Esplanade", atMeters: 800, side: .park),
        Landmark(name: "Hatch Shell", atMeters: 1500, side: .park),
        Landmark(name: "Mass Ave Bridge", atMeters: 2600, side: .river),
        Landmark(name: "Kenmore Square", atMeters: 3400, side: .brownstones),
        Landmark(name: "BU Bridge — Finish", atMeters: totalLength - 120, side: .river),
    ]

    /// Curve value at a given distance along the route.
    static func curve(atMeters distance: Double) -> Double {
        var remaining = distance
        for segment in segments {
            if remaining <= segment.length { return segment.curve }
            remaining -= segment.length
        }
        return segments.last?.curve ?? 0
    }

    /// Next landmark name + distance remaining, for the HUD.
    static func nextLandmark(afterMeters distance: Double) -> (name: String, metersAway: Double)? {
        for landmark in landmarks where landmark.atMeters > distance {
            return (landmark.name, landmark.atMeters - distance)
        }
        return nil
    }
}

// MARK: - Road geometry helpers

enum RoadMath {
    static let roadWidth: Float = 11.0
    static let laneCount = 3

    /// World Z for a route distance (player travels toward -Z).
    static func z(forDistance d: Double) -> Float { Float(-d) }

    /// Lateral offset of the road centre at a distance, integrating curve.
    /// Sampled coarsely (every 50 m) — good enough for scenery placement.
    static func centreX(atDistance target: Double) -> Float {
        var x = 0.0
        var d = 0.0
        let step = 50.0
        while d < target {
            x += Route1.curve(atMeters: d) * step * 0.06
            d += step
        }
        return Float(x)
    }
}
