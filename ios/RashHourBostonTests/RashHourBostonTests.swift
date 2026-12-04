import XCTest
@testable import RashHourBoston

final class RashHourBostonTests: XCTestCase {

    func testRouteLengthIsSumOfSegments() {
        XCTAssertGreaterThan(Route1.totalLength, 4000)
        XCTAssertEqual(Route1.totalLength, Route1.segments.reduce(0) { $0 + $1.length }, accuracy: 0.001)
    }

    func testPositionCountsRivalsAhead() {
        var race = RaceState(routeLengthMeters: Route1.totalLength)
        race.distanceMeters = 100
        race.rivalDistances = [50, 150, 300, 20]
        XCTAssertEqual(race.position, 3)
    }

    func testNearMissPaysCash() {
        var race = RaceState(routeLengthMeters: Route1.totalLength)
        race.registerNearMiss()
        race.registerNearMiss()
        XCTAssertEqual(race.cash, 2 * Scoring.nearMissCash)
        XCTAssertEqual(race.nearMisses, 2)
    }

    func testTakedownPaysAndRaisesHeat() {
        var race = RaceState(routeLengthMeters: Route1.totalLength)
        race.registerHitLanded(rivalWrecked: true)
        XCTAssertEqual(race.takedowns, 1)
        XCTAssertEqual(race.cash, Scoring.hitLandedCash + Scoring.takedownCash)
        XCTAssertGreaterThan(race.heat.stars, 0)
    }

    func testCrashDamagesBikeAndSlows() {
        var race = RaceState(routeLengthMeters: Route1.totalLength)
        race.phase = .racing
        race.speedKmh = 180
        race.registerCrash(intoTraffic: true)
        XCTAssertLessThan(race.rider.bikeHealth, 100)
        XCTAssertLessThanOrEqual(race.speedKmh, 30)
        XCTAssertEqual(race.phase, .racing) // one crash is not a wreck
    }

    func testRepeatedCrashesWreck() {
        var race = RaceState(routeLengthMeters: Route1.totalLength)
        race.phase = .racing
        for _ in 0..<6 { race.registerCrash(intoTraffic: true) }
        XCTAssertTrue(race.rider.isWrecked)
        XCTAssertEqual(race.phase, .wrecked)
    }

    func testFinishAwardsBonusAndEndsRace() {
        var race = RaceState(routeLengthMeters: 100)
        race.phase = .racing
        race.speedKmh = 120
        race.rivalDistances = []
        race.advance(seconds: 5)
        XCTAssertEqual(race.phase, .finished)
        XCTAssertEqual(race.cash, Scoring.finishBonusByPosition[1] ?? 0)
        XCTAssertEqual(race.progress, 1, accuracy: 0.001)
    }

    func testHeatCoolsDown() {
        var heat = HeatState()
        heat.addTakedown()
        let before = heat.points
        heat.coolDown(seconds: 4)
        XCTAssertLessThan(heat.points, before)
        XCTAssertGreaterThanOrEqual(heat.points, 0)
    }

    func testStandingsSortFinishersFirst() {
        var race = RaceState(routeLengthMeters: 100)
        race.phase = .finished
        race.elapsedSeconds = 42
        let rows = StandingsBuilder.build(
            playerName: "YOU", player: race,
            rivals: [(name: "Vex", distance: 90, finishSeconds: nil),
                     (name: "Duke", distance: 100, finishSeconds: 39.5)])
        XCTAssertEqual(rows.first?.name, "Duke")
        XCTAssertEqual(rows.last?.name, "Vex")
    }

    func testNextLandmark() {
        let next = Route1.nextLandmark(afterMeters: 100)
        XCTAssertEqual(next?.name, "Charles River Esplanade")
        XCTAssertNil(Route1.nextLandmark(afterMeters: Route1.totalLength))
    }
}
