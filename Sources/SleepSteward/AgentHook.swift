#if !APPSTORE
// Full edition only.
import Foundation
import SleepStewardShared

/// Runs as an AI agent hook (`SleepSteward --agent-hook claude`): reads the event the agent writes
/// on standard input, adds the agent's process ID, sends it to the daemon and exits. Prints only
/// what the agent expects (nothing for Claude Code, which adds a UserPromptSubmit hook's output
/// to the conversation) and always exits 0 within about 2 s for each of reading its input (an agent
/// that leaves standard input open is not waited for) and the daemon, so that a missing daemon
/// never slows down or breaks the agent.
enum AgentHook {
    static let timeout: TimeInterval = 2

    /// Standard input up to its end, or nil when the agent leaves it open for longer than `timeout`.
    private static func readInput(timeout: TimeInterval) -> Data? {
        final class Box: @unchecked Sendable { var data = Data() }
        let box = Box()
        let done = DispatchSemaphore(value: 0)
        Thread.detachNewThread {
            box.data = FileHandle.standardInput.readDataToEndOfFile()
            done.signal()
        }
        guard done.wait(timeout: .now() + timeout) == .success else { return nil }
        return box.data.prefix(1_000_000)
    }

    static func run(agent: AgentKind, event: String?) {
        // First of all: some agents expect an answer, whatever happens next (it does not depend on
        // the input).
        if let reply = AgentHookMessage.hookReply(agent: agent, event: event) {
            FileHandle.standardOutput.write(Data(reply.utf8))
        }
        guard let input = readInput(timeout: timeout) else { return }
        guard var message = AgentHookMessage.fromHookInput(Data(input), agent: agent, event: event) else { return }
        if let process = ProcessTable.agentAncestor(of: getppid(), kind: agent) {
            message.agentPID = process.pid
            message.agentStartMicros = process.startMicros
        }
        guard let payload = try? JSONEncoder().encode(message) else { return }

        let connection = NSXPCConnection(machServiceName: SleepStewardID.machServiceName, options: .privileged)
        connection.remoteObjectInterface = .sleepStewardDaemon()
        connection.resume()
        let done = DispatchSemaphore(value: 0)
        let proxy = connection.remoteObjectProxyWithErrorHandler { _ in done.signal() } as? SleepStewardDaemonXPC
        proxy?.agentEvent(payload) { _ in done.signal() }
        _ = done.wait(timeout: .now() + timeout)
        connection.invalidate()
    }
}
#endif
