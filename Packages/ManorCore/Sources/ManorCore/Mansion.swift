/// Hollow Manor: the ground floor and, below it on the map, the upstairs. Both floors share one text map so the
/// same path finding and line of sight work everywhere. The solid rows between them (13 and 14) keep anyone from
/// seeing through the ceiling; the only way between floors is the staircase.
///
///     x: 0         1         2
///        0123456789012345678901234
///      0 #########################
///      1 #KKKKKK#DDDDDDD#LLLLLLLL#    Kitchen, Dining room, Library
///      2 #KKKKKK#DDDDDDD#LLLLLLLL#
///      3 #KKKKKK+DDDDDDD#LLLLLLLL#
///      4 #KKKKKK#DDDDDDD#LLLLLLLL#
///      5 ###+#######+#######+#####
///      6 #HHHHHHHHHHHHHHHHHHHHHHH#    Hallway (the foot of the stairs is at the east end)
///      7 #HHHHHHHHHHHHHHHHHHHHHHH#
///      8 ###+#######+#######+#####
///      9 #PPP#SSSSSSS#FFFFFFFFFFF#    Pantry, Study, Foyer
///     10 #PPP#SSSSSSS#FFFFFFFFFFF#
///     11 #PPP#SSSSSSS#FFFFFFFFFFF#
///     12 #PPP#SSSSSSS#FFFFFFFFFFF#
///     13 ################=########    = is the front door
///     14 #########################    Upstairs starts here
///     15 #BBBBBB#NNNNNNN#MMMMMMMM#    Guest bedroom, Nursery, Master bedroom
///     16 #BBBBBB#NNNNNNN#MMMMMMMM#
///     17 #BBBBBB#NNNNNNN#MMMMMMMM#
///     18 #BBBBBB#NNNNNNN#MMMMMMMM#
///     19 ###+#######+#######+#####
///     20 #UUUUUUUUUUUUUUUUUUUUUUU#    Landing (right above the hallway; the top of the stairs is at the east end)
///     21 #UUUUUUUUUUUUUUUUUUUUUUU#
///     22 #####+###################
///     23 #WWWWWWWW################    Bathroom
///     24 #WWWWWWWW################
///     25 #WWWWWWWW################
///     26 #########################
public enum Mansion {
    public static let map = [
        "#########################",
        "#KKKKKK#DDDDDDD#LLLLLLLL#",
        "#KKKKKK#DDDDDDD#LLLLLLLL#",
        "#KKKKKK+DDDDDDD#LLLLLLLL#",
        "#KKKKKK#DDDDDDD#LLLLLLLL#",
        "###+#######+#######+#####",
        "#HHHHHHHHHHHHHHHHHHHHHHH#",
        "#HHHHHHHHHHHHHHHHHHHHHHH#",
        "###+#######+#######+#####",
        "#PPP#SSSSSSS#FFFFFFFFFFF#",
        "#PPP#SSSSSSS#FFFFFFFFFFF#",
        "#PPP#SSSSSSS#FFFFFFFFFFF#",
        "#PPP#SSSSSSS#FFFFFFFFFFF#",
        "################=########",
        "#########################",
        "#BBBBBB#NNNNNNN#MMMMMMMM#",
        "#BBBBBB#NNNNNNN#MMMMMMMM#",
        "#BBBBBB#NNNNNNN#MMMMMMMM#",
        "#BBBBBB#NNNNNNN#MMMMMMMM#",
        "###+#######+#######+#####",
        "#UUUUUUUUUUUUUUUUUUUUUUU#",
        "#UUUUUUUUUUUUUUUUUUUUUUU#",
        "#####+###################",
        "#WWWWWWWW################",
        "#WWWWWWWW################",
        "#WWWWWWWW################",
        "#########################",
    ]

    /// The first map row of the upstairs.
    public static let upstairsRow = 14

    public static let rooms = [
        // Ground floor
        Room(code: "K", name: "Kitchen", spokenName: "the kitchen", surface: .tile),
        Room(code: "D", name: "Dining room", spokenName: "the dining room", surface: .wood),
        Room(code: "L", name: "Library", spokenName: "the library", surface: .carpet),
        Room(code: "H", name: "Hallway", spokenName: "the hallway", surface: .creakyWood),
        Room(code: "P", name: "Pantry", spokenName: "the pantry", surface: .stone),
        Room(code: "S", name: "Study", spokenName: "the study", surface: .carpet),
        Room(code: "F", name: "Foyer", spokenName: "the foyer", surface: .marble),
        // Upstairs
        Room(code: "B", name: "Guest bedroom", spokenName: "the guest bedroom", surface: .carpet),
        Room(code: "N", name: "Nursery", spokenName: "the nursery", surface: .wood),
        Room(code: "M", name: "Master bedroom", spokenName: "the master bedroom", surface: .carpet),
        Room(code: "U", name: "Landing", spokenName: "the landing", surface: .creakyWood),
        Room(code: "W", name: "Bathroom", spokenName: "the bathroom", surface: .tile),
    ]

