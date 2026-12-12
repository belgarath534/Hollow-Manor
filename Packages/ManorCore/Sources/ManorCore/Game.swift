public enum Difficulty: String, CaseIterable, Codable, Sendable {
    case easy, normal, hard

    /// Multiplies the time between the Hunter's steps (bigger is slower).
    var hunterStepScale: Double {
        switch self {
        case .easy: return 1.3
        case .normal: return 1
        case .hard: return 0.85
        }
    }

    /// Multiplies how far he can hear.
    var hearingScale: Double {
        switch self {
        case .easy: return 0.75
        case .normal: return 1
        case .hard: return 1.3
        }
    }

    /// How likely he is to open hiding spots near where he's searching.
    var checkChance: Double {
        switch self {
        case .easy: return 0.3
        case .normal: return 0.5
        case .hard: return 0.75
        }
    }

    /// How far he can see, in steps.
    var sightRange: Double {
        switch self {
        case .easy: return 5
        case .normal: return 7
        case .hard: return 9
        }
    }

    /// How many days you have. Getting caught costs one; on the last day, it ends the game.
    public var days: Int {
        switch self {
        case .easy, .normal: return 5
        case .hard: return 3
        }
    }
}

public enum Item: Equatable, Hashable, Sendable {
    case frontDoorKey
    case atticKey
    case tape(Int)

    public var name: String {
        switch self {
        case .frontDoorKey: return "the front door key"
        case .atticKey: return "the attic key"
        case let .tape(n): return n == 1 ? "a cassette tape" : "cassette tape \(n)"
        }
    }
}

public enum Actor: Equatable, Sendable { case player, hunter, host }

public enum Outcome: Equatable, Sendable {
    /// Caught on the last day.
    case caught
    /// Got out alone. Your friend is still inside.
    case escaped
    /// Got out with your friend.
    case rescued
}

public enum PlayerAction: Equatable, Sendable {
    case turnLeft, turnRight, turnAround
    /// Search, hide, come out, unlock or take the stairs, depending on where the player is standing.
    case interact
}

/// Everything that happens in the game, for the app to turn into sound, speech, haptics and pictures.
public enum GameEvent: Equatable, Sendable {
    case footstep(Actor, Cell, Surface, running: Bool)
    /// A loud floorboard creak under the player.
    case creak(Cell)
    case bump(Cell)
    case turned(Facing)
    case enteredRoom(Room)
    case enteredDoorway([Room])
    /// The cell straight ahead is a doorway into this room.
    case facingDoor(Room?)
    case arrivedAt(Feature)
    case searchStarted(Feature)
    case searched(Feature, found: Item?)
    case alreadySearched(Feature)
    case hid(Feature)
    case leftHiding(Feature)
    case cantHideNow(Feature)
    case frontDoorLocked
    case unlockStarted
    case unlockInterrupted
    case escaped
    case caught
    /// Started up or down the stairs.
    case climbStarted(Feature)
    /// Reached the other floor: 0 is the ground floor, 1 is upstairs.
    case changedFloor(Int)
    /// The attic door is locked. The first time, your friend answers from the other side.
    case atticLocked(firstTime: Bool)
    case atticUnlockStarted
    /// The attic is already open.
    case atticOpen
    /// You opened the attic. Your friend is with you now.
    case friendFreed
    /// Caught, but it isn't over: it costs a day. `day` is the day that starts next.
    case lostDay(day: Int, of: Int, by: Actor)
    /// You wake up in the guest bedroom. `keysTaken` is true if they took keys off you.
    case dayStarted(day: Int, of: Int, keysTaken: Bool)
    /// A recorded line. `from` is where the speaker is; nil for a voice that isn't in the house (a tape).
    case voice(VoiceLine, from: Cell?)
    case hunterStateChanged(HunterMode)
    case hostStateChanged(HostMode)
    /// He's stopped at a hiding spot and is about to open it.
    case hunterAtHidingSpot(Feature)
    /// He opened a hiding spot. If you were in it, he found you.
    case hunterOpened(Feature, foundYou: Bool)
}

public enum HunterMode: Equatable, Sendable {
    /// Wandering from room to room.
    case patrol
    /// Going to check a noise.
    case investigate
    /// Can see the player and is running at them.
    case chase
    /// Lost the player; looking around nearby.
    case search
}

public enum HostMode: Equatable, Sendable {
    /// Drifting from room to room upstairs.
    case patrol
    /// Going to see what made a noise.
    case investigate
    /// She can see you. She calls the Hunter and comes for you, slowly.
    case watching
}

public struct Player: Sendable {
    public var cell: Cell
    public var facing: Facing
    public var hidingIn: Feature?
    public var items: Set<Item> = []
    public var isRunning = false
}

