import XCTest
@testable import ManorCore

final class FloorPlanTests: XCTestCase {
    let plan = Mansion.groundFloor

    func testMapRowsAreTheSameWidth() {
        XCTAssertEqual(Set(Mansion.map.map(\.count)).count, 1)
        XCTAssertEqual(plan.width, 25)
        XCTAssertEqual(plan.height, 27)
    }

    func testEveryFeatureIsOnTheFloor() {
        for f in plan.features {
            XCTAssertNotNil(plan.room(at: f.cell), "\(f.name) at \(f.cell) is not in a room")
        }
        XCTAssertEqual(Set(plan.features.map(\.cell)).count, plan.features.count, "two features share a cell")
    }

    func testEveryRoomCanReachEveryOther() {
        let start = Mansion.playerStart
        for room in plan.rooms {
            let cell = plan.cells(in: room)[0]
            XCTAssertNotNil(plan.path(from: start, to: cell), "can't reach \(room.name)")
        }
    }

    func testEveryDoorJoinsTwoRooms() {
        for room in plan.rooms {
            for door in plan.doors(of: room) {
                XCTAssertEqual(plan.roomsBeside(door: door).count, 2, "door at \(door)")
            }
        }
    }

    func testWallsBlockSightButDoorwaysDont() {
        // Kitchen to dining room through the wall: no.
        XCTAssertFalse(plan.hasLineOfSight(from: Cell(6, 1), to: Cell(8, 1)))
        // Straight through the kitchen-dining doorway: yes.
        XCTAssertTrue(plan.hasLineOfSight(from: Cell(5, 3), to: Cell(9, 3)))
        // Along the hallway: yes.
        XCTAssertTrue(plan.hasLineOfSight(from: Cell(1, 6), to: Cell(23, 7)))
    }

    func testPathGoesThroughDoors() {
        let path = plan.path(from: Cell(1, 1), to: Cell(1, 10))!
        XCTAssertTrue(path.contains(Cell(3, 5)))
        XCTAssertTrue(path.contains(Cell(3, 8)))
    }
}

final class PhraseTests: XCTestCase {
    func testRelativeDirections() {
        let me = Cell(5, 5)
        XCTAssertEqual(Phrases.whereIs(Cell(5, 2), from: me, facing: .north), "3 steps ahead")
        XCTAssertEqual(Phrases.whereIs(Cell(7, 2), from: me, facing: .north), "3 steps ahead and 2 steps to the right")
        XCTAssertEqual(Phrases.whereIs(Cell(4, 5), from: me, facing: .north), "1 step to your left")
        XCTAssertEqual(Phrases.whereIs(Cell(5, 6), from: me, facing: .north), "1 step behind you")
        // Facing east, north is to the left.
        XCTAssertEqual(Phrases.whereIs(Cell(5, 3), from: me, facing: .east), "2 steps to your left")
        XCTAssertEqual(Phrases.whereIs(me, from: me, facing: .west), "right here")
    }

    func testDescribeMentionsRoomDoorsAndFurniture() {
        let game = Game(seed: 1)
        let text = Phrases.describe(game)
        XCTAssertTrue(text.hasPrefix("Foyer, marble floor. Facing north."), text)
        XCTAssertTrue(text.contains("Front door, 1 step behind you."), text)
        XCTAssertTrue(text.contains("Door to the hallway"), text)
        XCTAssertTrue(text.contains("Coat closet"), text)
    }

    func testListenSaysWhereHeIs() {
        let game = Game(seed: 1)
        let text = Phrases.listen(game)
        XCTAssertTrue(text.contains("far away in the kitchen"), text)
    }
}

final class GameTests: XCTestCase {
    /// Runs the game for a while and returns everything that happened.
    @discardableResult
    func run(_ game: Game, seconds: Double, step: Double = 0.05) -> [GameEvent] {
        var events: [GameEvent] = []
        var t = 0.0
        while t < seconds {
            events += game.update(dt: step)
            t += step
        }
        return events
    }

    func testWalkingMovesOneStepAtATimeAndAnnouncesRooms() {
        let game = Game(seed: 2)
        game.debugPlace(hunter: Cell(1, 1))
        game.input = MoveInput(direction: 1)
        let events = run(game, seconds: 2)
        XCTAssertEqual(game.player.cell.x, 16)
        XCTAssertLessThan(game.player.cell.y, 11)
        XCTAssertTrue(events.contains { if case .footstep(.player, _, .marble, false) = $0 { return true } else { return false } })
    }

