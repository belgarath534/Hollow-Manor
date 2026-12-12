/// Everything the game says out loud (with the system voice or VoiceOver), kept here so it can be tested.
public enum Phrases {
    /// "3 steps ahead and 2 to your right", seen from the player.
    public static func whereIs(_ target: Cell, from cell: Cell, facing: Facing) -> String {
        let r = facing.relative(dx: target.x - cell.x, dy: target.y - cell.y)
        func steps(_ n: Int) -> String { n == 1 ? "1 step" : "\(n) steps" }
        var parts: [String] = []
        if r.ahead > 0 { parts.append("\(steps(r.ahead)) ahead") }
        if r.ahead < 0 { parts.append("\(steps(-r.ahead)) behind you") }
        if r.right > 0 { parts.append(parts.isEmpty ? "\(steps(r.right)) to your right" : "\(steps(r.right)) to the right") }
        if r.right < 0 { parts.append(parts.isEmpty ? "\(steps(-r.right)) to your left" : "\(steps(-r.right)) to the left") }
        return parts.isEmpty ? "right here" : parts.joined(separator: " and ")
    }

    /// Rough direction only: "ahead and to the left".
    public static func direction(of target: Cell, from cell: Cell, facing: Facing) -> String {
        let r = facing.relative(dx: target.x - cell.x, dy: target.y - cell.y)
        let ahead = r.ahead > 0 ? "ahead" : (r.ahead < 0 ? "behind you" : "")
        let side = r.right > 0 ? "to the right" : (r.right < 0 ? "to the left" : "")
        switch (ahead.isEmpty, side.isEmpty) {
        case (true, true): return "right next to you"
        case (false, true): return ahead
        case (true, false): return side == "to the right" ? "to your right" : "to your left"
        case (false, false): return "\(ahead) and \(side)"
        }
    }

    public static func doorName(_ door: Cell, in plan: FloorPlan, from room: Room?) -> String {
        let other = plan.roomsBeside(door: door).first { $0 != room }
        return other.map { "Door to \($0.spokenName)" } ?? "Door"
    }

    /// "Describe": where you are, which way you face, and what's around you.
    public static func describe(_ game: Game) -> String {
        let plan = game.plan, p = game.player
        var sentences: [String] = []
        if let spot = p.hidingIn {
            sentences.append("You're hiding in the \(spot.name).")
            sentences.append("Double tap to come out.")
            return sentences.joined(separator: " ")
        }
        guard let room = plan.room(at: p.cell) else {
            let rooms = plan.roomsBeside(door: p.cell).map(\.spokenName)
            return "You're in the doorway between \(rooms.joined(separator: " and ")), facing \(p.facing.name)."
        }
        sentences.append("\(room.name), \(room.surface.spokenName). Facing \(p.facing.name).")
        if game.hunterRoom == room && game.hunterHasLineOfSight {
            sentences.append("The Hunter is here, \(whereIs(game.hunter.cell, from: p.cell, facing: p.facing))!")
        }
        if game.hostRoom == room && game.hostHasLineOfSight {
            sentences.append("The Host is here, \(whereIs(game.host.cell, from: p.cell, facing: p.facing))!")
        }
        if game.friendFreed {
            sentences.append("Your friend is right behind you.")
        }
        if let here = plan.feature(at: p.cell) {
            sentences.append("You're at the \(here.name). \(hint(for: here, game: game))")
        }
        for feature in plan.features(in: room) where feature.cell != p.cell {
            sentences.append("\(capitalized(feature.name)), \(whereIs(feature.cell, from: p.cell, facing: p.facing)).")
        }
        for door in plan.doors(of: room) {
            sentences.append("\(doorName(door, in: plan, from: room)), \(whereIs(door, from: p.cell, facing: p.facing)).")
        }
        return sentences.joined(separator: " ")
    }

    /// What double tap would do here.
    public static func hint(for feature: Feature, game: Game) -> String {
        switch feature.kind {
        case .searchable:
            return game.searched.contains(feature.id) ? "Already searched." : "Double tap to search."
        case .hidingSpot:
            return "Double tap to hide."
        case .frontDoor:
            return game.player.items.contains(.frontDoorKey) ? "Double tap to unlock it." : "It's locked."
        case .landmark:
            return ""
        case let .stairs(to):
            return game.plan.floor(of: to) == 1 ? "Double tap to go upstairs." : "Double tap to go downstairs."
        case .atticDoor:
            if game.friendFreed { return "It's open." }
            return game.player.items.contains(.atticKey) ? "Double tap to unlock it." : "It's locked."
        }
    }

    public static func floorName(_ floor: Int) -> String { floor == 1 ? "upstairs" : "downstairs" }