public struct Hunter: Sendable {
    public var cell: Cell
    public var mode: HunterMode = .patrol
    public var target: Cell?
    public var lastSeenPlayer: Cell?
    /// He watched the player get into a hiding spot, so he knows where they are.
    public var sawPlayerHide = false
    var stepTimer: Double = 0
    var waitUntil: Double = 0
    var searchUntil: Double = 0
    /// The hiding spot he's walking to, or standing at and about to open.
    public var checking: Feature?
    var checkAt: Double?
    var lastChecked: [String: Double] = [:]
    var foundHidden = false
}

/// The Host. She stays upstairs, moves slowly and never opens hiding spots, but when she sees you she calls the
/// Hunter, and if she gets her hands on you, you're caught. She won't go into the nursery.
public struct Host: Sendable {
    public var cell: Cell
    public var mode: HostMode = .patrol
    public var target: Cell?
    public var lastSeenPlayer: Cell?
    var stepTimer: Double = 0
    var waitUntil: Double = 0
    var nextCall: Double = 0
}

/// Continuous movement input, set every frame by the app from touch, keyboard or controller.
public struct MoveInput: Equatable, Sendable {
    /// 1 walks forward, -1 steps backward, 0 stands still.
    public var direction: Int = 0
    public var run = false

    public init(direction: Int = 0, run: Bool = false) {
        self.direction = direction
        self.run = run
    }
}

/// One stay at Hollow Manor: up to five days (three on Hard).
public final class Game {
    public let plan: FloorPlan
    public let difficulty: Difficulty
    public private(set) var player: Player
    public private(set) var hunter: Hunter
    public private(set) var host: Host
    public private(set) var time: Double = 0
    public private(set) var outcome: Outcome?
    /// Which searchable things have been searched already.
    public private(set) var searched: Set<String> = []
    public var input = MoveInput()
    /// How many days you have, and which one it is.
    public let days: Int
    public private(set) var day = 1
    /// You've opened the attic and your friend is with you.
    public private(set) var friendFreed = false
    /// You've knocked on the attic door and heard your friend.
    public private(set) var heardFriend = false

    /// Seconds per step.
    public static let walkStep = 0.45
    public static let runStep = 0.26
    static let hunterPatrolStep = 0.85
    static let hunterInvestigateStep = 0.55
    static let hunterChaseStep = 0.36
    static let hostPatrolStep = 1.0
    static let hostInvestigateStep = 0.8
    static let hostWatchStep = 0.7
    static let searchTime = 1.2
    static let unlockTime = 2.5
    static let climbTime = 1.4
    /// How long the blackout lasts after getting caught, before the next day starts.
    public static let nightLength = 7.0

    private var rng: SeededRandom
    private var hiddenItems: [String: Item]
    private var stepCooldown: Double = 0
    private var busyUntil: Double?
    private var busyAction: BusyAction?
    private var lastRoom: Room?
    private var nextHunterBark: Double
    private var nextHostTaunt: Double
    private var nextHostMurmur: Double = 30
    private var nextWhisper: Double = 40
    private var nextNearLine: Double = 0
    private var nextFriendLine: Double = 0
    private var nextNurseryLine: Double = 0
    private var speakerFreeAt: [Speaker: Double] = [:]
    private var wakeAt: Double?

    private enum BusyAction { case search(Feature), unlock, unlockAttic, climb(Feature, to: Cell) }

    public init(seed: UInt64 = UInt64.random(in: 0...UInt64.max), difficulty: Difficulty = .normal,
                days: Int? = nil, plan: FloorPlan = Mansion.house) {
        self.plan = plan
        self.difficulty = difficulty
        self.days = max(1, days ?? difficulty.days)
        rng = SeededRandom(seed: seed)
        player = Player(cell: Mansion.playerStart, facing: .north)
        hunter = Hunter(cell: Mansion.hunterStart)
        host = Host(cell: Mansion.hostStart)
        lastRoom = plan.room(at: Mansion.playerStart)

        // The tapes are always in the same places. The front door key goes in a random drawer or cupboard
        // downstairs, and the attic key in one upstairs.
        var items: [String: Item] = [:]
        for (spot, n) in Mansion.tapeSpots where plan.feature(id: spot) != nil { items[spot] = .tape(n) }
        hiddenItems = items
        nextHunterBark = 15
        nextHostTaunt = 50
        hide(.frontDoorKey, onFloor: 0)
        hide(.atticKey, onFloor: 1)
    }

    public var playerRoom: Room? { plan.room(at: player.cell) }
    public var hunterRoom: Room? { plan.room(at: hunter.cell) }
    public var hostRoom: Room? { plan.room(at: host.cell) }
    public var playerFloor: Int { plan.floor(of: player.cell) }
    public var isBusy: Bool { busyUntil != nil }
    /// Between being caught and waking up the next day.
    public var isAsleep: Bool { wakeAt != nil }

    /// Where the front door key is hidden (for tests and the sighted map after the game).
    public var keyLocation: Feature? { location(of: .frontDoorKey) }
    /// Where the attic key is hidden.
    public var atticKeyLocation: Feature? { location(of: .atticKey) }