    func testWalkingIntoAWallBumps() {
        let game = Game(seed: 2)
        game.debugPlace(player: Cell(13, 9), facing: .west)
        game.input = MoveInput(direction: 1)
        let events = run(game, seconds: 0.3)
        XCTAssertEqual(game.player.cell, Cell(13, 9))
        XCTAssertTrue(events.contains(.bump(Cell(12, 9))))
    }

    func testFrontDoorNeedsTheKey() {
        let game = Game(seed: 3)
        game.debugPlace(player: Cell(16, 12), facing: .south)
        XCTAssertEqual(game.perform(.interact), [.frontDoorLocked])
        game.debugGive(.frontDoorKey)
        XCTAssertTrue(game.perform(.interact).contains(.unlockStarted))
        let events = run(game, seconds: 3)
        XCTAssertTrue(events.contains(.escaped))
        XCTAssertEqual(game.outcome, .escaped)
    }

    func testTheKeyIsSomewhereSearchableAndFindingItWorks() {
        for seed in 0..<20 {
            let game = Game(seed: UInt64(seed))
            let spot = try! XCTUnwrap(game.keyLocation)
            XCTAssertEqual(spot.kind, .searchable)
            XCTAssertNotEqual(spot.id, Mansion.tapeSpot)
            // Keep him busy far away.
            game.debugPlace(hunter: spot.cell.x < 12 ? Cell(23, 12) : Cell(1, 1))
            game.debugPlace(player: spot.cell)
            XCTAssertTrue(game.perform(.interact).contains(.searchStarted(spot)))
            let events = run(game, seconds: 1.5)
            if game.outcome == nil {
                XCTAssertTrue(events.contains(.searched(spot, found: .frontDoorKey)))
                XCTAssertTrue(game.player.items.contains(.frontDoorKey))
            }
        }
    }

    func testStudyDeskHasTheTape() {
        let game = Game(seed: 4)
        let desk = Mansion.groundFloor.feature(id: Mansion.tapeSpot)!
        game.debugPlace(hunter: Cell(23, 1))
        game.debugPlace(player: desk.cell)
        _ = game.perform(.interact)
        let events = run(game, seconds: 1.5)
        XCTAssertTrue(events.contains(.searched(desk, found: .tape(1))))
        XCTAssertTrue(events.contains(.voice(.friendTape1, from: nil)))
    }

    func testRunningInTheHallwayIsHeardFromTheKitchen() {
        let game = Game(seed: 5)
        game.debugPlace(hunter: Cell(3, 3))
        game.debugPlace(player: Cell(10, 6), facing: .east)
        game.input = MoveInput(direction: 1, run: true)
        let events = run(game, seconds: 0.6)
        XCTAssertTrue(events.contains(.hunterStateChanged(.investigate)), "\(events)")
    }

    func testWalkingOnCarpetFarAwayIsNotHeard() {
        let game = Game(seed: 6)
        game.debugPlace(hunter: Cell(1, 12))
        game.debugPlace(player: Cell(17, 2), facing: .east)
        game.input = MoveInput(direction: 1)
        let events = run(game, seconds: 1.5)
        XCTAssertFalse(events.contains(.hunterStateChanged(.investigate)))
    }

    func testHeSeesYouAndCatchesYouIfYouStand() {
        let game = Game(seed: 7, days: 1)
        game.debugPlace(hunter: Cell(14, 6))
        game.debugPlace(player: Cell(20, 6), facing: .west)
        let events = run(game, seconds: 5)
        XCTAssertTrue(events.contains(.hunterStateChanged(.chase)))
        XCTAssertTrue(events.contains(.caught))
        XCTAssertEqual(game.outcome, .caught)
    }

    func testHidingOutOfSightKeepsYouSafeFromAWanderingHunter() {
        let game = Game(seed: 8)
        let wardrobe = Mansion.groundFloor.feature(id: "wardrobe")!
        game.debugPlace(player: wardrobe.cell)
        game.debugPlace(hunter: Cell(20, 1))
        XCTAssertEqual(game.perform(.interact).first, .hid(wardrobe))
        // He walks right past while patrolling: patrolling, he doesn't open things.
        game.debugPlace(hunter: Cell(6, 12), mode: .patrol)
        run(game, seconds: 3)
        XCTAssertNil(game.outcome)
        XCTAssertFalse(game.hunter.sawPlayerHide)
    }

