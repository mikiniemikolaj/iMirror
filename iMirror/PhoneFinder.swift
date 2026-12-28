import Foundation

enum PhoneFinder {
    static func address() -> String? {
        let profiler = Process()
        let output = Pipe()
        profiler.executableURL = URL(filePath: "/usr/sbin/system_profiler")
        profiler.arguments = ["SPBluetoothDataType", "-json"]
        profiler.standardOutput = output
        guard (try? profiler.run()) != nil else { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        profiler.waitUntilExit()
        guard let report = try? JSONDecoder().decode(Report.self, from: data) else { return nil }
        return report.sections.flatMap(\.devices).first(where: \.isPhone)?.address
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

        var devices: [Device] {
            let named = (connected ?? []) + (remembered ?? [])
            return named.flatMap { Array($0.values) }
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