    private func location(of item: Item) -> Feature? {
        guard !player.items.contains(item) else { return nil }
        return hiddenItems.first { $0.value == item && !searched.contains($0.key) }.flatMap { plan.feature(id: $0.key) }
    }

    /// True when the Hunter could see the player right now if they weren't hiding.
    public var hunterHasLineOfSight: Bool {
        hunter.cell.distance(to: player.cell) <= difficulty.sightRange
            && plan.hasLineOfSight(from: hunter.cell, to: player.cell)
    }

    /// True when the Host could see the player right now if they weren't hiding. She won't look into the nursery.
    public var hostHasLineOfSight: Bool {
        !isNursery(player.cell)
            && host.cell.distance(to: player.cell) <= difficulty.sightRange - 2
            && plan.hasLineOfSight(from: host.cell, to: player.cell)
    }

    private func isNursery(_ cell: Cell) -> Bool { plan.room(at: cell)?.code == Mansion.nurseryCode }

    // MARK: Player actions

    public func perform(_ action: PlayerAction) -> [GameEvent] {
        guard outcome == nil, !isAsleep else { return [] }
        var events: [GameEvent] = []
        switch action {
        case .turnLeft, .turnRight, .turnAround:
            guard player.hidingIn == nil, !isBusy else { return [] }
            switch action {
            case .turnLeft: player.facing = player.facing.left
            case .turnRight: player.facing = player.facing.right
            default: player.facing = player.facing.opposite
            }
            events.append(.turned(player.facing))
            events.append(contentsOf: facingEvents())
        case .interact:
            events.append(contentsOf: interact())
        }
        return events
    }

    private func interact() -> [GameEvent] {
        if let spot = player.hidingIn {
            player.hidingIn = nil
            hunter.sawPlayerHide = false
            var events: [GameEvent] = [.leftHiding(spot)]
            events.append(contentsOf: makeNoise(at: player.cell, loudness: 2))
            return events
        }
        guard !isBusy, let feature = plan.feature(at: player.cell) else { return [] }
        switch feature.kind {
        case .searchable:
            if searched.contains(feature.id) { return [.alreadySearched(feature)] }
            busyUntil = time + Self.searchTime
            busyAction = .search(feature)
            return [.searchStarted(feature)] + makeNoise(at: player.cell, loudness: 4)
        case .hidingSpot:
            // Can't get in with him standing right there.
            if hunter.cell.manhattan(to: player.cell) <= 1 || host.cell.manhattan(to: player.cell) <= 1 {
                return [.cantHideNow(feature)]
            }
            let hostSaw = hostHasLineOfSight
            player.hidingIn = feature
            hunter.sawPlayerHide = hunterHasLineOfSight
            var events: [GameEvent] = [.hid(feature)]
            if hostSaw && !hunter.sawPlayerHide {
                // She watched you get in, and tells him exactly where.
                events.append(contentsOf: sendHunter(toHidingSpot: feature))
            }
            events.append(contentsOf: makeNoise(at: player.cell, loudness: 2))
            return events
        case .frontDoor:
            guard player.items.contains(.frontDoorKey) else { return [.frontDoorLocked] }
            busyUntil = time + Self.unlockTime
            busyAction = .unlock
            return [.unlockStarted] + makeNoise(at: player.cell, loudness: 6)
        case .landmark:
            return [.arrivedAt(feature)]
        case let .stairs(to):
            busyUntil = time + Self.climbTime
            busyAction = .climb(feature, to: to)
            return [.climbStarted(feature)] + makeNoise(at: player.cell, loudness: 4)
        case .atticDoor:
            if friendFreed { return [.atticOpen] }
            guard player.items.contains(.atticKey) else {
                let first = !heardFriend
                heardFriend = true
                var events: [GameEvent] = [.atticLocked(firstTime: first)]
                if first { events.append(.voice(.friendDoor, from: feature.cell)) }
                return events
            }
            busyUntil = time + Self.unlockTime
            busyAction = .unlockAttic
            return [.atticUnlockStarted] + makeNoise(at: player.cell, loudness: 6)
        }
    }

    // MARK: Time

    public func update(dt: Double) -> [GameEvent] {
        guard outcome == nil else { return [] }
        time += dt
        if let wake = wakeAt {
            return time >= wake ? wakeUp() : []
        }
        var events: [GameEvent] = []

        if let until = busyUntil, time >= until {
            events.append(contentsOf: finishBusyAction())
            if outcome != nil { return events }
        }

        events.append(contentsOf: updatePlayerMovement(dt: dt))
        events.append(contentsOf: updateHunter(dt: dt))
        events.append(contentsOf: updateHost(dt: dt))
        events.append(contentsOf: updateChatter())
        if let catcher = whoCaughtYou() {
            events.append(contentsOf: caught(by: catcher))
        }
        return events
    }

