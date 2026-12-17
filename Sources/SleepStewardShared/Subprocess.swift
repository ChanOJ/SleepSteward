import Foundation

/// Runs `pmset` and the like on the daemon's main queue: a command that hangs (powerd stuck
/// during a sleep transition) must not freeze the XPC server, the signals and the timers that
/// release `disablesleep`.
public enum Subprocess {
    /// Longest a command may take: `pmset` answers in milliseconds.
    public static let defaultTimeout: TimeInterval = 10

    /// - Returns: the exit status and the output; -1 when the program cannot start, and a
    ///   non-zero status (the signal) when it was killed after `timeout`.
    @discardableResult
    public static func run(_ path: String, _ arguments: [String],
                           timeout: TimeInterval = defaultTimeout,
                           started: (Int32) -> Void = { _ in }) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            return (-1, "\(error)")
        }
        let pid = process.processIdentifier
        started(pid)
        // Killing the process closes the pipe, which ends the read below.
        // The caller logs the non-zero status (SIGKILL: 9).
        let watchdog = DispatchWorkItem { kill(pid, SIGKILL) }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: watchdog)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        watchdog.cancel()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    /// Whether a change that `pmset` accepted shows when read back (macOS can lag, seen
    /// 2026-11-26). A refused change (`status` not 0) is not read back: nothing will show.
    public static func confirmed(status: Int32, attempts: Int, pause: () -> Void,
                                 _ applied: () -> Bool) -> Bool {
        guard status == 0 else { return false }
        for _ in 0..<attempts {
            if applied() { return true }
            pause()
        }
        return false
    }
}
