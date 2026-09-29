import Foundation
import XCTest
@testable import Varioqub
@testable import VarioqubNetwork

final class BuilderNetworkTests: XCTestCase {

    private let queue = DispatchQueue(label: "BuilderNetworkTests")

    func testDefaultOptionCreatesVarioqubDefaultSession() throws {
        let session = try makeSession(from: VarioqubConfig())

        XCTAssertNil(session.delegate)
        XCTAssertEqual(session.configuration.timeoutIntervalForRequest, 10)
        XCTAssertEqual(session.configuration.timeoutIntervalForResource, 15)
        XCTAssertTrue(session.delegateQueue.underlyingQueue === queue)
    }

    func testURLSessionOptionUsesProvidedConfigAndDelegate() throws {
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 42

        var delegate: SessionDelegate? = SessionDelegate()
        weak var weakDelegate = delegate

        let config = VarioqubConfig().withURLNetworkSession(config: sessionConfig, delegate: delegate)
        delegate = nil

        XCTAssertNotNil(weakDelegate)

        let session = try makeSession(from: config)

        XCTAssertNotNil(weakDelegate)
        XCTAssertTrue(session.delegate === weakDelegate)
        XCTAssertTrue(session.delegateQueue.underlyingQueue === queue)
        XCTAssertEqual(session.configuration.timeoutIntervalForRequest, 42)

        let fallbackSession = try makeSession(
            from: VarioqubConfig().withURLNetworkSession(config: nil, delegate: nil)
        )

        XCTAssertNil(fallbackSession.delegate)
        XCTAssertEqual(fallbackSession.configuration.timeoutIntervalForRequest, 10)
    }

    func testChallengeHandlerIsForwardedToSession() throws {
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 42

        let challenge = makeChallenge()
        let credential = URLCredential(user: "user", password: "password", persistence: .none)
        var handledChallenge: URLAuthenticationChallenge?

        let config = VarioqubConfig()
            .withURLAuthChallengeHandler(config: sessionConfig) { challenge, completion in
                handledChallenge = challenge
                completion(.useCredential, credential)
            }

        let session = try makeSession(from: config)
        let delegate = try XCTUnwrap(session.delegate)

        var disposition: URLSession.AuthChallengeDisposition?
        var receivedCredential: URLCredential?
        delegate.urlSession?(session, didReceive: challenge) {
            disposition = $0
            receivedCredential = $1
        }

        XCTAssertTrue(handledChallenge === challenge)
        XCTAssertEqual(disposition, .useCredential)
        XCTAssertTrue(receivedCredential === credential)
        XCTAssertEqual(session.configuration.timeoutIntervalForRequest, 42)
    }

    func testChallengeHandlerDelegateIsRetainedByConfig() throws {
        let config = VarioqubConfig().withURLAuthChallengeHandler { _, completion in
            completion(.performDefaultHandling, nil)
        }

        guard case .customURLSession(let sessionConfig, let delegate) = config.networkOption else {
            return XCTFail("expected customURLSession option, got \(config.networkOption)")
        }

        XCTAssertNil(sessionConfig)

        let challengeDelegate = try XCTUnwrap(delegate)
        XCTAssertTrue(challengeDelegate is URLAuthChallengeSessionDelegate)
        XCTAssertTrue(try makeSession(from: config).delegate === challengeDelegate)
    }

    func testCustomCreatorIsUsedAsIs() {
        let creator = SimpleNetworkRequestCreatorMock()
        var config = VarioqubConfig()
        config.networkOption = .custom(creator)

        XCTAssertTrue((makeNetworkClient(from: config) as AnyObject) === creator)
    }

    func testWithURLNetworkSessionDoesNotMutateReceiver() {
        let delegate = SessionDelegate()
        let config = VarioqubConfig()
        let newConfig = config.withURLNetworkSession(config: nil, delegate: delegate)

        guard case .default = config.networkOption else {
            return XCTFail("expected receiver to keep the default option")
        }
        guard case .customURLSession(let sessionConfig, let newDelegate) = newConfig.networkOption else {
            return XCTFail("expected customURLSession option, got \(newConfig.networkOption)")
        }

        XCTAssertNil(sessionConfig)
        XCTAssertTrue(newDelegate === delegate)
    }

    private func makeChallenge() -> URLAuthenticationChallenge {
        let protectionSpace = URLProtectionSpace(
            host: "varioqub.test",
            port: 443,
            protocol: NSURLProtectionSpaceHTTPS,
            realm: nil,
            authenticationMethod: NSURLAuthenticationMethodServerTrust
        )

        return URLAuthenticationChallenge(
            protectionSpace: protectionSpace,
            proposedCredential: nil,
            previousFailureCount: 0,
            failureResponse: nil,
            error: nil,
            sender: ChallengeSender()
        )
    }

    private func makeSession(from config: VarioqubConfig) throws -> URLSession {
        let creator = try XCTUnwrap(makeNetworkClient(from: config) as? USNetworkRequestCreator)
        return creator.impl.session
    }

    private func makeNetworkClient(from config: VarioqubConfig) -> NetworkRequestCreator {
        var config = config
        config.varioqubQueue = queue

        let builder = Builder(
            clientId: "client",
            config: config,
            idProvider: nil,
            reporter: nil,
            needMigration: false
        )

        return builder.createNetworkClient()
    }
}

private final class ChallengeSender: NSObject, URLAuthenticationChallengeSender {

    func use(_ credential: URLCredential, for challenge: URLAuthenticationChallenge) { }

    func continueWithoutCredential(for challenge: URLAuthenticationChallenge) { }

    func cancel(_ challenge: URLAuthenticationChallenge) { }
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