    private func finishBusyAction() -> [GameEvent] {
        let action = busyAction
        busyUntil = nil
        busyAction = nil
        switch action {
        case let .search(feature):
            searched.insert(feature.id)
            let item = hiddenItems[feature.id]
            if let item { player.items.insert(item) }
            var events: [GameEvent] = [.searched(feature, found: item)]
            if case let .tape(n)? = item, let line = VoiceLine.tape(n) { events.append(.voice(line, from: nil)) }
            return events
        case .unlock:
            outcome = friendFreed ? .rescued : .escaped
            return [.escaped, .voice(friendFreed ? .friendRescued : .hostEscaped, from: friendFreed ? nil : host.cell)]
        case .unlockAttic:
            friendFreed = true
            player.items.remove(.atticKey)
            var events: [GameEvent] = [.friendFreed, .voice(.friendFreed, from: nil)]
            // The attic door is loud. She knows straight away, and sends him.
            if let door = plan.feature(at: player.cell) {
                if host.mode != .watching {
                    host.target = door.cell
                    host.waitUntil = 0
                    events.append(contentsOf: setHostMode(.investigate))
                }
                speakerFreeAt[.host] = nil
                if claim(.host, for: 4) { events.append(.voice(.hostAttic, from: host.cell)) }
                events.append(contentsOf: summonHunter(to: door.cell))
            }
            return events
        case let .climb(_, to):
            player.cell = to
            player.facing = .west
            var events: [GameEvent] = [.changedFloor(plan.floor(of: to))]
            if let room = plan.room(at: to) {
                events.append(.enteredRoom(room))
                lastRoom = room
            }
            if let feature = plan.feature(at: to) { events.append(.arrivedAt(feature)) }
            events.append(contentsOf: makeNoise(at: to, loudness: 3))
            events.append(contentsOf: facingEvents())
            return events
        case nil:
            return []
        }
    }

    private func updatePlayerMovement(dt: Double) -> [GameEvent] {
        stepCooldown = max(0, stepCooldown - dt)
        player.isRunning = input.run && input.direction > 0
        guard input.direction != 0, player.hidingIn == nil, stepCooldown == 0 else { return [] }
        if isBusy {
            // Walking away stops searching, unlocking or climbing.
            let wasUnlocking: Bool
            switch busyAction {
            case .unlock?, .unlockAttic?: wasUnlocking = true
            default: wasUnlocking = false
            }
            busyUntil = nil
            busyAction = nil
            if wasUnlocking { return [.unlockInterrupted] }
        }
        let dir = input.direction > 0 ? player.facing : player.facing.opposite
        let next = player.cell.moved(dir)
        let running = player.isRunning
        stepCooldown = running ? Self.runStep : (input.direction > 0 ? Self.walkStep : Self.walkStep * 1.3)
        guard plan.isWalkable(next) else {
            // Hold off the next bump so walking into a wall isn't a rattle of bumps.
            stepCooldown = 0.6
            return [.bump(next)] + makeNoise(at: player.cell, loudness: 2)
        }
        player.cell = next
        let surface = plan.surface(at: next)
        var events: [GameEvent] = [.footstep(.player, next, surface, running: running)]
        var loudness = surface.walkNoise
        if running { loudness = loudness * 3 + 2 }
        if surface == .creakyWood && Double.random(in: 0..<1, using: &rng) < (running ? 0.5 : 0.25) {
            events.append(.creak(next))
            loudness += 3
        }
        events.append(contentsOf: makeNoise(at: next, loudness: loudness))

        if let room = plan.room(at: next) {
            if room != lastRoom { events.append(.enteredRoom(room)) }
            lastRoom = room
        } else if plan.isDoor(next) {
            events.append(.enteredDoorway(plan.roomsBeside(door: next)))
        }
        if let feature = plan.feature(at: next) { events.append(.arrivedAt(feature)) }
        events.append(contentsOf: facingEvents())
        return events
    }

    private func facingEvents() -> [GameEvent] {
        let ahead = player.cell.moved(player.facing)
        guard plan.isDoor(ahead) else { return [] }
        let beyond = ahead.moved(player.facing)
        return [.facingDoor(plan.room(at: beyond))]
    }

    // MARK: Being caught, and the days

    private func whoCaughtYou() -> Actor? {
        if hunter.foundHidden { return .hunter }
        if hunter.cell.manhattan(to: player.cell) <= 1 {
            if player.hidingIn == nil { return .hunter }
            if hunter.sawPlayerHide && hunter.mode == .chase { return .hunter }
        }
        // She never pulls anyone out of a hiding spot, and won't reach into the nursery.
        if player.hidingIn == nil, !isNursery(player.cell), host.cell.manhattan(to: player.cell) <= 1 { return .host }
        return nil
    }

