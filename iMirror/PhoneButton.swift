enum PhoneButton: CaseIterable {
    case home
    case apps
    case lock

    var title: String {
        switch self {
        case .home: tr("Ekran początkowy")
        case .apps: tr("Przełącznik aplikacji")
        case .lock: tr("Zablokuj ekran")
        }
    }

    var symbol: String {
        switch self {
        case .home: "square.grid.3x3.fill"
        case .apps: "square.stack.fill"
        case .lock: "lock.fill"
        }
    }

    var key: String {
        switch self {
        case .home: "1"
        case .apps: "2"
        case .lock: "l"
        }
    }
}