    /// "Listen": roughly where the Hunter and the Host are, as far as you can tell by ear.
    public static func listen(_ game: Game) -> String {
        let p = game.player, h = game.hunter
        var parts: [String] = []
        if let distance = game.plan.walkingDistance(from: p.cell, to: h.cell) {
            parts.append(describeDistance(of: "The Hunter", at: h.cell, room: game.hunterRoom,
                                          distance: distance, game: game))
            switch h.mode {
            case .patrol: parts.append("He's wandering.")
            case .investigate: parts.append("He's coming to check a noise.")
            case .chase: parts.append("He's after you!")
            case .search: parts.append("He's looking around.")
            }
        }
        let host = game.host
        if let distance = game.plan.walkingDistance(from: p.cell, to: host.cell) {
            parts.append(describeDistance(of: "The Host", at: host.cell, room: game.hostRoom,
                                          distance: distance, game: game))
            switch host.mode {
            case .patrol: parts.append("She's drifting about.")
            case .investigate: parts.append("She's coming to see what that was.")
            case .watching: parts.append("She can see you!")
            }
        }
        return parts.isEmpty ? "You can't hear anyone." : parts.joined(separator: " ")
    }

    private static func describeDistance(of name: String, at cell: Cell, room: Room?, distance: Int,
                                         game: Game) -> String {
        let p = game.player
        let how: String
        switch distance {
        case 0...3: how = "very close"
        case 4...8: how = "close"
        case 9...16: how = "not far"
        default: how = "far away"
        }
        let theirFloor = game.plan.floor(of: cell)
        if theirFloor != game.playerFloor {
            let place = room.map { " in \($0.spokenName)" } ?? ""
            return "\(name) is \(floorName(theirFloor))\(place), \(how)."
        }
        let place = room.map { " in \($0.spokenName)" } ?? " in a doorway"
        let sameRoom = room != nil && room == game.playerRoom
        return "\(name) is \(how)\(place)" + (sameRoom ? ", with you, " : ", ")
            + "\(direction(of: cell, from: p.cell, facing: p.facing))."
    }

    /// The short spoken line for an event, or nil if the event is only a sound.
    public static func speech(for event: GameEvent, game: Game) -> String? {
        switch event {
        case let .enteredRoom(room):
            return room.name
        case let .enteredDoorway(rooms):
            return rooms.count == 2 ? "Doorway" : nil
        case let .facingDoor(room):
            return room.map { "Door to \($0.spokenName) ahead" } ?? "Door ahead"
        case let .arrivedAt(feature):
            let h = hint(for: feature, game: game)
            return h.isEmpty ? capitalized(feature.name) : "\(capitalized(feature.name)). \(h)"
        case let .searchStarted(feature):
            return "Searching the \(feature.name)…"
        case let .searched(_, item):
            guard let item else { return "Nothing here." }
            switch item {
            case .frontDoorKey: return "You found the front door key! Get to the front door in the foyer."
            case .atticKey: return "You found a small brass key. The attic key! The attic door is on the landing."
            case .tape: return "You found a cassette tape. It's playing."
            }
        case let .alreadySearched(feature):
            return "You already searched the \(feature.name)."
        case let .hid(feature):
            return "Hiding in the \(feature.name). Stay quiet."
        case .leftHiding:
            return "You climb out."
        case .cantHideNow:
            return "He's too close to hide!"
        case .frontDoorLocked:
            return "The front door is locked. You need the key."
        case .unlockStarted:
            return "Unlocking the door… hold still."
        case .unlockInterrupted:
            return "You stopped unlocking."
        case .escaped:
            return game.friendFreed ? "The door swings open. You're both out!" : "The door swings open. You're out!"
        case .caught:
            return "You're caught."
        case let .climbStarted(feature):
            if case let .stairs(to) = feature.kind, game.plan.floor(of: to) == 1 { return "Climbing the stairs…" }
            return "Going down the stairs…"
        case let .changedFloor(floor):
            return floor == 1 ? "Upstairs." : "Downstairs."
        case let .atticLocked(firstTime):
            return firstTime ? "The attic door is locked. Someone's on the other side." : "The attic door is locked. You need the attic key."
        case .atticUnlockStarted:
            return "Unlocking the attic… hold still."
        case .atticOpen:
            return "The attic is open."
        case .friendFreed:
            return "The attic door opens. Your friend is free! Now get to the front door, together."
        case let .lostDay(day, total, by):
            let who = by == .host ? "The Host has you" : "The Hunter has you"
            let left = total - day + 1
            return "\(who). Everything goes dark. \(left == 1 ? "This is your last day." : "\(left) days left.")"
        case let .dayStarted(day, total, keysTaken):
            var text = "Day \(day) of \(total). You wake up in the guest bedroom, upstairs."
            if keysTaken { text += " Your pockets are empty. They've hidden the keys again." }
            return text
        case let .turned(facing):
            return capitalized(facing.name)
        case .bump:
            return "Wall"
        case .hunterAtHidingSpot, .hunterOpened:
            return nil
        case .footstep, .creak, .voice, .hunterStateChanged, .hostStateChanged:
            return nil
        }
    }

    public static func capitalized(_ s: String) -> String {
        guard let first = s.first else { return s }
        return first.uppercased() + s.dropFirst()
    }
}