    private func caught(by actor: Actor) -> [GameEvent] {
        busyUntil = nil
        busyAction = nil
        let line: VoiceLine = actor == .host ? .hostGrab : .hunterCaught
        let from = actor == .host ? host.cell : hunter.cell
        var events: [GameEvent] = [.voice(line, from: from)]
        if day >= days {
            outcome = .caught
            events.append(.caught)
            return events
        }
        day += 1
        wakeAt = time + Self.nightLength
        player.hidingIn = nil
        events.append(.lostDay(day: day, of: days, by: actor))
        return events
    }

    /// The next morning: you're back in the guest bedroom. They took any keys you had and hid them again, and if
    /// you'd let your friend out, your friend is locked back in the attic.
    private func wakeUp() -> [GameEvent] {
        wakeAt = nil
        var keysTaken = false
        if player.items.contains(.frontDoorKey) {
            player.items.remove(.frontDoorKey)
            hide(.frontDoorKey, onFloor: 0)
            keysTaken = true
        }
        if player.items.contains(.atticKey) || friendFreed {
            if player.items.contains(.atticKey) { keysTaken = true }
            player.items.remove(.atticKey)
            hide(.atticKey, onFloor: 1)
        }
        friendFreed = false
        player.cell = Mansion.wakeCell
        player.facing = .south
        player.hidingIn = nil
        player.isRunning = false
        stepCooldown = 0
        hunter = Hunter(cell: Mansion.hunterStart)
        host = Host(cell: Mansion.hostStart)
        host.waitUntil = time + 4
        hunter.waitUntil = time + 4
        lastRoom = plan.room(at: player.cell)
        speakerFreeAt[.host] = nil
        nextHunterBark = time + 20
        nextHostTaunt = time + 50
        nextHostMurmur = time + 30
        var events: [GameEvent] = [.dayStarted(day: day, of: days, keysTaken: keysTaken)]
        if let room = lastRoom { events.append(.enteredRoom(room)) }
        if claim(.host, for: 5) { events.append(.voice(.hostMorning, from: host.cell)) }
        return events
    }

    /// Puts a key in a random drawer or cupboard on a floor, one that isn't holding anything else.
    private func hide(_ item: Item, onFloor floor: Int) {
        hiddenItems = hiddenItems.filter { $0.value != item }
        let spots = plan.features.filter {
            $0.kind == .searchable && plan.floor(of: $0.cell) == floor && hiddenItems[$0.id] == nil
                && Mansion.tapeSpots[$0.id] == nil
        }
        guard let spot = spots.randomElement(using: &rng) else { return }
        hiddenItems[spot.id] = item
        searched.remove(spot.id)
    }

    // MARK: Noise

    /// A noise the Hunter or the Host may hear. Loudness is how many steps away (along the route through the house)
    /// it carries.
    private func makeNoise(at cell: Cell, loudness: Int) -> [GameEvent] {
        var events = hunterHears(cell, loudness: loudness)
        events.append(contentsOf: hostHears(cell, loudness: loudness))
        return events
    }

    private func hunterHears(_ cell: Cell, loudness: Int) -> [GameEvent] {
        guard hunter.mode != .chase else { return [] }
        let range = Double(loudness) * difficulty.hearingScale
        guard let distance = plan.walkingDistance(from: hunter.cell, to: cell), Double(distance) <= range else { return [] }
        var events: [GameEvent] = []
        let wasInvestigating = hunter.mode == .investigate
        hunter.target = cell
        hunter.waitUntil = 0
        hunter.checking = nil
        hunter.checkAt = nil
        if !wasInvestigating {
            events.append(contentsOf: setHunterMode(.investigate))
            if let line = pick(VoiceLine.hunterHeard), claim(.hunter, for: 3) {
                events.append(.voice(line, from: hunter.cell))
            }
            // When he's far away and you're downstairs, the Host sends him.
            if distance > 6, plan.floor(of: cell) == 0, Double.random(in: 0..<1, using: &rng) < 0.5,
               let line = pick(VoiceLine.hostHeard), claim(.host, for: 5) {
                events.append(.voice(line, from: host.cell))
            }
        }
        return events
    }

    /// She only listens upstairs. If she hears something, she goes to look, and sometimes calls him too.
    private func hostHears(_ cell: Cell, loudness: Int) -> [GameEvent] {
        guard host.mode != .watching, plan.floor(of: cell) == 1, plan.floor(of: host.cell) == 1 else { return [] }
        let range = Double(loudness) * difficulty.hearingScale * 0.8
        guard let distance = plan.walkingDistance(from: host.cell, to: cell), Double(distance) <= range else { return [] }
        var events: [GameEvent] = []
        let wasInvestigating = host.mode == .investigate
        host.target = cell
        host.waitUntil = 0
        if !wasInvestigating {
            events.append(contentsOf: setHostMode(.investigate))
            if Double.random(in: 0..<1, using: &rng) < 0.5, claim(.host, for: 5) {
                events.append(.voice(.hostHeardUp, from: host.cell))
                events.append(contentsOf: summonHunter(to: cell))
            }
        }
        return events
    }