    public static let stairsBottom = Cell(22, 7)
    public static let stairsTop = Cell(22, 21)

    public static let features = [
        // Kitchen
        Feature("kitchenDrawers", "kitchen drawers", Cell(1, 1), .searchable),
        Feature("sinkCupboard", "cupboard under the sink", Cell(5, 1), .searchable),
        // Dining room
        Feature("sideboard", "sideboard", Cell(13, 1), .searchable),
        Feature("diningTable", "dining table", Cell(11, 2), .hidingSpot),
        // Library
        Feature("writingDesk", "writing desk", Cell(17, 1), .searchable),
        Feature("bookshelf", "bookshelf", Cell(21, 1), .searchable),
        Feature("libraryCupboard", "tall cupboard", Cell(23, 3), .hidingSpot),
        // Hallway
        Feature("clock", "grandfather clock", Cell(12, 6), .landmark),
        Feature("stairsUp", "staircase up", stairsBottom, .stairs(to: stairsTop)),
        // Pantry
        Feature("pantryShelves", "pantry shelves", Cell(1, 10), .searchable),
        Feature("flourSacks", "flour sacks", Cell(2, 12), .hidingSpot),
        // Study
        Feature("studyDesk", "study desk", Cell(8, 10), .searchable),
        Feature("filingCabinet", "filing cabinet", Cell(11, 12), .searchable),
        Feature("wardrobe", "wardrobe", Cell(5, 12), .hidingSpot),
        // Foyer
        Feature("sideTable", "side table", Cell(14, 10), .searchable),
        Feature("coatCloset", "coat closet", Cell(23, 10), .hidingSpot),
        Feature("frontDoor", "front door", Cell(16, 12), .frontDoor),

        // Guest bedroom
        Feature("guestBed", "bed", Cell(2, 16), .hidingSpot),
        Feature("dresser", "dresser", Cell(6, 15), .searchable),
        Feature("nightstand", "nightstand", Cell(1, 18), .searchable),
        // Nursery
        Feature("toyChest", "toy chest", Cell(9, 15), .searchable),
        Feature("crib", "crib", Cell(13, 18), .searchable),
        Feature("musicBox", "music box", Cell(14, 15), .landmark),
        // Master bedroom
        Feature("vanity", "vanity table", Cell(17, 15), .searchable),
        Feature("jewelleryBox", "jewellery box", Cell(22, 15), .searchable),
        Feature("bedsideTable", "bedside table", Cell(20, 18), .searchable),
        Feature("bigWardrobe", "big wardrobe", Cell(23, 17), .hidingSpot),
        // Landing
        Feature("stairsDown", "staircase down", stairsTop, .stairs(to: stairsBottom)),
        Feature("atticDoor", "attic door", Cell(15, 20), .atticDoor),
        Feature("linenCupboard", "linen cupboard", Cell(1, 20), .hidingSpot),
        // Bathroom
        Feature("medicineCabinet", "medicine cabinet", Cell(2, 23), .searchable),
        Feature("bathtub", "bathtub", Cell(7, 25), .hidingSpot),
    ]

    /// The whole house, both floors.
    public static let house = FloorPlan(map: map, rooms: rooms, features: features, upstairsRow: upstairsRow)

    /// The plan the game uses (the whole house). The name is older than the upstairs.
    public static var groundFloor: FloorPlan { house }

    /// Where the player starts: just inside the front door, facing into the house.
    public static let playerStart = Cell(16, 11)
    /// Where the Hunter starts: the kitchen, far from the front door.
    public static let hunterStart = Cell(3, 2)
    /// Where the Host starts: her bedroom.
    public static let hostStart = Cell(19, 16)
    /// Where you wake up after being caught: beside the bed in the guest bedroom.
    public static let wakeCell = Cell(3, 17)

    /// The friend's first tape (kept for older tests).
    public static let tapeSpot = "studyDesk"
    /// The friend's tapes are always in the same places, so the story comes in order as you explore.
    public static let tapeSpots: [String: Int] = ["studyDesk": 1, "toyChest": 2, "bedsideTable": 3]

    /// The Host won't set foot in the nursery.
    public static let nurseryCode: Character = "N"
}
