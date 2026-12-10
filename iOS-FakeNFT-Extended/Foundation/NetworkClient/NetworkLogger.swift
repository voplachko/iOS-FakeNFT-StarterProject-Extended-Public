import Foundation
import os

struct NetworkLogger: Sendable {
    var maxBodyLength = Constants.defaultMaxBodyLength

    // MARK: - Печать

    func logRequest(_ request: URLRequest, id: Int) {
        debug(formatRequest(request, id: id))
    }

    func logResponse(
        _ response: HTTPURLResponse,
        data: Data,
        request: URLRequest,
        id: Int,
        duration: Duration
    ) {
        let message = formatResponse(
            response,
            data: data,
            request: request,
            id: id,
            duration: duration
        )
        debug(message)
    }

    func logError(
        _ error: Error,
        request: URLRequest,
        id: Int,
        duration: Duration
    ) {
        #if DEBUG
        let message = formatError(
            error,
            request: request,
            id: id,
            duration: duration
        )
        AppLog.network.error("\(message, privacy: .public)")
        #else
        let path = Self.shortPath(request.url)
        AppLog.network.error("#\(id) \(path) failed: \(error.localizedDescription)")
        #endif
    }

    func logDecodingError(
        _ error: Error,
        type: Any.Type,
        data: Data,
        id: Int
    ) {
        #if DEBUG
        let message = formatDecodingError(
            error,
            type: type,
            data: data,
            id: id
        )
        AppLog.network.error("\(message, privacy: .public)")
        #else
        AppLog.network.error("#\(id) decoding \(String(describing: type)) failed: \(Self.describe(error))")
        #endif
    }

    func logRetry(
        _ request: URLRequest,
        retry: Int,
        of maxRetries: Int,
        delay: Duration
    ) {
        debug("↻ RETRY \(retry)/\(maxRetries) in \(milliseconds(delay)) · \(requestLine(request))")
    }

    private func debug(_ message: String) {
        #if DEBUG
        AppLog.network.debug("\(message, privacy: .public)")
        #endif
    }

    // MARK: - Форматирование

    func formatRequest(_ request: URLRequest, id: Int) -> String {
        var lines = [requestLine(request)]
        lines += section("Headers", headerLines(request.allHTTPHeaderFields ?? [:]))

        if let body = request.httpBody, !body.isEmpty {
            let contentType = request.value(forHTTPHeaderField: "Content-Type") ?? ""
            if contentType.contains("x-www-form-urlencoded") {
                lines += section("Body (form)", formLines(body))
            } else {
                lines += section("Body", bodyLines(body))
            }
        }
        if request.value(forHTTPHeaderField: Self.tokenHeader)?.isEmpty ?? true {
            lines += ["", "⚠️ Токен пустой — сервер отклонит запрос (RequestConstants.token)"]
        }
        return frame(title: "REQUEST #\(id)", lines: lines)
    }

    func formatResponse(
        _ response: HTTPURLResponse,
        data: Data,
        request: URLRequest,
        id: Int,
        duration: Duration
    ) -> String {
        let isSuccess = HTTPStatusCode.success ~= response.statusCode
        let status = HTTPURLResponse.localizedString(forStatusCode: response.statusCode)
        var lines = [
            requestLine(request),
            "Status: \(isSuccess ? "✅" : "❌") \(response.statusCode) \(status)"
                + " · \(milliseconds(duration)) · \(byteCount(data.count))"
        ]
        lines += section("Body", data.isEmpty ? ["(пусто)"] : bodyLines(data))
        return frame(title: "RESPONSE #\(id)", lines: lines)
    }

    func formatError(
        _ error: Error,
        request: URLRequest,
        id: Int,
        duration: Duration
    ) -> String {
        var lines = [requestLine(request)]
        lines.append("❌ \(error.localizedDescription)")
        if let urlError = error as? URLError {
            lines.append("URLError code: \(urlError.code.rawValue)")
            let offlineCodes: [URLError.Code] = [.notConnectedToInternet, .cannotFindHost, .timedOut]
            if offlineCodes.contains(urlError.code) {
                lines.append("Подсказка: проверьте подключение к сети и доступность сервера")
            }
        }
        lines.append("Время: \(milliseconds(duration))")
        return frame(title: "ERROR #\(id)", lines: lines)
    }

    func formatDecodingError(
        _ error: Error,
        type: Any.Type,
        data: Data,
        id: Int
    ) -> String {
        var lines = ["Не удалось разобрать ответ в \(type)", "❌ \(Self.describe(error))"]
        lines += section("Body", bodyLines(data))
        return frame(title: "PARSING ERROR #\(id)", lines: lines)
    }

