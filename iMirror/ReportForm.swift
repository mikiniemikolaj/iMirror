import Foundation

struct ReportForm {
    struct Refused: Error {}

    private static let address = URL(string: "https://docs.google.com/forms/d/e/1FAIpQLSeMpExHRF-gbm-YInRFCDkGMUng2Mb6WXTYOBHf1WoCVi3D0g")!
    private static let names = ["entry.1105963794", "entry.667710841", "entry.39480342"]
    private static let answer = "formResponse"
    private static let patience = 20.0
    private static let longest = 2500

    let problem: String
    let contact: String
    let details: String

    var page: URL { URL(string: "\(Self.address)/viewform?usp=pp_url&\(fields(upTo: Self.longest))") ?? Self.address }

    func send() async throws {
        var request = URLRequest(url: Self.address.appending(path: Self.answer), timeoutInterval: Self.patience)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(fields().utf8)
        let (_, response) = try await URLSession(configuration: .ephemeral).data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.lastPathComponent == Self.answer else { throw Refused() }
    }

    private func fields(upTo limit: Int = .max) -> String {
        zip(Self.names, [problem, contact, details]).map { "\($0)=\(Self.escape($1, upTo: limit))" }.joined(separator: "&")
    }

    private static func escape(_ text: String, upTo limit: Int) -> String {
        var result = ""
        for character in text {
            let part = String(character).addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
            guard result.utf8.count + part.utf8.count <= limit else { break }
            result += part
        }
        return result
    }
}