    /// The Host calls him to a place. He comes at a hurry, unless he's already chasing you.
    private func summonHunter(to cell: Cell) -> [GameEvent] {
        guard hunter.mode != .chase else { return [] }
        var events: [GameEvent] = []
        hunter.target = cell
        hunter.waitUntil = 0
        hunter.checking = nil
        hunter.checkAt = nil
        if hunter.mode != .investigate {
            events.append(contentsOf: setHunterMode(.investigate))
            if claim(.hunter, for: 2) { events.append(.voice(.hunterComing, from: hunter.cell)) }
        }
        return events
    }

    /// She saw you hide, and tells him which one.
    private func sendHunter(toHidingSpot spot: Feature) -> [GameEvent] {
        guard hunter.mode != .chase else { return [] }
        var events: [GameEvent] = []
        if hunter.mode != .search { events.append(contentsOf: setHunterMode(.search)) }
        hunter.searchUntil = time + 60
        hunter.checking = spot
        hunter.checkAt = nil
        hunter.target = spot.cell
        hunter.waitUntil = 0
        if claim(.hunter, for: 2) { events.append(.voice(.hunterComing, from: hunter.cell)) }
        return events
    }

    // MARK: The Hunter

    private func setHunterMode(_ mode: HunterMode) -> [GameEvent] {
        guard hunter.mode != mode else { return [] }
        hunter.mode = mode
        if mode == .search { hunter.searchUntil = time + 6 }
        if mode == .patrol {
            hunter.checking = nil
            hunter.checkAt = nil
        }
        return [.hunterStateChanged(mode)]
    }

    private func updateHunter(dt: Double) -> [GameEvent] {
        var events: [GameEvent] = []

        // Eyes first.
        if player.hidingIn == nil && hunterHasLineOfSight {
            hunter.lastSeenPlayer = player.cell
            hunter.target = player.cell
            hunter.waitUntil = 0
            if hunter.mode != .chase {
                hunter.checking = nil
                hunter.checkAt = nil
                events.append(contentsOf: setHunterMode(.chase))
                if let line = pick(VoiceLine.hunterSpotted), claim(.hunter, for: 2) {
                    events.append(.voice(line, from: hunter.cell))
                }
            }
        } else if hunter.mode == .chase, let spot = player.hidingIn, hunter.sawPlayerHide {
            // He saw where you went.
            hunter.target = spot.cell
        }

        if let at = hunter.checkAt, let spot = hunter.checking, time >= at {
            events.append(contentsOf: openHidingSpot(spot))
        }

        hunter.stepTimer -= dt
        guard hunter.stepTimer <= 0, time >= hunter.waitUntil else { return events }

        if hunter.target == nil || hunter.target == hunter.cell {
            events.append(contentsOf: hunterArrived())
            if time < hunter.waitUntil { return events }
        }
        guard let target = hunter.target, let route = plan.path(from: hunter.cell, to: target), let next = route.first
        else { return events }

        let changedFloor = plan.floor(of: next) != plan.floor(of: hunter.cell)
        hunter.cell = next
        let interval: Double
        switch hunter.mode {
        case .patrol: interval = Self.hunterPatrolStep
        case .investigate, .search: interval = Self.hunterInvestigateStep
        case .chase: interval = Self.hunterChaseStep
        }
        // The stairs take him a moment.
        hunter.stepTimer = interval * difficulty.hunterStepScale + (changedFloor ? 1.2 : 0)
        events.append(.footstep(.hunter, next, plan.surface(at: next), running: hunter.mode == .chase))
        return events
    }

    /// He got where he was going (or has nowhere to go). Decide what's next.
    private func hunterArrived() -> [GameEvent] {
        var events: [GameEvent] = []
        switch hunter.mode {
        case .chase:
            if player.hidingIn != nil && hunter.sawPlayerHide {
                // Standing at your hiding spot; whoCaughtYou handles the rest.
                return events
            }
            if player.hidingIn == nil && hunterHasLineOfSight { return events }
            events.append(contentsOf: setHunterMode(.search))
            if let line = pick(VoiceLine.hunterLost), claim(.hunter, for: 3) {
                events.append(.voice(line, from: hunter.cell))
            }
            hunter.target = nearbyCell()
        case .investigate:
            events.append(contentsOf: setHunterMode(.search))
            hunter.waitUntil = time + 1.5
            hunter.target = nearbyCell()
        case .search:
            if let spot = hunter.checking, hunter.checkAt == nil, hunter.cell == spot.cell {
                // At the hiding spot: stop, ask, and open it a moment later.
                hunter.checkAt = time + 2.2
                hunter.waitUntil = time + 3.2
                events.append(.hunterAtHidingSpot(spot))
                if let line = pick(VoiceLine.hunterCheck), claim(.hunter, for: 2) {
                    events.append(.voice(line, from: hunter.cell))
                }
            } else if let spot = hunter.checking, hunter.checkAt == nil {
                // On his way to a hiding spot.
                hunter.target = spot.cell
            } else if hunter.checking == nil, let spot = hidingSpotToCheck() {
                hunter.checking = spot
                hunter.target = spot.cell
            } else if time >= hunter.searchUntil {
                events.append(contentsOf: setHunterMode(.patrol))
                hunter.target = patrolTarget()
            } else {
                hunter.target = nearbyCell()
            }
        case .patrol:
            hunter.waitUntil = time + Double.random(in: 1.5...4, using: &rng)
            hunter.target = patrolTarget()
        }
        return events
    }

