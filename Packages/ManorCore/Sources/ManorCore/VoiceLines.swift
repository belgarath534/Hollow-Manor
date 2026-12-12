public enum Speaker: String, Codable, Sendable {
    case hunter, host, friend
}

/// The recorded lines the game can play. The ids match the audio files made by `tools/voices/generate.sh`
/// from `tools/voices/lines.json`, and the text here is used for captions. A test checks the two lists agree.
public enum VoiceLine: String, CaseIterable, Sendable {
    case hunterPatrol1 = "hunter_patrol_1"
    case hunterPatrol2 = "hunter_patrol_2"
    case hunterPatrol3 = "hunter_patrol_3"
    case hunterPatrol4 = "hunter_patrol_4"
    case hunterLaugh = "hunter_laugh_1"
    case hunterHeard1 = "hunter_heard_1"
    case hunterHeard2 = "hunter_heard_2"
    case hunterHeard3 = "hunter_heard_3"
    case hunterSpotted1 = "hunter_spotted_1"
    case hunterSpotted2 = "hunter_spotted_2"
    case hunterLost1 = "hunter_lost_1"
    case hunterLost2 = "hunter_lost_2"
    case hunterCaught = "hunter_caught_1"
    case hostWelcome = "host_welcome"
    case hostHeard1 = "host_heard_1"
    case hostHeard2 = "host_heard_2"
    case hostTaunt1 = "host_taunt_1"
    case hostTaunt2 = "host_taunt_2"
    case hostCaught = "host_caught"
    case hostEscaped = "host_escaped"
    case friendLetter = "friend_letter"
    case friendTape1 = "friend_tape_1"
    case hunterCheck1 = "hunter_check_1"
    case hunterCheck2 = "hunter_check_2"
    case hunterEmpty1 = "hunter_empty_1"
    case hunterEmpty2 = "hunter_empty_2"
    case hunterFound = "hunter_found_1"
    case hunterNear1 = "hunter_near_1"
    case hunterNear2 = "hunter_near_2"
    case hostWhisper1 = "host_whisper_1"
    case hostWhisper2 = "host_whisper_2"
    case hostWhisper3 = "host_whisper_3"
    // Upstairs, the Host in person, the days and the friend.
    case hostSpotted1 = "host_spotted_1"
    case hostSpotted2 = "host_spotted_2"
    case hostPatrol1 = "host_patrol_1"
    case hostPatrol2 = "host_patrol_2"
    case hostHeardUp = "host_heard_up"
    case hostNursery = "host_nursery"
    case hostGrab = "host_grab"
    case hostMorning = "host_morning"
    case hostAttic = "host_attic"
    case hostRescued = "host_rescued"
    case hunterComing = "hunter_coming"
    case friendTape2 = "friend_tape_2"
    case friendTape3 = "friend_tape_3"
    case friendDoor = "friend_door"
    case friendFreed = "friend_freed"
    case friendQuiet = "friend_quiet"
    case friendRescued = "friend_rescued"

    public var speaker: Speaker {
        if rawValue.hasPrefix("hunter") { return .hunter }
        if rawValue.hasPrefix("host") { return .host }
        return .friend
    }

    /// Whispered right next to your ear instead of coming from upstairs.
    public var isWhisper: Bool { rawValue.hasPrefix("host_whisper") }

