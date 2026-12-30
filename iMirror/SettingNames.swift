import Foundation

struct SettingNames: Equatable {
    static let mac = SettingNames(isPolish: Locale.preferredLanguages.first?.hasPrefix("pl") == true)
    static var phone: SettingNames {
        get { SettingNames(isPolish: UserDefaults.standard.object(forKey: memory) as? Bool ?? mac.isPolish) }
        set { UserDefaults.standard.set(newValue.isPolish, forKey: memory) }
    }

    private static let memory = "isPhonePolish"

    let isPolish: Bool

    var other: SettingNames { SettingNames(isPolish: !isPolish) }

    var settings: String { isPolish ? "Ustawienia" : "Settings" }
    var accessibility: String { isPolish ? "Dostępność" : "Accessibility" }
    var touch: String { isPolish ? "Dotyk" : "Touch" }
    var pair: String { isPolish ? "Pozwól" : "Pair" }
    var trust: String { isPolish ? "Zaufaj" : "Trust" }
    var controls: String { isPolish ? "Centrum sterowania" : "Control Center" }
    var mirroring: String { isPolish ? "Klonowanie ekranu" : "Screen Mirroring" }
    var shortcuts: String { isPolish ? "Skróty" : "Shortcuts" }
    var edit: String { isPolish ? "Edycja" : "Edit" }
    var automation: String { isPolish ? "Automatyzacja" : "Automation" }
    var anyDevice: String { isPolish ? "Dowolne urządzenie" : "Any Device" }
    var setAssistiveTouch: String { isPolish ? "Ustaw AssistiveTouch" : "Set AssistiveTouch" }
    var disconnected: String { isPolish ? "Rozłączono" : "Disconnected" }
    var off: String { isPolish ? "Wył." : "Off" }
    var allow: String { isPolish ? "Pozwól" : "Allow" }
    var receiver: String { isPolish ? "Odbiornik AirPlay" : "AirPlay Receiver" }
    var sameNetwork: String { isPolish ? "Każdy w tej samej sieci" : "Anyone on the Same Network" }
}
