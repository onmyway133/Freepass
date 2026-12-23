//
//  CommandRunner.swift
//  freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Darwin
import Foundation

nonisolated(unsafe) private var childPID: pid_t = 0
nonisolated(unsafe) private var childOwnsGroup = false
nonisolated(unsafe) private var receivedSignal: Int32 = 0

struct CommandRunner {
    enum Mode {
        case stream
        case capture(timeout: TimeInterval)
    }

    struct Outcome {
        var status: Int32
        var output = ""
        var errorOutput = ""
        var timedOut = false
    }

    struct LaunchFailure: Error, CustomStringConvertible {
        let command: String
        let code: Int32
        var description: String { "could not run \(command): \(String(cString: strerror(code)))" }
    }

    private struct Channel {
        let fd: Int32
        let target: Int32
        var masker: SecretMasker
        var captured: [UInt8] = []
        var wasTrimmed = false
        var isOpen = true
    }

    static let captureLimit = 64 * 1024

    let command: [String]
    let secrets: [String: String]
    var directory: String?

    func run(_ mode: Mode) throws -> Outcome {
        var deadline: Date?
        var capturing = false
        if case .capture(let timeout) = mode {
            capturing = true
            deadline = Date(timeIntervalSinceNow: timeout)
        }

        let standardOutput = try makePipe()
        let standardError = try makePipe()
        defer {
            close(standardOutput.read)
            close(standardError.read)
        }

        installHandlers(capturing: capturing)
        defer { removeHandlers() }
        let pid: pid_t
        do {
            pid = try spawn(output: standardOutput.write, error: standardError.write, capturing: capturing)
        } catch {
            close(standardOutput.write)
            close(standardError.write)
            throw error
        }
        childOwnsGroup = capturing
        childPID = pid
        if receivedSignal != 0 { signalChild(receivedSignal) }
        close(standardOutput.write)
        close(standardError.write)

        let masker = SecretMasker(secrets: Array(secrets.values))
        var channels = [
            Channel(fd: standardOutput.read, target: STDOUT_FILENO, masker: masker),
            Channel(fd: standardError.read, target: STDERR_FILENO, masker: masker),
        ]
        var status: Int32?
        var timedOut = false
        var killDate: Date?

        while true {
            if status == nil { status = reap(pid, options: WNOHANG) }
            if channels.allSatisfy({ !$0.isOpen }), status != nil { break }
            if let deadline, !timedOut, Date() > deadline {
                timedOut = true
                killDate = Date(timeIntervalSinceNow: 2)
                kill(-pid, SIGTERM)
            }
            if let date = killDate, Date() > date {
                kill(-pid, SIGKILL)
                killDate = nil
            }

            var descriptors = channels.map { pollfd(fd: $0.isOpen ? $0.fd : -1, events: Int16(POLLIN), revents: 0) }
            let wait: Int32 = status != nil ? 300 : (capturing ? 100 : 1000)
            let ready = poll(&descriptors, nfds_t(descriptors.count), wait)
            if ready == 0, status != nil { break }
            guard ready > 0 else { continue }
            for index in channels.indices where descriptors[index].revents != 0 {
                readAvailable(&channels[index], capturing: capturing)
            }
        }

        for index in channels.indices {
            deliver(channels[index].masker.finish(), to: &channels[index], capturing: capturing)
        }
        return Outcome(
            status: status ?? 1,
            output: text(channels[0]),
            errorOutput: text(channels[1]),
            timedOut: timedOut
        )
    }

    private func makePipe() throws -> (read: Int32, write: Int32) {
        var fds: [Int32] = [0, 0]
        guard pipe(&fds) == 0 else { throw LaunchFailure(command: command[0], code: errno) }
        for fd in fds { _ = fcntl(fd, F_SETFD, FD_CLOEXEC) }
        return (fds[0], fds[1])
    }

    private func spawn(output: Int32, error: Int32, capturing: Bool) throws -> pid_t {
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        posix_spawn_file_actions_adddup2(&actions, output, STDOUT_FILENO)
        posix_spawn_file_actions_adddup2(&actions, error, STDERR_FILENO)
        if capturing { posix_spawn_file_actions_addopen(&actions, STDIN_FILENO, "/dev/null", O_RDONLY, 0) }
        if let directory { posix_spawn_file_actions_addchdir(&actions, directory) }

        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        if capturing {
            posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETPGROUP))
            posix_spawnattr_setpgroup(&attributes, 0)
        }

        let environment = ProcessInfo.processInfo.environment.merging(secrets) { _, secret in secret }
        var arguments = command.map { strdup($0) } + [nil]
        var variables = environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer {
            for pointer in arguments + variables { free(pointer) }
        }
        var pid: pid_t = 0
        let result = posix_spawnp(&pid, command[0], &actions, &attributes, &arguments, &variables)
        guard result == 0 else { throw LaunchFailure(command: command[0], code: result) }
        return pid
    }

    private func reap(_ pid: pid_t, options: Int32) -> Int32? {
        var raw: Int32 = 0
        guard waitpid(pid, &raw, options) == pid else { return nil }
        childPID = 0
        let signal = raw & 0x7F
        return signal == 0 ? (raw >> 8) & 0xFF : 128 + signal
    }

    private func readAvailable(_ channel: inout Channel, capturing: Bool) {
        var buffer = [UInt8](repeating: 0, count: 16 * 1024)
        let count = read(channel.fd, &buffer, buffer.count)
        if count > 0 {
            deliver(channel.masker.mask(buffer[..<count]), to: &channel, capturing: capturing)
        } else if count == 0 || (errno != EINTR && errno != EAGAIN) {
            channel.isOpen = false
        }
    }

    private func deliver(_ bytes: [UInt8], to channel: inout Channel, capturing: Bool) {
        if capturing {
            channel.captured += bytes
            if channel.captured.count > Self.captureLimit {
                channel.captured.removeFirst(channel.captured.count - Self.captureLimit)
                channel.wasTrimmed = true
            }
            return
        }
        var offset = 0
        while offset < bytes.count {
            let written = bytes.withUnsafeBytes { write(channel.target, $0.baseAddress! + offset, bytes.count - offset) }
            if written < 0, errno == EINTR { continue }
            guard written > 0 else { return }
            offset += written
        }
    }

    private func text(_ channel: Channel) -> String {
        let text = String(decoding: channel.captured, as: UTF8.self)
        return channel.wasTrimmed ? "[earlier output removed]\n" + text : text
    }

    private func installHandlers(capturing: Bool) {
        receivedSignal = 0
        let terminalSignalsChild = !capturing && [STDIN_FILENO, STDOUT_FILENO, STDERR_FILENO].contains { isatty($0) == 1 }
        for number in [SIGINT, SIGQUIT] {
            if terminalSignalsChild {
                signal(number, ignoreSignal)
            } else {
                signal(number, forwardSignal)
            }
        }
        signal(SIGTERM, forwardSignal)
        signal(SIGHUP, forwardSignal)
        signal(SIGCHLD, ignoreSignal)
    }

    private func removeHandlers() {
        childPID = 0
        for number in [SIGINT, SIGQUIT, SIGTERM, SIGHUP, SIGCHLD] { signal(number, SIG_DFL) }
        if childOwnsGroup, receivedSignal != 0 { raise(receivedSignal) }
    }
}

private func ignoreSignal(_ number: Int32) {}

private func forwardSignal(_ number: Int32) {
    receivedSignal = number
    signalChild(number)
}

private func signalChild(_ number: Int32) {
    guard childPID > 0 else { return }
    kill(childOwnsGroup ? -childPID : childPID, number)
}