    public var text: String {
        switch self {
        case .hostSpotted1: return "Darling! Our guest is upstairs!"
        case .hostSpotted2: return "There you are, sweetheart. Darling, come quickly!"
        case .hostPatrol1: return "Sweetheart? Are you up here? I made up the bed for you."
        case .hostPatrol2: return "Such a big house. So many empty chairs."
        case .hostHeardUp: return "Did you hear that, darling? Something's up here with me."
        case .hostNursery: return "Not in there. Please, sweetheart, come out of that room."
        case .hostGrab: return "Got you, sweetheart. Let's get you back to bed."
        case .hostMorning: return "Good morning, sweetheart. Did you sleep well? Let's try again, shall we?"
        case .hostAttic: return "Darling! The attic! Somebody's opened the attic!"
        case .hostRescued: return "No. No, no, no. Darling, they've taken our guest."
        case .hunterComing: return "Coming, darling."
        case .friendTape2:
            return "Tape two. They moved me upstairs, into the attic. I can hear the rain on the roof. "
                + "She keeps the attic key up here somewhere, in a drawer or a box. "
                + "And she never goes in the nursery. She can't bear it. If she sees you, hide in there."
        case .friendTape3:
            return "Tape three. I know what they are now. They had a family once. Now they fill the empty chairs with guests. "
                + "Every letter is written by the last guest, to bring the next one. I'm so sorry. I wrote yours."
        case .friendDoor:
            return "Hello? Is someone there? It's you. You actually came. "
                + "The attic key, she keeps it up here somewhere. Find it. Please hurry."
        case .friendFreed: return "You found me. Stay close to me. The front door is the only way out. Go, quietly."
        case .friendQuiet: return "Shh. He's close."
        case .friendRescued: return "We're out. We're really out. Don't look back. Just keep walking."
        case .hunterCheck1: return "Are you in here, guest?"
        case .hunterCheck2: return "Knock knock."
        case .hunterEmpty1: return "Not in here."
        case .hunterEmpty2: return "Empty. Hmm."
        case .hunterFound: return "Peekaboo."
        case .hunterNear1: return "I can hear your heart beating."
        case .hunterNear2: return "So close now. I can smell you."
        case .hostWhisper1: return "I can see you, sweetheart."
        case .hostWhisper2: return "Shh. He's right behind you."
        case .hostWhisper3: return "Don't make a sound."
        case .hunterPatrol1: return "Where are you hiding, guest?"
        case .hunterPatrol2: return "Come out, come out. I won't bite. Much."
        case .hunterPatrol3: return "This house has a lot of rooms. I know every one of them."
        case .hunterPatrol4: return "I can smell the rain on you."
        case .hunterLaugh: return "Heh. Heh heh heh."
        case .hunterHeard1: return "What was that?"
        case .hunterHeard2: return "I heard you."
        case .hunterHeard3: return "Somebody's walking on my floors."
        case .hunterSpotted1: return "There you are!"
        case .hunterSpotted2: return "Found you, guest!"
        case .hunterLost1: return "Hiding again? You can't hide forever."
        case .hunterLost2: return "Fine. I'll find you later."
        case .hunterCaught: return "Got you. Welcome home."
        case .hostWelcome: return "Welcome to Hollow Manor, sweetheart. We've been expecting you."
        case .hostHeard1: return "Did you hear that, darling? I think our guest is downstairs."
        case .hostHeard2: return "Darling, go and look. Somebody is walking around down there."
        case .hostTaunt1: return "Come out, sweetheart. Dinner's getting cold."
        case .hostTaunt2: return "Your friend asked about you. Isn't that sweet?"
        case .hostCaught: return "Oh, don't cry. You're part of the family now."
        case .hostEscaped: return "Leaving so soon? You'll be back. They always come back."
        case .friendLetter:
            return "Hey. It's me. I know it's been a while. I'm at a big house called Hollow Manor, and I need you. "
                + "Please come. Come alone."
        case .friendTape1:
            return "If you found this tape, don't trust the letter. They made me write it. "
                + "The front door key is always hidden somewhere downstairs, in a drawer or a cupboard. "
                + "Search quietly. He hears everything. And stay off the hallway floorboards if he's close."
        }
    }

    static let hunterPatrol: [VoiceLine] = [.hunterPatrol1, .hunterPatrol2, .hunterPatrol3, .hunterPatrol4, .hunterLaugh]
    static let hunterHeard: [VoiceLine] = [.hunterHeard1, .hunterHeard2, .hunterHeard3]
    static let hunterSpotted: [VoiceLine] = [.hunterSpotted1, .hunterSpotted2]
    static let hunterLost: [VoiceLine] = [.hunterLost1, .hunterLost2]
    static let hostHeard: [VoiceLine] = [.hostHeard1, .hostHeard2]
    static let hostTaunts: [VoiceLine] = [.hostTaunt1, .hostTaunt2]
    static let hunterCheck: [VoiceLine] = [.hunterCheck1, .hunterCheck2]
    static let hunterEmpty: [VoiceLine] = [.hunterEmpty1, .hunterEmpty2]
    static let hunterNear: [VoiceLine] = [.hunterNear1, .hunterNear2]
    static let hostWhispers: [VoiceLine] = [.hostWhisper1, .hostWhisper2, .hostWhisper3]
    static let hostSpotted: [VoiceLine] = [.hostSpotted1, .hostSpotted2]
    static let hostPatrol: [VoiceLine] = [.hostPatrol1, .hostPatrol2]

    /// The friend's tape lines, by tape number.
    public static func tape(_ n: Int) -> VoiceLine? {
        switch n {
        case 1: return .friendTape1
        case 2: return .friendTape2
        case 3: return .friendTape3
        default: return nil
        }
    }
}
