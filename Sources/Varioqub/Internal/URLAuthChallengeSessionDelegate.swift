import Foundation

final class URLAuthChallengeSessionDelegate: NSObject, URLSessionDelegate {

    private let handler: VarioqubURLAuthChallengeHandler

    init(handler: @escaping VarioqubURLAuthChallengeHandler) {
        self.handler = handler

        super.init()
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping VarioqubURLAuthChallengeCompletion
    ) {
        handler(challenge, completionHandler)
    }

}
