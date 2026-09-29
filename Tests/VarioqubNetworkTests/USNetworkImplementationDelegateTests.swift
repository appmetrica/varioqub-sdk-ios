import Foundation
import XCTest
@testable import VarioqubNetwork

final class USNetworkImplementationDelegateTests: XCTestCase {

    func testSessionUsesProvidedDelegate() {
        let queue = DispatchQueue(label: "USNetworkImplementationDelegateTests.delegate")
        var delegate: SessionDelegate? = SessionDelegate()
        weak var weakDelegate = delegate

        let creator = USNetworkRequestCreator(
            config: .ephemeral,
            queue: queue,
            delegate: delegate
        )
        delegate = nil

        XCTAssertNotNil(weakDelegate)
        XCTAssertTrue(creator.impl.session.delegate === weakDelegate)
        XCTAssertTrue(creator.impl.session.delegateQueue.underlyingQueue === queue)
    }

    func testSessionWithoutDelegateKeepsPassedConfiguration() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 42

        let creator = USNetworkRequestCreator(
            config: config,
            queue: DispatchQueue(label: "USNetworkImplementationDelegateTests.noDelegate")
        )

        XCTAssertNil(creator.impl.session.delegate)
        XCTAssertEqual(creator.impl.session.configuration.timeoutIntervalForRequest, 42)
    }
}

private final class SessionDelegate: NSObject, URLSessionDelegate {

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        completionHandler(.performDefaultHandling, nil)
    }
}
