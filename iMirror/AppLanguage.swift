import Combine
import SwiftUI

enum Language: String, CaseIterable {
    case english = "en"
    case polish = "pl"

    private static let texts = Dictionary(uniqueKeysWithValues: allCases.map { language in
        (language, Bundle.main.url(forResource: language.rawValue, withExtension: "lproj").flatMap(Bundle.init) ?? .main)
    })

    init(wanted: [String]) {
        self = Bundle.preferredLocalizations(from: Self.allCases.map(\.rawValue), forPreferences: wanted).first.flatMap(Self.init) ?? .english
    }

    var name: String { self == .english ? "English" : "Polski" }
    var locale: Locale { Locale(identifier: rawValue) }
    var texts: Bundle { Self.texts[self] ?? .main }
}

final class AppLanguage: ObservableObject {
    static let shared = AppLanguage()

    @Published private(set) var current = Language(wanted: AppLanguage.wanted)

    private static let memory = "AppleLanguages"
    private static var wanted: [String] { UserDefaults.standard.stringArray(forKey: memory) ?? [] }

    var choice: Language? {
        get { Self.saved(for: kCFPreferencesCurrentApplication).map(Language.init) }
        set {
            UserDefaults.standard.set(newValue.map { [$0.rawValue] }, forKey: Self.memory)
            current = Language(wanted: Self.wanted)
        }
    }

    var system: [String] {
        choice == nil ? Self.wanted : Self.saved(for: kCFPreferencesAnyApplication) ?? []
    }

    var changes: AnyPublisher<Void, Never> {
        $current.dropFirst().receive(on: DispatchQueue.main).map { _ in }.prepend(()).eraseToAnyPublisher()
    }

    var knowsPolish: Bool { system.contains { $0.hasPrefix(Language.polish.rawValue) } }

    func keepPolish() {
        if choice == nil, current != .polish, knowsPolish { choice = .polish }
    }

    private static func saved(for app: CFString) -> [String]? {
        CFPreferencesCopyValue(memory as CFString, app, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [String]
    }
}

struct Translated<Content: View>: View {
    let content: Content
    @ObservedObject private var language = AppLanguage.shared

    var body: some View {
        content
            .environment(\.locale, language.current.locale)
            .id(language.current)
    }
}

func tr(_ text: String.LocalizationValue) -> String {
    let language = AppLanguage.shared.current
    return String(localized: text, bundle: language.texts, locale: language.locale)
}
