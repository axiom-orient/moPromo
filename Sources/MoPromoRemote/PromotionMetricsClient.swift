#if !os(Linux)
import Foundation
import MoPromo

public enum PromotionMetricsEnvironment: String, Codable, Sendable {
    case production, debug
}

public enum PromotionMetricsError: Error, Equatable, Sendable {
    case consentNotGranted
    case bodyTooLarge
    case invalidResponse
    case redirectRejected
    case httpStatus(Int)
    case responseTooLarge
    case malformedResponse
    case notAccepted
    case transport
}

/// One opt-in, in-memory event POST. This client never stores consent or retries a request.
public struct PromotionMetricsClient: Sendable {
    public let endpoint: PromotionEndpoint
    public let environment: PromotionMetricsEnvironment

    public init(endpoint: PromotionEndpoint, environment: PromotionMetricsEnvironment = .production) {
        self.endpoint = endpoint
        self.environment = environment
    }

    /// Returns `.consentNotGranted` without preparing or sending a request when consent is false.
    public func record(_ event: PromotionEvent, consent: Bool) async -> Result<Void, PromotionMetricsError> {
        guard consent else { return .failure(.consentNotGranted) }

        let body: Data
        do { body = try Self.requestBody(event: event, environment: environment) }
        catch let error as PromotionMetricsError { return .failure(error) }
        catch { return .failure(.transport) }

        var request = URLRequest(url: endpoint.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 5)
        request.httpMethod = "POST"
        request.httpShouldHandleCookies = false
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        request.setValue("MoPromo/0.4", forHTTPHeaderField: "User-Agent")

        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 5
        configuration.timeoutIntervalForResource = 5
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        return await Self.send(request, using: session)
    }

    static let maximumBodyBytes = 2_048
    static let maximumResponseBytes = 1_024

    static func requestBody(event: PromotionEvent, environment: PromotionMetricsEnvironment) throws -> Data {
        let body = try JSONEncoder().encode(Payload(event: event, environment: environment))
        guard body.count <= maximumBodyBytes else { throw PromotionMetricsError.bodyTooLarge }
        return body
    }

    /// Internal transport seam keeps response handling testable without widening the public API.
    static func send(_ request: URLRequest, using session: URLSession) async -> Result<Void, PromotionMetricsError> {
        do {
            let (bytes, response) = try await session.bytes(for: request, delegate: RejectRedirects())
            guard let http = response as? HTTPURLResponse, http.url == request.url else {
                bytes.task.cancel()
                return .failure(.invalidResponse)
            }
            if (300...399).contains(http.statusCode) {
                bytes.task.cancel()
                return .failure(.redirectRejected)
            }
            guard http.statusCode == 202 else {
                bytes.task.cancel()
                return .failure(.httpStatus(http.statusCode))
            }
            guard http.mimeType?.lowercased() == "application/json" else {
                bytes.task.cancel()
                return .failure(.malformedResponse)
            }
            guard http.expectedContentLength <= Int64(maximumResponseBytes) else {
                bytes.task.cancel()
                return .failure(.responseTooLarge)
            }
            var body = Data()
            if http.expectedContentLength > 0 { body.reserveCapacity(Int(http.expectedContentLength)) }
            for try await byte in bytes {
                guard body.count < maximumResponseBytes else {
                    bytes.task.cancel()
                    return .failure(.responseTooLarge)
                }
                body.append(byte)
            }
            return validateResponse(statusCode: http.statusCode, contentType: http.mimeType, body: body)
        } catch {
            return .failure(.transport)
        }
    }

    static func validateResponse(statusCode: Int, contentType: String?, body: Data) -> Result<Void, PromotionMetricsError> {
        guard statusCode == 202 else { return .failure(.httpStatus(statusCode)) }
        guard body.count <= maximumResponseBytes else { return .failure(.responseTooLarge) }
        guard contentType?.lowercased() == "application/json",
              let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              Set(object.keys) == ["accepted"],
              let receipt = try? JSONDecoder().decode(CollectorReceipt.self, from: body) else {
            return .failure(.malformedResponse)
        }
        return receipt.accepted ? .success(()) : .failure(.notAccepted)
    }

    private struct Payload: Encodable {
        let schemaVersion = 1
        let name: PromotionEvent.Name
        let result: PromotionEvent.Result
        let campaign: String
        let revision: String
        let host: String
        let target: String
        let placement: PromotionEvent.Placement
        let environment: PromotionMetricsEnvironment

        private enum CodingKeys: String, CodingKey {
            case schemaVersion, name, result, campaign, revision, host, target, placement, environment
        }

        init(event: PromotionEvent, environment: PromotionMetricsEnvironment) {
            name = event.name
            result = event.result
            campaign = event.campaign.rawValue
            revision = event.revision.rawValue
            host = event.host.rawValue
            target = event.target.rawValue
            placement = event.placement
            self.environment = environment
        }
    }

    private struct CollectorReceipt: Decodable {
        let accepted: Bool
    }

    private final class RejectRedirects: NSObject, URLSessionTaskDelegate, Sendable {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? {
            nil
        }
    }
}
#endif
