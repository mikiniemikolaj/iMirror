import CoreBluetooth
import Foundation
import IOBluetooth

enum PhoneFinder {
    struct Found: Hashable {
        let address: String
        let name: String
    }

    private static let kind = "Mobile Phone"
    private static let maker = "0x004C"

    static func paired() async -> [Found] {
        let devices = await Task.detached { devices() }.value
        return await MainActor.run { devices.filter(\.isPhone).map(\.found) }
    }

    private static func devices() -> [Device] {
        let profiler = Process()
        let output = Pipe()
        profiler.executableURL = URL(filePath: "/usr/sbin/system_profiler")
        profiler.arguments = ["SPBluetoothDataType", "-json"]
        profiler.standardOutput = output
        guard (try? profiler.run()) != nil else { return [] }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        profiler.waitUntilExit()
        guard let report = try? JSONDecoder().decode(Report.self, from: data) else { return [] }
        return report.sections.flatMap(\.devices)
    }

    private struct Device {
        let found: Found
        let kind: String?

        @MainActor var isPhone: Bool {
            if kind == PhoneFinder.kind { return true }
            guard CBManager.authorization == .allowedAlways, let device = IOBluetoothDevice(addressString: found.address) else { return false }
            return Int(device.deviceClassMajor) == kBluetoothDeviceClassMajorPhone
        }
    }

    private struct Report: Decodable {
        let sections: [Section]

        enum CodingKeys: String, CodingKey {
            case sections = "SPBluetoothDataType"
        }
    }

    private struct Section: Decodable {
        let connected: [[String: Details]]?
        let remembered: [[String: Details]]?

        var devices: [Device] {
            ((connected ?? []) + (remembered ?? [])).flatMap { named in
                named.compactMap { name, details in
                    guard details.maker == maker, let address = details.address else { return nil }
                    return Device(found: Found(address: address, name: name == address ? "iPhone" : name), kind: details.kind)
                }
            }
        }

        enum CodingKeys: String, CodingKey {
            case connected = "device_connected"
            case remembered = "device_not_connected"
        }
    }

    private struct Details: Decodable {
        let address: String?
        let kind: String?
        let maker: String?

        enum CodingKeys: String, CodingKey {
            case address = "device_address"
            case kind = "device_minorType"
            case maker = "device_vendorID"
        }
    }
}
