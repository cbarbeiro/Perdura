import Foundation

/// The symbols an area can have. The raw value is the SF Symbol's name.
enum AreaSymbol: String, CaseIterable, Identifiable, Sendable {
    case house
    case kitchen = "refrigerator"
    case computer = "desktopcomputer"
    case car
    case children = "figure.and.child.holdinghands"
    case work = "briefcase"
    case bedroom = "bed.double"
    case garden = "leaf"
    case tools = "wrench.and.screwdriver"
    case camera
    case bicycle
    case pet = "pawprint"
    case clothes = "tshirt"
    case tag

    var id: Self { self }

    /// The symbol's name for people, read aloud by VoiceOver too.
    var title: LocalizedStringResource {
        switch self {
        case .house: "House"
        case .kitchen: "Fridge"
        case .computer: "Computer"
        case .car: "Car"
        case .children: "Children"
        case .work: "Briefcase"
        case .bedroom: "Bed"
        case .garden: "Leaf"
        case .tools: "Tools"
        case .camera: "Camera"
        case .bicycle: "Bicycle"
        case .pet: "Paw"
        case .clothes: "Clothes"
        case .tag: "Tag"
        }
    }
}
