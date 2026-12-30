import CryptoKit
import Foundation
import Security

struct AppInstaller {
    static let quietly = "opensQuietly"

    private static let name = "iMirror.app"
    private static let reopening = """
        while kill -0 "$0" 2>/dev/null; do sleep 0.1; done
        /usr/bin/open -n "$@" || { sleep 1; exec /usr/bin/open -n "$@"; }
        """
    private static let care = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)

    private let app = Bundle.main.bundleURL.resolvingSymlinksInPath()
    private let author = AppInstaller.author()

    var canInstall: Bool {
        author != nil && [app, app.deletingLastPathComponent()].allSatisfy { FileManager.default.isWritableFile(atPath: $0.path) }
    }

    func install(_ data: Data, of release: AppRelease) async throws {
        let sum = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard sum == release.checksum ?? sum else { throw AppUpdate.Problem.damaged }
        let files = FileManager.default
        let folder = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? files.removeItem(at: folder) }
        let image = folder.appending(path: "image.dmg"), next = folder.appending(path: app.lastPathComponent)
        try data.write(to: image)
        try await unpack(image, to: next, in: folder)
        try check(next, is: release.version)
        guard renamex_np(next.path, app.path, UInt32(RENAME_SWAP)) == 0 else { throw AppUpdate.Problem.locked }
    }

    func reopen(quietly isQuiet: Bool) throws {
        let process = Process()
        process.executableURL = URL(filePath: "/bin/sh")
        process.arguments = ["-c", Self.reopening, String(getpid())] + (isQuiet ? ["-g", app.path, "--args", "-\(Self.quietly)", "YES"] : [app.path])
        try process.run()
    }

    private func unpack(_ image: URL, to place: URL, in folder: URL) async throws {
        let volume = folder.appending(path: "volume")
        try FileManager.default.createDirectory(at: volume, withIntermediateDirectories: true)
        try await disk(["attach", image.path, "-readonly", "-nobrowse", "-noautoopen", "-mountpoint", volume.path])
        let copy = Result { try FileManager.default.copyItem(at: volume.appending(path: Self.name), to: place) }
        try? await disk(["detach", volume.path, "-force"])
        guard case .success = copy else { throw AppUpdate.Problem.foreign }
    }

    private func check(_ next: URL, is version: AppVersion) throws {
        let info = NSDictionary(contentsOf: next.appending(path: "Contents/Info.plist")) as? [String: Any] ?? [:]
        let own = (info["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init)
        let needed = (info["LSMinimumSystemVersion"] as? String).flatMap(AppVersion.init)
        var code: SecStaticCode?
        guard info[kCFBundleIdentifierKey as String] as? String == Bundle.main.bundleIdentifier, own == version,
              SecStaticCodeCreateWithPath(next as CFURL, [], &code) == errSecSuccess, let code, let author,
              SecStaticCodeCheckValidity(code, Self.care, author) == errSecSuccess else { throw AppUpdate.Problem.foreign }
        if let needed, let system = AppVersion.system, needed > system { throw AppUpdate.Problem.needsNewerSystem }
    }

    private func disk(_ arguments: [String]) async throws {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/hdiutil")
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try await withCheckedThrowingContinuation { (end: CheckedContinuation<Void, Error>) in
            process.terminationHandler = { $0.terminationStatus == 0 ? end.resume() : end.resume(throwing: AppUpdate.Problem.damaged) }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                end.resume(throwing: error)
            }
        }
    }

    private static func author() -> SecRequirement? {
        var code: SecCode?, file: SecStaticCode?, rule: SecRequirement?, text: CFString?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &file) == errSecSuccess, let file,
              SecCodeCopyDesignatedRequirement(file, [], &rule) == errSecSuccess, let rule,
              SecRequirementCopyString(rule, [], &text) == errSecSuccess,
              (text as String?)?.contains("certificate") == true else { return nil }
        return rule
    }
}
