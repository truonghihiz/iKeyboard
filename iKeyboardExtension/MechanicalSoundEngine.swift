import AVFoundation
import Foundation

public enum MechanicalSoundKind {
    case letter
    case space
    case backspace
    case returnDing
}

/// Low-latency preloaded audio engine for mechanical typewriter feedback.
/// Uses AVAudioSession.Category.ambient so background music is never interrupted.
public final class MechanicalSoundEngine {
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var isPrepared = false
    private var clickCounter = 0

    private let clickNames = ["click_1", "click_2", "click_3"]

    public init() {}

    public func prepareIfNeeded(hasFullAccess: Bool) {
        guard hasFullAccess, !isPrepared else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, options: [.mixWithOthers])
            try session.setActive(true, options: [])
        } catch {
            return
        }

        let names = clickNames + ["space_clunk", "backspace_tick", "return_ding"]
        var referenceFormat: AVAudioFormat?

        for name in names {
            guard let url = Bundle(for: MechanicalSoundEngine.self).url(forResource: name, withExtension: "wav")
                ?? Bundle.main.url(forResource: name, withExtension: "wav") else {
                continue
            }
            if let file = try? AVAudioFile(forReading: url) {
                let format = file.processingFormat
                let frameCount = AVAudioFrameCount(file.length)
                if let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) {
                    try? file.read(into: buffer)
                    buffers[name] = buffer
                    if referenceFormat == nil {
                        referenceFormat = format
                    }
                }
            }
        }

        guard let format = referenceFormat else { return }

        // Create a 4-voice polyphonic pool so fast typing overlaps cleanly.
        players.removeAll()
        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            players.append(node)
        }

        engine.prepare()
        do {
            try engine.start()
            isPrepared = true
        } catch {
            isPrepared = false
        }
    }

    public func play(_ kind: MechanicalSoundKind, hasFullAccess: Bool, settings: SharedSettings = .shared) {
        guard hasFullAccess, settings.soundEnabled else { return }
        if !isPrepared {
            prepareIfNeeded(hasFullAccess: hasFullAccess)
        }
        guard isPrepared, !players.isEmpty else { return }

        if !engine.isRunning {
            try? engine.start()
        }

        let name: String
        switch kind {
        case .letter:
            name = clickNames[clickCounter % clickNames.count]
            clickCounter &+= 1
        case .space:
            name = "space_clunk"
        case .backspace:
            name = "backspace_tick"
        case .returnDing:
            name = settings.bellOnReturn ? "return_ding" : "space_clunk"
        }

        guard let buffer = buffers[name] else { return }
        let node = players[nextPlayerIndex % players.count]
        nextPlayerIndex &+= 1

        engine.mainMixerNode.outputVolume = settings.soundVolume
        if node.isPlaying {
            node.stop()
        }
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        node.play()
    }

    public func releaseMemory() {
        for node in players {
            node.stop()
            engine.detach(node)
        }
        players.removeAll()
        buffers.removeAll()
        if engine.isRunning {
            engine.stop()
        }
        isPrepared = false
    }
}
