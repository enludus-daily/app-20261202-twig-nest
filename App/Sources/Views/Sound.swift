import AVFoundation

/// 効果音（端末の中で作る。録音したファイルは持たない）。
/// 春の木の上：押す小枝のコツ、動かすチッ、回すキュ、小枝が乗るカコッ、葉や苔のさわっ、枝から落ちるヒュー、
/// 夜の風のゴォー、雨のざー、朝の小鳥のさえずり、ひなが生まれる歌、卵が転がり出る下がる音。
/// 消音スイッチに従い、ほかのアプリの音と混ぜる（.ambient）
@MainActor
final class SoundBox {
    static let shared = SoundBox()

    enum Cue: Hashable {
        case tap, tick, rotate, clack, rustle, lost, wind, rain, chirp, hatch, fail
    }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [Cue: AVAudioPCMBuffer] = [:]
    private var nextPlayer = 0
    private var prepared = false
    private let rate = 44_100.0
    private lazy var format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)

    /// 音量の段階：押す 0.3・置く 0.5・夜 0.5〜0.6・知らせ 0.7・お祝い 0.8
    private func volume(_ cue: Cue) -> Float {
        switch cue {
        case .tap, .tick, .rotate: 0.3
        case .clack, .rustle, .rain: 0.5
        case .wind, .lost: 0.6
        case .chirp, .fail: 0.7
        case .hatch: 0.8
        }
    }

    private func prepare() -> Bool {
        if prepared { return engine.isRunning || ((try? engine.start()) != nil) }
        guard let format else { return false }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for _ in 0..<8 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        prepared = true
        return (try? engine.start()) != nil
    }

    func play(_ cue: Cue, on: Bool) {
        guard on, prepare(), engine.isRunning else { return }
        let buffer: AVAudioPCMBuffer
        if let b = buffers[cue] {
            buffer = b
        } else {
            guard let b = make(cue) else { return }
            buffers[cue] = b
            buffer = b
        }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.stop()
        player.volume = volume(cue)
        player.scheduleBuffer(buffer, at: nil, options: [])
        player.play()
    }

    private struct Tone {
        var freq: Double
        var amp: Double
        var decay: Double
        var delay: Double = 0
        var glide: Double? = nil
    }

    private func make(_ cue: Cue) -> AVAudioPCMBuffer? {
        switch cue {
        case .tap:
            // 小枝のコツ
            return render(0.07, noise: 0.05, noiseDecay: 140, tones: [Tone(freq: 820, amp: 0.18, decay: 70)])
        case .tick:
            return render(0.05, noise: 0.02, noiseDecay: 200, tones: [Tone(freq: 1500, amp: 0.1, decay: 80)])
        case .rotate:
            // キュッ（上がる）
            return render(0.12, noise: 0, tones: [Tone(freq: 900, amp: 0.14, decay: 25, glide: 1300)])
        case .clack:
            // 小枝が乗るカコッ
            return render(0.18, noise: 0.1, noiseDecay: 60, tones: [Tone(freq: 420, amp: 0.25, decay: 30), Tone(freq: 640, amp: 0.15, decay: 35, delay: 0.04)])
        case .rustle:
            // 葉・苔のさわっ
            return render(0.25, noise: 0.18, noiseDecay: 16, tones: [])
        case .lost:
            // 枝から落ちるヒュー
            return render(0.45, noise: 0.04, noiseDecay: 8, tones: [Tone(freq: 900, amp: 0.16, decay: 4, glide: 240)])
        case .wind:
            // 風のゴォー
            return render(0.9, noise: 0.22, noiseDecay: 2.2, tones: [Tone(freq: 110, amp: 0.08, decay: 2, glide: 160)])
        case .rain:
            return render(1.4, noise: 0.14, noiseDecay: 1.4, tones: [])
        case .chirp:
            // 朝の小鳥（ピチュ・ピチュ）
            return render(0.6, noise: 0, tones: [Tone(freq: 2400, amp: 0.14, decay: 18, glide: 3200), Tone(freq: 2600, amp: 0.14, decay: 18, delay: 0.18, glide: 3400)])
        case .hatch:
            let notes = [1047.0, 1319.0, 1568.0, 2093.0, 1760.0, 2093.0]
            return render(1.5, noise: 0, tones: notes.enumerated().map { i, f in Tone(freq: f, amp: 0.15, decay: 4, delay: Double(i) * 0.11) })
        case .fail:
            let notes = [523.0, 466.0, 392.0]
            return render(1.2, noise: 0, tones: notes.enumerated().map { i, f in Tone(freq: f, amp: 0.17, decay: 3, delay: Double(i) * 0.2) })
        }
    }

    private func render(_ seconds: Double, noise: Double, noiseDecay: Double = 60, tones: [Tone]) -> AVAudioPCMBuffer? {
        guard let format else { return nil }
        let frames = AVAudioFrameCount(seconds * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames), let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        var rng = SeededRandom(seed: 27)
        var phases = Array(repeating: 0.0, count: tones.count)
        for i in 0..<Int(frames) {
            let t = Double(i) / rate
            var v = 0.0
            for (k, p) in tones.enumerated() where t >= p.delay {
                let local = t - p.delay
                var f = p.freq
                if let to = p.glide {
                    let x = min(1, local / max(0.01, seconds - p.delay))
                    f = p.freq + (to - p.freq) * x
                }
                phases[k] += 2 * .pi * f / rate
                let attack = min(1, local / 0.003)
                v += sin(phases[k]) * p.amp * exp(-local * p.decay) * attack
            }
            if noise > 0 {
                v += ((Double(rng.next() >> 11) / Double(1 << 53)) * 2 - 1) * noise * exp(-t * noiseDecay)
            }
            let tail = min(1, (seconds - t) / 0.01)
            data[i] = Float(max(-1, min(1, v * tail)))
        }
        return buffer
    }
}