    func testSearchingHeOpensHidingSpotsAndSometimesFindsYou() {
        var found = 0, opened = 0
        for seed in 0..<40 {
            let game = Game(seed: UInt64(seed), difficulty: .hard, days: 1)
            let wardrobe = Mansion.groundFloor.feature(id: "wardrobe")!
            game.debugPlace(player: wardrobe.cell)
            game.debugPlace(hunter: Cell(23, 12))
            _ = game.perform(.interact)
            game.debugPlace(hunter: Cell(8, 11), mode: .search)
            let events = run(game, seconds: 25)
            if events.contains(where: { if case .hunterOpened = $0 { return true } else { return false } }) { opened += 1 }
            if events.contains(.hunterOpened(wardrobe, foundYou: true)) {
                found += 1
                XCTAssertEqual(game.outcome, .caught)
                XCTAssertTrue(events.contains(.voice(.hunterFound, from: wardrobe.cell)))
            }
        }
        XCTAssertGreaterThan(opened, 0, "he never opened a hiding spot")
        XCTAssertGreaterThan(found, 0, "he never found anyone")
        XCTAssertLessThan(found, 40, "hiding never worked")
    }

    func testHeAsksBeforeOpening() {
        for seed in 0..<40 {
            let game = Game(seed: UInt64(seed), difficulty: .hard)
            game.debugPlace(player: Cell(23, 1))
            game.debugPlace(hunter: Cell(8, 11), mode: .search)
            let events = run(game, seconds: 20)
            guard let at = events.firstIndex(where: { if case .hunterAtHidingSpot = $0 { return true } else { return false } })
            else { continue }
            let opened = events.firstIndex { if case .hunterOpened = $0 { return true } else { return false } }
            XCTAssertNotNil(opened)
            XCTAssertLessThan(at, opened!)
            return
        }
        XCTFail("he never stopped at a hiding spot")
    }

    func testHidingWhileHeWatchesDoesntWork() {
        let game = Game(seed: 9, days: 1)
        let table = Mansion.groundFloor.feature(id: "diningTable")!
        game.debugPlace(player: table.cell)
        game.debugPlace(hunter: Cell(8, 2))
        run(game, seconds: 0.05) // he spots you
        XCTAssertEqual(game.hunter.mode, .chase)
        XCTAssertEqual(game.perform(.interact).first, .hid(table))
        XCTAssertTrue(game.hunter.sawPlayerHide)
        run(game, seconds: 5)
        XCTAssertEqual(game.outcome, .caught)
    }

    func testRunningAwayIsFasterThanHisChase() {
        XCTAssertLessThan(Game.runStep, Game.hunterChaseStep)
        XCTAssertGreaterThan(Game.walkStep, Game.hunterChaseStep)
    }

    func testHeWandersOnHisOwn() {
        let game = Game(seed: 10)
        let start = game.hunter.cell
        game.debugPlace(player: Cell(23, 12)) // out of the way
        run(game, seconds: 20)
        XCTAssertNotEqual(game.hunter.cell, start)
    }


    // MARK: Upstairs, the Host, the attic and the days

    func testStairsTakeYouUpAndDown() {
        let game = Game(seed: 12)
        game.debugPlace(hunter: Cell(1, 1))
        game.debugPlace(host: Cell(2, 23))
        game.debugPlace(player: Mansion.stairsBottom, facing: .east)
        let start = game.perform(.interact)
        XCTAssertTrue(start.contains { if case .climbStarted = $0 { return true } else { return false } })
        var events = run(game, seconds: 2)
        XCTAssertEqual(game.player.cell, Mansion.stairsTop)
        XCTAssertEqual(game.playerFloor, 1)
        XCTAssertTrue(events.contains(.changedFloor(1)))
        _ = game.perform(.interact)
        events = run(game, seconds: 2)
        XCTAssertEqual(game.player.cell, Mansion.stairsBottom)
        XCTAssertTrue(events.contains(.changedFloor(0)))
    }

    func testEveryRoomOnBothFloorsCanBeReached() {
        let plan = Mansion.house
        for room in plan.rooms {
            XCTAssertNotNil(plan.path(from: Mansion.playerStart, to: plan.cells(in: room)[0]), room.name)
        }
        XCTAssertEqual(plan.floor(of: Mansion.wakeCell), 1)
        XCTAssertEqual(plan.floor(of: Mansion.playerStart), 0)
    }

