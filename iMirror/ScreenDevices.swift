import AVFoundation
import CoreMediaIO
import IOKit

enum ScreenDevices {
    static let model = "iOS Device"

    private static let search = AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .muxed, position: .unspecified)

    static var hasCable: Bool {
        let wanted: [String: Any] = [kIOProviderClassKey: "IOUSBHostDevice", kIOPropertyMatchKey: ["USB Product Name": "iPhone"]]
        let phone = IOServiceGetMatchingService(kIOMainPortDefault, wanted as CFDictionary)
        IOObjectRelease(phone)
        return phone != IO_OBJECT_NULL
    }

    static func allow() {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyAllowScreenCaptureDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
        var allowed: UInt32 = 1
        CMIOObjectSetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &allowed)
    }

    static func phone() -> AVCaptureDevice? {
        search.devices.first { $0.modelID == model }
    }
}
