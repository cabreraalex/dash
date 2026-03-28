import Foundation

final class Poller: Sendable {
    private let action: @Sendable () async -> Void
    private let interval: TimeInterval
    private let task: Lock<Task<Void, Never>?>

    init(interval: TimeInterval = 60, action: @Sendable @escaping () async -> Void) {
        self.interval = interval
        self.action = action
        self.task = Lock(nil)
    }

    func start() {
        stop()
        let action = self.action
        let interval = self.interval
        task.withLock { $0 = Task {
            await action()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                if Task.isCancelled { break }
                await action()
            }
        }}
    }

    func stop() {
        task.withLock {
            $0?.cancel()
            $0 = nil
        }
    }
}

/// A simple lock wrapper for thread-safe access to a mutable value.
private final class Lock<Value>: @unchecked Sendable {
    private var value: Value
    private let lock = NSLock()

    init(_ value: Value) {
        self.value = value
    }

    func withLock<T>(_ body: (inout Value) -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body(&value)
    }
}