    /// A hiding spot close to where he's searching that he hasn't opened lately, if he feels like checking one.
    private func hidingSpotToCheck() -> Feature? {
        let nearby = plan.features.filter { spot in
            guard spot.kind == .hidingSpot else { return false }
            if let last = hunter.lastChecked[spot.id], time - last < 40 { return false }
            guard let d = plan.walkingDistance(from: hunter.cell, to: spot.cell) else { return false }
            return d <= 6
        }
        guard !nearby.isEmpty, Double.random(in: 0..<1, using: &rng) < difficulty.checkChance else { return nil }
        return nearby.randomElement(using: &rng)
    }

    private func openHidingSpot(_ spot: Feature) -> [GameEvent] {
        hunter.checking = nil
        hunter.checkAt = nil
        hunter.lastChecked[spot.id] = time
        hunter.searchUntil = max(hunter.searchUntil, time + 3)
        if player.hidingIn == spot {
            hunter.foundHidden = true
            return [.hunterOpened(spot, foundYou: true), .voice(.hunterFound, from: hunter.cell)]
        }
        var events: [GameEvent] = [.hunterOpened(spot, foundYou: false)]
        if let line = pick(VoiceLine.hunterEmpty), claim(.hunter, for: 2) {
            events.append(.voice(line, from: hunter.cell))
        }
        hunter.target = nearbyCell()
        return events
    }

    /// Somewhere a few steps away on the same floor.
    private func nearbyCell(around center: Cell? = nil) -> Cell {
        let c0 = center ?? hunter.cell
        let candidates = (0..<12).compactMap { _ -> Cell? in
            let c = Cell(c0.x + Int.random(in: -3...3, using: &rng), c0.y + Int.random(in: -3...3, using: &rng))
            return plan.isWalkable(c) && c != c0 && plan.floor(of: c) == plan.floor(of: c0) ? c : nil
        }
        return candidates.first ?? c0
    }

    /// He spends most of his time downstairs: upstairs is her part of the house.
    private func patrolTarget() -> Cell {
        let floor = Double.random(in: 0..<1, using: &rng) < 0.7 ? 0 : 1
        let others = plan.rooms.filter { room in
            room != hunterRoom && plan.cells(in: room).first.map { plan.floor(of: $0) == floor } == true
        }
        guard let room = (others.isEmpty ? plan.rooms.filter { $0 != hunterRoom } : others).randomElement(using: &rng)
        else { return hunter.cell }
        return plan.cells(in: room).randomElement(using: &rng) ?? hunter.cell
    }

    // MARK: The Host

    private func setHostMode(_ mode: HostMode) -> [GameEvent] {
        guard host.mode != mode else { return [] }
        host.mode = mode
        return [.hostStateChanged(mode)]
    }

    /// Where she can't walk: the nursery, and anywhere downstairs.
    private func hostAvoids(_ cell: Cell) -> Bool {
        isNursery(cell) || plan.floor(of: cell) != 1
    }

    private func updateHost(dt: Double) -> [GameEvent] {
        var events: [GameEvent] = []
        let sees = player.hidingIn == nil && hostHasLineOfSight
        if sees {
            host.lastSeenPlayer = player.cell
            host.target = player.cell
            host.waitUntil = 0
            if host.mode != .watching {
                events.append(contentsOf: setHostMode(.watching))
                speakerFreeAt[.host] = nil
                if let line = pick(VoiceLine.hostSpotted), claim(.host, for: 3) {
                    events.append(.voice(line, from: host.cell))
                }
                events.append(contentsOf: summonHunter(to: player.cell))
                host.nextCall = time + 4
            } else if time >= host.nextCall {
                // Keeps telling him where you are.
                host.nextCall = time + 4
                events.append(contentsOf: summonHunter(to: player.cell))
            }
        } else if host.mode == .watching {
            events.append(contentsOf: setHostMode(.investigate))
            host.target = host.lastSeenPlayer
        }

        host.stepTimer -= dt
        guard host.stepTimer <= 0, time >= host.waitUntil else { return events }

        if host.target == nil || host.target == host.cell {
            switch host.mode {
            case .watching:
                return events
            case .investigate:
                events.append(contentsOf: setHostMode(.patrol))
                host.waitUntil = time + 2.5
                host.target = hostPatrolTarget()
                return events
            case .patrol:
                host.waitUntil = time + Double.random(in: 2...5, using: &rng)
                host.target = hostPatrolTarget()
                return events
            }
        }
        guard let target = host.target else { return events }
        guard let route = plan.path(from: host.cell, to: target, avoiding: hostAvoids), let next = route.first else {
            // Somewhere she won't go. If it's the nursery, she stops at the door and pleads.
            if isNursery(target), time >= nextNurseryLine, claim(.host, for: 4) {
                nextNurseryLine = time + 15
                events.append(.voice(.hostNursery, from: host.cell))
            }
            host.target = nil
            host.waitUntil = time + 3
            if host.mode != .watching { events.append(contentsOf: setHostMode(.patrol)) }
            return events
        }
        // She stops beside you rather than walking into you.
        if next == player.cell { return events }
        host.cell = next
        let interval: Double
        switch host.mode {
        case .patrol: interval = Self.hostPatrolStep
        case .investigate: interval = Self.hostInvestigateStep
        case .watching: interval = Self.hostWatchStep
        }
        host.stepTimer = interval * difficulty.hunterStepScale
        events.append(.footstep(.host, next, plan.surface(at: next), running: false))
        return events
    }

