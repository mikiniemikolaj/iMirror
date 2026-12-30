import Foundation

enum SoundAccess {
    private typealias Look = @convention(c) (CFString, CFDictionary?) -> Int
    private typealias Ask = @convention(c) (CFString, CFDictionary?, @escaping @convention(block) (Bool) -> Void) -> Void

    private static let service = "kTCCServiceAudioCapture" as CFString
    private static let library = dlopen("/System/Library/PrivateFrameworks/TCC.framework/TCC", RTLD_NOW)

    static var isAllowed: Bool {
        guard let look = function("TCCAccessPreflight", as: Look.self) else { return true }
        return look(service, nil) == 0
    }

    static func ask(_ answer: @escaping (Bool) -> Void) {
        guard !isAllowed, let ask = function("TCCAccessRequest", as: Ask.self) else { return answer(true) }
        ask(service, nil) { isAllowed in
            DispatchQueue.main.async { answer(isAllowed) }
        }
    }

    private static func function<T>(_ name: String, as type: T.Type) -> T? {
        guard let library, let symbol = dlsym(library, name) else { return nil }
        return unsafeBitCast(symbol, to: type)
    }
}
