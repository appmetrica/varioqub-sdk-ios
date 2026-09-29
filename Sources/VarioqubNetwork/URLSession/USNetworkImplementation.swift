import Foundation

// sourcery: AutoMockable
protocol USDataTaskCreator: AnyObject {
    func createDataTask(request: URLRequest, for task: USNetworkTaskRequest) -> URLSessionDataTask
}

final class USNetworkImplementation {

    let session: URLSession
    private let storage: USNetworkTaskStorage
    
    private var delegate: URLSessionDelegate?

    init(
        config: URLSessionConfiguration,
        storage: USNetworkTaskStorage,
        operationQueue: OperationQueue,
        delegate: URLSessionDelegate?
    ) {
        self.storage = storage
        self.session = URLSession(configuration: config, delegate: delegate, delegateQueue: operationQueue)
        self.delegate = delegate
    }

}

extension USNetworkImplementation: USDataTaskCreator {

    func createDataTask(request: URLRequest, for task: USNetworkTaskRequest) -> URLSessionDataTask {
        session.dataTask(with: request) { [weak task] data, response, error in
            networkLogger.debug("received answer: \(response?.debugDescription ?? "")")
            networkLogger.debug("received error: \(error.debugDescription)")

            task?.handleAnswer(data: data, response: response, error: error)
        }
    }

}