    func testYouCantSeeThroughTheCeiling() {
        let plan = Mansion.house
        XCTAssertFalse(plan.hasLineOfSight(from: Cell(16, 12), to: Cell(16, 15)))
        XCTAssertFalse(plan.hasLineOfSight(from: Cell(22, 7), to: Cell(22, 20)))
    }

    func testTheAtticKeyIsUpstairsAndTheFrontKeyDownstairs() {
        for seed in 0..<30 {
            let game = Game(seed: UInt64(seed))
            let front = try! XCTUnwrap(game.keyLocation)
            let attic = try! XCTUnwrap(game.atticKeyLocation)
            XCTAssertEqual(game.plan.floor(of: front.cell), 0)
            XCTAssertEqual(game.plan.floor(of: attic.cell), 1)
            XCTAssertNil(Mansion.tapeSpots[attic.id])
            XCTAssertNil(Mansion.tapeSpots[front.id])
        }
    }

    func testTheHostSeesYouAndCallsTheHunter() {
        let game = Game(seed: 13)
        game.debugPlace(hunter: Cell(1, 10))
        game.debugPlace(host: Cell(8, 20))
        game.debugPlace(player: Cell(12, 20), facing: .west)
        let events = run(game, seconds: 0.1)
        XCTAssertTrue(events.contains(.hostStateChanged(.watching)), "\(events)")
        XCTAssertEqual(game.hunter.mode, .investigate)
        XCTAssertTrue(events.contains { if case .voice(.hunterComing, _) = $0 { return true } else { return false } })
    }

    func testTheHostGrabsYouIfYouStandStill() {
        let game = Game(seed: 14, days: 1)
        game.debugPlace(hunter: Cell(1, 10))
        game.debugPlace(host: Cell(8, 20))
        game.debugPlace(player: Cell(12, 20), facing: .west)
        let events = run(game, seconds: 8)
        XCTAssertTrue(events.contains(.caught))
        XCTAssertEqual(game.outcome, .caught)
    }

    func testTheHostWontFollowYouIntoTheNursery() {
        let game = Game(seed: 15, days: 1)
        game.debugPlace(hunter: Cell(1, 10), mode: .search)
        game.debugPlace(host: Cell(11, 21))
        game.debugPlace(player: Cell(11, 17), facing: .south)
        run(game, seconds: 10)
        XCTAssertNotEqual(game.hostRoom?.code, Mansion.nurseryCode)
        XCTAssertFalse(game.hostHasLineOfSight)
    }

    func testTheAtticNeedsItsKeyAndYourFriendAnswers() {
        let game = Game(seed: 16)
        let door = Mansion.house.feature(id: "atticDoor")!
        game.debugPlace(hunter: Cell(1, 10))
        game.debugPlace(host: Cell(2, 24))
        game.debugPlace(player: door.cell, facing: .north)
        let first = game.perform(.interact)
        XCTAssertTrue(first.contains(.atticLocked(firstTime: true)))
        XCTAssertTrue(first.contains(.voice(.friendDoor, from: door.cell)))
        XCTAssertEqual(game.perform(.interact), [.atticLocked(firstTime: false)])
        game.debugGive(.atticKey)
        XCTAssertTrue(game.perform(.interact).contains(.atticUnlockStarted))
        let events = run(game, seconds: 3)
        XCTAssertTrue(events.contains(.friendFreed))
        XCTAssertTrue(game.friendFreed)
        XCTAssertFalse(game.player.items.contains(.atticKey))
        // The noise sends the Hunter up.
        XCTAssertEqual(game.hunter.mode, .investigate)
    }

    func testLeavingWithYourFriendIsTheRescueEnding() {
        let game = Game(seed: 17)
        let door = Mansion.house.feature(id: "atticDoor")!
        game.debugPlace(hunter: Cell(1, 1))
        game.debugPlace(host: Cell(2, 24))
        game.debugPlace(player: door.cell)
        game.debugGive(.atticKey)
        _ = game.perform(.interact)
        run(game, seconds: 3)
        XCTAssertTrue(game.friendFreed)
        game.debugPlace(hunter: Cell(1, 1))
        game.debugPlace(player: Cell(16, 12), facing: .south)
        game.debugGive(.frontDoorKey)
        _ = game.perform(.interact)
        let events = run(game, seconds: 3)
        XCTAssertTrue(events.contains(.escaped))
        XCTAssertEqual(game.outcome, .rescued)
        XCTAssertTrue(events.contains(.voice(.friendRescued, from: nil)))
    }

