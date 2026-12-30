import AppKit
import ServiceManagement

enum LoginItem {
    static var isOn: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set { newValue ? try? SMAppService.mainApp.register() : try? SMAppService.mainApp.unregister() }
    }

    static var didLaunchApp: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