    // MARK: - Части

    static let tokenHeader = "X-Practicum-Mobile-Token"

    private func requestLine(_ request: URLRequest) -> String {
        "\(request.httpMethod ?? "GET") \(Self.shortPath(request.url))"
    }

    static func shortPath(_ url: URL?) -> String {
        guard let url else { return "-" }
        var path = url.path
        for prefix in ["/api/", "/"] where path.hasPrefix(prefix) {
            path.removeFirst(prefix.count)
            break
        }
        if let query = url.query, !query.isEmpty {
            path += "?\(query)"
        }
        return path.isEmpty ? "/" : path
    }

    private func headerLines(_ headers: [String: String]) -> [String] {
        headers
            .sorted { $0.key < $1.key }
            .map { key, value in
                "\(key): \(key == Self.tokenHeader ? Self.mask(value) : value)"
            }
    }

    private func formLines(_ body: Data) -> [String] {
        guard let query = String(data: body, encoding: .utf8) else { return ["(не UTF-8)"] }
        return query
            .split(separator: "&")
            .map { pair in
                let parts = pair.split(separator: "=", maxSplits: 1).map {
                    String($0).removingPercentEncoding ?? String($0)
                }
                return "\(parts.first ?? "") = \(parts.count > 1 ? parts[1] : "")"
            }
    }

    private func bodyLines(_ data: Data) -> [String] {
        truncate(Self.prettyJSON(data) ?? String(bytes: data, encoding: .utf8) ?? "<\(data.count) bytes>")
            .components(separatedBy: "\n")
    }

    private func section(_ title: String, _ lines: [String]) -> [String] {
        guard !lines.isEmpty else { return [] }
        return ["", "\(title):"] + lines.map { "  \($0)" }
    }

    private func frame(title: String, lines: [String]) -> String {
        let sideLength = max(
            Constants.minFrameSideLength,
            (Constants.frameWidth - title.count - Constants.titlePadding) / 2
        )
        let side = String(repeating: "─", count: sideLength)
        let top = "\(side) \(title) \(side)"
        let bottom = String(repeating: "─", count: top.count)
        return ([top] + lines + [bottom]).joined(separator: "\n") + "\n"
    }

    private func truncate(_ text: String) -> String {
        guard text.count > maxBodyLength else { return text }
        return String(text.prefix(maxBodyLength)) + "\n… (ещё \(text.count - maxBodyLength) символов)"
    }

    private func milliseconds(_ duration: Duration) -> String {
        let ms = Double(duration.components.seconds) * 1_000
            + Double(duration.components.attoseconds) / 1e15
        return "\(Int(ms.rounded())) ms"
    }

    private func byteCount(_ count: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
    }

    // MARK: - Утилиты

    static func mask(_ token: String) -> String {
        guard !token.isEmpty else { return "(пусто)" }
        guard token.count > Constants.visibleTokenEdge * 2 else {
            return String(repeating: "•", count: token.count)
        }
        return "\(token.prefix(Constants.visibleTokenEdge))…\(token.suffix(Constants.visibleTokenEdge))"
    }

    static func prettyJSON(_ data: Data) -> String? {
        guard
            let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]),
            let pretty = try? JSONSerialization.data(
                withJSONObject: object,
                options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes, .fragmentsAllowed]
            )
        else { return nil }
        return String(data: pretty, encoding: .utf8)
    }

    static func describe(_ error: Error) -> String {
        guard let decodingError = error as? DecodingError else { return error.localizedDescription }
        func path(_ context: DecodingError.Context) -> String {
            let keys = context.codingPath.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }
            return keys.isEmpty ? "<корень>" : keys.joined(separator: ".")
        }
        switch decodingError {
        case .typeMismatch(let type, let context):
            return "Неверный тип в «\(path(context))»: ожидался \(type). \(context.debugDescription)"
        case .valueNotFound(let type, let context):
            return "Нет значения \(type) в «\(path(context))»"
        case .keyNotFound(let key, let context):
            return "Нет ключа «\(key.stringValue)» в «\(path(context))»"
        case .dataCorrupted(let context):
            return "Повреждённые данные в «\(path(context))»: \(context.debugDescription)"
        @unknown default:
            return decodingError.localizedDescription
        }
    }
}

private enum Constants {
    static let defaultMaxBodyLength = 4_000
    static let frameWidth = 44
    static let minFrameSideLength = 3
    static let titlePadding = 2
    static let visibleTokenEdge = 4
}
