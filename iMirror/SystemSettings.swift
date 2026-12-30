import AppKit

enum SystemSettings: String {
    case camera = "com.apple.settings.PrivacySecurity.extension?Privacy_Camera"
    case recording = "com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture"
    case bluetoothAccess = "com.apple.settings.PrivacySecurity.extension?Privacy_Bluetooth"
    case localNetwork = "com.apple.settings.PrivacySecurity.extension?Privacy_LocalNetwork"
    case bluetooth = "com.apple.BluetoothSettings"
    case airPlay = "com.apple.AirDrop-Handoff-Settings.extension"

    func open() {
        guard let address = URL(string: "x-apple.systempreferences:\(rawValue)") else { return }
        NSWorkspace.shared.open(address)
    }
}
