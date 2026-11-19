import Foundation
import Observation

/// The two sections of the main window. Their titles are the segment labels and the View menu items.
enum AppSection: String, CaseIterable, Identifiable {
    case notes
    case board

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notes: Strings.notesTitle
        case .board: Strings.boardTitle
        }
    }
}

/// The section the main window shows. One instance, created by `AgenticMain`, so the window, the
/// commands and the menu bar panel agree. The choice is remembered across launches.
@MainActor
@Observable
final class SectionModel {
    private(set) var selected: AppSection
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selected = defaults.string(forKey: SectionKeys.selected).flatMap(AppSection.init(rawValue:)) ?? .notes
    }

    /// Shows `section` in the window. Choosing the section already shown changes nothing.
    func select(_ section: AppSection) {
        guard section != selected else { return }
        selected = section
        defaults.set(section.rawValue, forKey: SectionKeys.selected)
    }
}
