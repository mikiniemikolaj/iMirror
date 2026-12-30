import Foundation

enum PhoneFinder {
    struct Found: Hashable {
        let address: String
        let name: String
    }

    static func paired() -> [Found] {
        let profiler = Process()
        let output = Pipe()
        profiler.executableURL = URL(filePath: "/usr/sbin/system_profiler")
        profiler.arguments = ["SPBluetoothDataType", "-json"]
        profiler.standardOutput = output
        guard (try? profiler.run()) != nil else { return [] }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        profiler.waitUntilExit()
        guard let report = try? JSONDecoder().decode(Report.self, from: data) else { return [] }
        return report.sections.flatMap(\.phones)
    }

    private struct Report: Decodable {
        let sections: [Section]

        enum CodingKeys: String, CodingKey {
            case sections = "SPBluetoothDataType"
        }
    }

    private struct Section: Decodable {
        let connected: [[String: Device]]?
        let remembered: [[String: Device]]?

        var phones: [Found] {
            ((connected ?? []) + (remembered ?? [])).flatMap { named in
                named.compactMap { name, device in
                    guard device.isPhone, let address = device.address else { return nil }
                    return Found(address: address, name: name == address ? "iPhone" : name)
                }
            }
        }

        enum CodingKeys: String, CodingKey {
            case connected = "device_connected"
            case remembered = "device_not_connected"
        }
    }

    private struct Device: Decodable {
        let address: String?
        let kind: String?
        let maker: String?

        var isPhone: Bool { kind == "Mobile Phone" && maker == "0x004C" }

        enum CodingKeys: String, CodingKey {
            case address = "device_address"
            case kind = "device_minorType"
            case maker = "device_vendorID"
        }
    }
}
