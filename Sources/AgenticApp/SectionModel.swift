import Foundation
import Observation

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

@MainActor
@Observable
final class SectionModel {
    private(set) var selected: AppSection
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selected = defaults.string(forKey: SectionKeys.selected).flatMap(AppSection.init(rawValue:)) ?? .notes
    }

    func select(_ section: AppSection) {
        guard section != selected else { return }
        selected = section
        defaults.set(section.rawValue, forKey: SectionKeys.selected)
    }
}
