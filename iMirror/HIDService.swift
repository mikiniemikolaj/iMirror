import Foundation

enum HIDService {
    static let record: [String: Any] = [
        "0001 - ServiceClassIDList": [uuid(0x1124)],
        "0004 - ProtocolDescriptorList": [[uuid(0x0100), number(17, size: 2)], [uuid(0x0011)]],
        "0005 - BrowseGroupList": [uuid(0x1002)],
        "0006 - LanguageBaseAttributeIDList": [number(0x656E, size: 2), number(0x006A, size: 2), number(0x0100, size: 2)],
        "0009 - BluetoothProfileDescriptorList": [[uuid(0x1124), number(0x0101, size: 2)]],
        "000D - AdditionalProtocolDescriptorLists": [[[uuid(0x0100), number(19, size: 2)], [uuid(0x0011)]]],
        "0100 - ServiceName": "iMirror",
        "0101 - ServiceDescription": "Mysz i klawiatura",
        "0102 - ProviderName": "iMirror",
        "0201 - HIDParserVersion": number(0x0111, size: 2),
        "0202 - HIDDeviceSubclass": number(0xC0, size: 1),
        "0203 - HIDCountryCode": number(0, size: 1),
        "0204 - HIDVirtualCable": flag(true),
        "0205 - HIDReconnectInitiate": flag(true),
        "0206 - HIDDescriptorList": [[number(0x22, size: 1), text(HIDLayout.map)]],
        "0207 - HIDLANGIDBaseList": [[number(0x0409, size: 2), number(0x0100, size: 2)]],
        "0209 - HIDBatteryPower": flag(true),
        "020A - HIDRemoteWake": flag(true),
        "020C - HIDSupervisionTimeout": number(0x0C80, size: 2),
        "020D - HIDNormallyConnectable": flag(true),
        "020E - HIDBootDevice": flag(false)
    ]

    private static func number(_ value: Int, size: Int) -> [String: Any] {
        ["DataElementType": 1, "DataElementSize": size, "DataElementValue": value]
    }

    private static func text(_ value: Data) -> [String: Any] {
        ["DataElementType": 4, "DataElementSize": value.count, "DataElementValue": value]
    }

    private static func flag(_ value: Bool) -> [String: Any] {
        ["DataElementType": 5, "DataElementSize": 1, "DataElementValue": value ? 1 : 0]
    }

    private static func uuid(_ value: UInt16) -> Data {
        Data([UInt8(value >> 8), UInt8(value & 0xFF)])
    }
}