    private func hostPatrolTarget() -> Cell {
        let rooms = plan.rooms.filter { room in
            room != hostRoom && room.code != Mansion.nurseryCode
                && plan.cells(in: room).first.map { plan.floor(of: $0) == 1 } == true
        }
        guard let room = rooms.randomElement(using: &rng) else { return host.cell }
        return plan.cells(in: room).randomElement(using: &rng) ?? host.cell
    }

    // MARK: Chatter

    private func updateChatter() -> [GameEvent] {
        var events: [GameEvent] = []
        if hunter.mode == .patrol && time >= nextHunterBark {
            nextHunterBark = time + Double.random(in: 18...32, using: &rng)
            if let line = pick(VoiceLine.hunterPatrol), claim(.hunter, for: 4) {
                events.append(.voice(line, from: hunter.cell))
            }
        }
        let distance = plan.walkingDistance(from: hunter.cell, to: player.cell) ?? 99
        let unseen = player.hidingIn != nil || !hunterHasLineOfSight
        if hunter.mode != .chase && unseen && distance <= 4 && time >= nextNearLine {
            nextNearLine = time + Double.random(in: 12...20, using: &rng)
            if let line = pick(VoiceLine.hunterNear), claim(.hunter, for: 3) {
                events.append(.voice(line, from: hunter.cell))
            }
        }
        if friendFreed && hunter.mode != .chase && distance <= 5 && time >= nextFriendLine {
            nextFriendLine = time + Double.random(in: 20...35, using: &rng)
            if claim(.friend, for: 2) { events.append(.voice(.friendQuiet, from: nil)) }
        }
        if hunter.mode != .chase && distance <= 8 && time >= nextWhisper {
            nextWhisper = time + Double.random(in: 40...75, using: &rng)
            if let line = pick(VoiceLine.hostWhispers), claim(.host, for: 4) {
                events.append(.voice(line, from: player.cell))
            }
        }
        // Upstairs, she murmurs to herself as she drifts about, so you can tell where she is.
        if host.mode == .patrol && playerFloor == 1 && time >= nextHostMurmur {
            nextHostMurmur = time + Double.random(in: 25...40, using: &rng)
            if let line = pick(VoiceLine.hostPatrol), claim(.host, for: 5) {
                events.append(.voice(line, from: host.cell))
            }
        }
        if time >= nextHostTaunt {
            nextHostTaunt = time + Double.random(in: 45...80, using: &rng)
            if let line = pick(VoiceLine.hostTaunts), claim(.host, for: 5) {
                events.append(.voice(line, from: host.cell))
            }
        }
        return events
    }

    private func pick(_ lines: [VoiceLine]) -> VoiceLine? { lines.randomElement(using: &rng) }

    /// Keeps one speaker from talking over themselves.
    private func claim(_ speaker: Speaker, for seconds: Double) -> Bool {
        if let free = speakerFreeAt[speaker], time < free { return false }
        speakerFreeAt[speaker] = time + seconds
        return true
    }

    // MARK: Testing hooks

    /// Moves the player directly (tests only).
    public func debugPlace(player cell: Cell, facing: Facing? = nil) {
        player.cell = cell
        if let facing { player.facing = facing }
        lastRoom = plan.room(at: cell)
    }

    /// Moves the Hunter directly (tests only).
    public func debugPlace(hunter cell: Cell, mode: HunterMode = .patrol) {
        hunter.cell = cell
        hunter.mode = mode
        hunter.target = nil
        hunter.stepTimer = 0
        hunter.waitUntil = 0
    }

    /// Moves the Host directly (tests only).
    public func debugPlace(host cell: Cell, mode: HostMode = .patrol) {
        host.cell = cell
        host.mode = mode
        host.target = nil
        host.stepTimer = 0
        host.waitUntil = 0
    }

    /// Gives the player an item (tests only).
    public func debugGive(_ item: Item) { player.items.insert(item) }
}
