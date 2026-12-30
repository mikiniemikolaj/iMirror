import AVFoundation
import CoreMediaIO
import IOKit

enum ScreenDevices {
    static let model = "iOS Device"

    private static let queue = DispatchQueue(label: "pl.michal.iMirror.devices", qos: .userInitiated)
    private static var search: AVCaptureDevice.DiscoverySession?

    static var owners: [PictureOwner] {
        let ready = phones.map(owner)
        return plugged.map { cable in ready.first { $0.cable == cable } ?? PictureOwner(name: "", cable: cable) }
    }

    static func prepare(_ isDone: @escaping () -> Void) {
        guard search == nil else { return isDone() }
        queue.async {
            allow()
            DispatchQueue.main.async {
                search = AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .muxed, position: .unspecified)
                isDone()
            }
        }
    }

    static var phones: [AVCaptureDevice] {
        search?.devices.filter { $0.modelID == model } ?? []
    }

    static func owner(of phone: AVCaptureDevice) -> PictureOwner {
        PictureOwner(name: phone.localizedName, cable: plain(phone.uniqueID))
    }

    private static func allow() {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyAllowScreenCaptureDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
        var allowed: UInt32 = 1
        CMIOObjectSetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &allowed)
    }

    private static var plugged: [String] {
        let wanted: [String: Any] = [kIOProviderClassKey: "IOUSBHostDevice", kIOPropertyMatchKey: ["USB Product Name": "iPhone"]]
        var list = io_iterator_t()
        guard IOServiceGetMatchingServices(kIOMainPortDefault, wanted as CFDictionary, &list) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(list) }
        return Array(sequence(state: list) { list in
            let phone = IOIteratorNext(list)
            guard phone != IO_OBJECT_NULL else { return nil }
            defer { IOObjectRelease(phone) }
            let number = IORegistryEntryCreateCFProperty(phone, "USB Serial Number" as CFString, nil, 0)?.takeRetainedValue() as? String
            return plain(number ?? "")
        })
    }

    private static func plain(_ number: String) -> String {
        number.replacing("-", with: "").lowercased()
    }
}
