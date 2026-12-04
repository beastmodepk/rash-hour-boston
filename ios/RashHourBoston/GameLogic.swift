import Foundation

// MARK: - Pure game logic (no SceneKit / UIKit) — unit tested in RashHourBostonTests.

/// Scoring constants for Route 1.
enum Scoring {
    static let takedownCash = 150
    static let nearMissCash = 40
    static let hitLandedCash = 25
    static let finishBonusByPosition = [1: 1000, 2: 700, 3: 500, 4: 300, 5: 200, 6: 150, 7: 100, 8: 50]
    static let crashDamage = 18.0
    static let hitDamage = 12.0
    static let trafficDamage = 22.0
}

/// Health / damage state for one rider (player or rival).
struct RiderState: Equatable {
    var health: Double = 100
    var bikeHealth: Double = 100
    var isWrecked: Bool { health <= 0 || bikeHealth <= 0 }

    mutating func applyHit() {
        health = max(0, health - Scoring.hitDamage)
    }

    mutating func applyCrash(intoTraffic: Bool) {
        let damage = intoTraffic ? Scoring.trafficDamage : Scoring.crashDamage
        bikeHealth = max(0, bikeHealth - damage)
        health = max(0, health - damage * 0.5)
    }

    mutating func repairFull() {
        health = 100
        bikeHealth = 100
    }
}

/// Police heat: rises with takedowns and hits, cools slowly over time.
struct HeatState: Equatable {
    /// 0...5 stars worth of heat, stored as 0...100 points.
    var points: Double = 0
    var stars: Int { Int(points / 20.0) }

    mutating func addTakedown() { points = min(100, points + 25) }
    mutating func addHit() { points = min(100, points + 8) }
    mutating func coolDown(seconds: Double) { points = max(0, points - seconds * 1.5) }
}

/// Whole-race state: progress, cash, position and finish handling.
struct RaceState: Equatable {
    enum Phase: Equatable { case countdown, racing, finished, wrecked }

    let routeLengthMeters: Double
    var phase: Phase = .countdown
    var distanceMeters: Double = 0
    var speedKmh: Double = 0
    var cash: Int = 0
    var takedowns: Int = 0
    var hitsLanded: Int = 0
    var nearMisses: Int = 0
    var elapsedSeconds: Double = 0
    var rider = RiderState()
    var heat = HeatState()

    /// Rival distances (meters along route) used only to compute position.
    var rivalDistances: [Double] = []

    /// 1-based race position derived from distances.
    var position: Int {
        1 + rivalDistances.filter { $0 > distanceMeters }.count
    }

    var progress: Double {
        guard routeLengthMeters > 0 else { return 0 }
        return min(1, distanceMeters / routeLengthMeters)
    }

    var speedMph: Int { Int(speedKmh * 0.621371) }

    mutating func advance(seconds dt: Double) {
        guard phase == .racing else { return }
        elapsedSeconds += dt
        distanceMeters += speedKmh / 3.6 * dt
        heat.coolDown(seconds: dt)
        if distanceMeters >= routeLengthMeters {
            distanceMeters = routeLengthMeters
            phase = .finished
            cash += Scoring.finishBonusByPosition[position] ?? 50
        }
        if rider.isWrecked {
            phase = .wrecked
        }
    }

    mutating func registerNearMiss() {
        nearMisses += 1
        cash += Scoring.nearMissCash
    }

    mutating func registerHitLanded(rivalWrecked: Bool) {
        hitsLanded += 1
        cash += Scoring.hitLandedCash
        heat.addHit()
        if rivalWrecked {
            takedowns += 1
            cash += Scoring.takedownCash
            heat.addTakedown()
        }
    }

    mutating func registerCrash(intoTraffic: Bool) {
        rider.applyCrash(intoTraffic: intoTraffic)
        speedKmh = min(speedKmh, 30)
        if rider.isWrecked { phase = .wrecked }
    }
}

/// One row of the results standings.
struct Standing: Equatable {
    let name: String
    let finishSeconds: Double?
    let cash: Int
    let isPlayer: Bool
}

enum StandingsBuilder {
    /// Sort finishers by time, then unfinished riders by distance covered.
    static func build(playerName: String,
                      player: RaceState,
                      rivals: [(name: String, distance: Double, finishSeconds: Double?)]) -> [Standing] {
        var rows: [Standing] = []
        let playerFinish: Double? = player.phase == .finished ? player.elapsedSeconds : nil
        rows.append(Standing(name: playerName, finishSeconds: playerFinish, cash: player.cash, isPlayer: true))
        for rival in rivals {
            rows.append(Standing(name: rival.name, finishSeconds: rival.finishSeconds, cash: 0, isPlayer: false))
        }
        return rows.sorted { a, b in
            switch (a.finishSeconds, b.finishSeconds) {
            case let (ta?, tb?): return ta < tb
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return a.name < b.name
            }
        }
    }
}