    func testGettingCaughtCostsADayAndYouWakeUpUpstairs() {
        let game = Game(seed: 18, days: 3)
        game.debugGive(.frontDoorKey)
        game.debugPlace(hunter: Cell(14, 6))
        game.debugPlace(player: Cell(20, 6), facing: .west)
        var events = run(game, seconds: 5)
        XCTAssertNil(game.outcome)
        XCTAssertTrue(events.contains(.lostDay(day: 2, of: 3, by: .hunter)), "\(events)")
        XCTAssertTrue(game.isAsleep)
        XCTAssertEqual(game.perform(.turnLeft), [])
        events = run(game, seconds: Game.nightLength + 0.5)
        XCTAssertFalse(game.isAsleep)
        XCTAssertTrue(events.contains(.dayStarted(day: 2, of: 3, keysTaken: true)))
        XCTAssertEqual(game.player.cell, Mansion.wakeCell)
        XCTAssertFalse(game.player.items.contains(.frontDoorKey))
        XCTAssertNotNil(game.keyLocation, "the key was hidden again")
        XCTAssertEqual(game.day, 2)
    }

    func testTheLastDayEndsTheGame() {
        let game = Game(seed: 19, days: 2)
        game.debugPlace(hunter: Cell(14, 6))
        game.debugPlace(player: Cell(20, 6), facing: .west)
        run(game, seconds: 5)
        run(game, seconds: Game.nightLength + 0.5)
        XCTAssertEqual(game.day, 2)
        game.debugPlace(hunter: Cell(14, 6), mode: .patrol)
        game.debugPlace(host: Cell(23, 15))
        game.debugPlace(player: Cell(20, 6), facing: .west)
        let events = run(game, seconds: 5)
        XCTAssertTrue(events.contains(.caught))
        XCTAssertEqual(game.outcome, .caught)
    }

    func testHardHasFewerDays() {
        XCTAssertEqual(Game(seed: 1, difficulty: .hard).days, 3)
        XCTAssertEqual(Game(seed: 1).days, 5)
    }

    func testTheHuntersCanTakeTheStairs() {
        let game = Game(seed: 20, days: 1)
        game.debugPlace(host: Cell(2, 24))
        game.debugPlace(player: Cell(18, 21), facing: .east)
        game.debugPlace(hunter: Cell(18, 7), mode: .patrol)
        // A loud noise upstairs near the stairs.
        game.input = MoveInput(direction: 1, run: true)
        run(game, seconds: 0.6)
        game.input = MoveInput()
        run(game, seconds: 12)
        XCTAssertEqual(game.plan.floor(of: game.hunter.cell), 1, "he never came up")
    }

    func testEverySpeechEventHasText() {
        let game = Game(seed: 11)
        let f = Mansion.groundFloor.features[0]
        let events: [GameEvent] = [.searched(f, found: nil), .hid(f), .frontDoorLocked, .escaped, .caught,
                                   .searched(f, found: .atticKey), .changedFloor(1), .atticLocked(firstTime: true),
                                   .atticUnlockStarted, .friendFreed, .lostDay(day: 2, of: 5, by: .host),
                                   .dayStarted(day: 2, of: 5, keysTaken: false), .climbStarted(f)]
        for e in events { XCTAssertNotNil(Phrases.speech(for: e, game: game)) }
    }
}

final class VoiceLineTests: XCTestCase {
    /// The game's lines and tools/voices/lines.json must list the same ids and text.
    func testLinesFileMatches() throws {
        let here = URL(fileURLWithPath: #filePath)
        let file = here.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("tools/voices/lines.json")
        let data = try Data(contentsOf: file)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        let lines = json["lines"] as! [[String: Any]]
        var byID: [String: String] = [:]
        for line in lines { byID[line["id"] as! String] = line["text"] as? String }
        for line in VoiceLine.allCases {
            XCTAssertEqual(byID[line.rawValue], line.text, "\(line.rawValue) differs between the game and lines.json")
        }
    }

    /// Every line has a recorded audio file in the app.
    func testEveryLineHasAudio() {
        let here = URL(fileURLWithPath: #filePath)
        let root = here.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        for line in VoiceLine.allCases {
            let file = root.appendingPathComponent("App/Voices/\(line.rawValue).m4a")
            XCTAssertTrue(FileManager.default.fileExists(atPath: file.path), "missing \(line.rawValue).m4a")
        }
    }
}
