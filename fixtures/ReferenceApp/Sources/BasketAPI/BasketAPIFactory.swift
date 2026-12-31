import Core
import Foundation

public enum BasketAPIFactory {
    /// - Parameter report: Called with the technical reason whenever the loader throws `.unavailable`.
    public static func makeBasketLoader(
        baseURL: URL,
        session: URLSession,
        report: @escaping ErrorReport
    ) -> any BasketLoading {
        RemoteBasketLoader(baseURL: baseURL, send: { try await session.data(for: $0) }, report: report)
    }
}
