import AVFoundation
import UIKit

/// Synthesises rich WAV audio in-memory — chords, different waveforms, no audio assets.
@MainActor
final class SoundManager: ObservableObject {

    static let shared = SoundManager()

    // MARK: - Haptics

    func hapticLight() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func hapticMedium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func hapticHeavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    func hapticSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func hapticWarning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    func hapticError() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    /// Rapid heavy haptic burst — two waves of heavy impacts
    func hapticBurst() {
        Task {
            let impact = UIImpactFeedbackGenerator(style: .heavy)
            impact.prepare()
            for _ in 0..<8 {
                impact.impactOccurred()
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
            for _ in 0..<6 {
                impact.impactOccurred()
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    @Published var isMuted = false

    private var activePlayers: [AVAudioPlayer] = []

    private enum WaveType {
        case sine      // clean, warm
        case sawtooth  // brassy, rich (air horn)
        case square    // retro, buzzy
    }

    init() {
        try? AVAudioSession.sharedInstance().setCategory(
            .ambient, mode: .default, options: [.mixWithOthers]
        )
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    // MARK: - Party Sound Effects

    /// Triumphant major-chord stab (C-E-G-C)
    func correct() {
        chord([(523.25, 0.35), (659.25, 0.3), (783.99, 0.3), (1046.5, 0.25)],
              dur: 0.35, vol: 0.65)
    }

    /// Buzzy dissonant wrong-answer buzzer
    func wrong() {
        chord([(185, 0.5), (196, 0.5), (370, 0.2)], dur: 0.38, vol: 0.50, wave: .square)
    }

    /// Descending "glug glug" drinking sound
    func drink() {
        seq([(698.46, 0.05), (587.33, 0.05), (493.88, 0.05), (392, 0.05), (329.63, 0.16)],
            gap: 0.07, vol: 0.50)
    }

    /// Quick satisfying vote pop
    func vote() {
        chord([(880, 0.55), (1108.73, 0.45)], dur: 0.09, vol: 0.38)
    }

    /// Crisp tap tick
    func tap() {
        tone(freq: 1318.51, dur: 0.03, vol: 0.28)
    }

    /// Countdown beep — final beep is a chord
    func countdownBeep(isFinal: Bool = false) {
        if isFinal {
            chord([(1046.5, 0.55), (1318.51, 0.45)], dur: 0.18, vol: 0.38)
        } else {
            tone(freq: 523.25, dur: 0.08, vol: 0.30)
        }
    }

    /// EPIC AIR HORN + ascending fanfare — the Booze Moose arrival
    func boozeMoose() {
        // Air horn: detuned sawtooth chord, thick and brassy (~1.2s)
        chord([(349.23, 0.35), (355, 0.35), (698.46, 0.2), (1047, 0.1)],
              dur: 1.2, vol: 0.82, wave: .sawtooth)
        // Ascending victory fanfare after the horn
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { [weak self] in
            self?.seq([
                (523.25, 0.07), (659.25, 0.07), (783.99, 0.07),
                (1046.5, 0.07), (1318.51, 0.07), (1567.98, 0.40)
            ], gap: 0.09, vol: 0.72)
        }
    }

    /// Celebratory 3-chord fanfare for scoreboard / rule card
    func partyFanfare() {
        // C major → D major → E major (ascending chord progression)
        chord([(523.25, 0.35), (659.25, 0.35), (783.99, 0.3)], dur: 0.12, vol: 0.52)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
            self?.chord([(587.33, 0.35), (739.99, 0.35), (880, 0.3)], dur: 0.12, vol: 0.55)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
            self?.chord([(659.25, 0.3), (783.99, 0.3), (987.77, 0.25), (1318.51, 0.2)],
                        dur: 0.35, vol: 0.60)
        }
    }

    /// Soft bell-like ready chime
    func readyChime() {
        chord([(1046.5, 0.5), (1318.51, 0.5)], dur: 0.15, vol: 0.38)
    }

    /// Mini-game start — ascending chord stabs
    func miniGameStart() {
        chord([(440, 0.5), (554.37, 0.5)], dur: 0.10, vol: 0.50)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
            self?.chord([(587.33, 0.5), (739.99, 0.5)], dur: 0.10, vol: 0.55)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
            self?.chord([(783.99, 0.4), (987.77, 0.35), (1174.66, 0.25)],
                        dur: 0.28, vol: 0.60)
        }
    }

    /// Sharp GO signal for reaction test
    func reactionGo() {
        chord([(783.99, 0.4), (987.77, 0.3), (1318.51, 0.35)], dur: 0.30, vol: 0.60)
    }

    /// Swoosh for phase transitions — rapid frequency sweep
    func whoosh() {
        seq([(200, 0.02), (350, 0.02), (550, 0.02), (800, 0.02), (1100, 0.04)],
            gap: 0.025, vol: 0.25)
    }

    /// Grand chord-progression finale
    func gameOver() {
        chord([(261.63, 0.3), (329.63, 0.3), (392, 0.3)], dur: 0.20, vol: 0.52)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { [weak self] in
            self?.chord([(293.66, 0.3), (369.99, 0.3), (440, 0.3)], dur: 0.20, vol: 0.55)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) { [weak self] in
            self?.chord([(329.63, 0.25), (415.30, 0.25), (523.25, 0.25), (659.25, 0.2)],
                        dur: 0.20, vol: 0.58)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) { [weak self] in
            self?.chord([(523.25, 0.3), (659.25, 0.3), (783.99, 0.25), (1046.5, 0.2)],
                        dur: 0.70, vol: 0.65)
        }
    }

    // MARK: - Playback engine

    private func tone(freq: Float, dur: Double, vol: Float) {
        guard !isMuted else { return }
        let wav = buildChordWAV(notes: [(freq, 1.0)], dur: dur, vol: vol, wave: .sine)
        play(wav, dur: dur)
    }

    private func seq(_ notes: [(Float, Double)], gap: Double, vol: Float) {
        guard !isMuted else { return }
        var delay = 0.0
        for (freq, dur) in notes {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.tone(freq: freq, dur: dur, vol: vol)
            }
            delay += gap
        }
    }

    private func chord(_ notes: [(Float, Float)], dur: Double, vol: Float, wave: WaveType = .sine) {
        guard !isMuted else { return }
        let mapped = notes.map { (freq: $0.0, amp: $0.1) }
        let wav = buildChordWAV(notes: mapped, dur: dur, vol: vol, wave: wave)
        play(wav, dur: dur)
    }

    private func play(_ data: Data, dur: Double) {
        guard let player = try? AVAudioPlayer(data: data) else { return }
        player.prepareToPlay()
        player.play()
        activePlayers.append(player)
        DispatchQueue.main.asyncAfter(deadline: .now() + dur + 0.3) { [weak self] in
            self?.activePlayers.removeAll { !$0.isPlaying }
        }
    }

    // MARK: - WAV Synthesis

    /// Builds a mono 16-bit PCM WAV mixing multiple frequencies with selectable waveform.
    private func buildChordWAV(notes: [(freq: Float, amp: Float)], dur: Double, vol: Float, wave: WaveType) -> Data {
        let sr = 44100
        let n  = Int(Double(sr) * dur)

        var wav = Data()
        func le<T: FixedWidthInteger>(_ v: T) {
            withUnsafeBytes(of: v.littleEndian) { wav.append(contentsOf: $0) }
        }

        wav.append(contentsOf: "RIFF".utf8); le(UInt32(36 + n * 2))
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8); le(UInt32(16))
        le(UInt16(1)); le(UInt16(1)); le(UInt32(sr))
        le(UInt32(sr * 2)); le(UInt16(2)); le(UInt16(16))
        wav.append(contentsOf: "data".utf8); le(UInt32(n * 2))

        let fDur    = Float(dur)
        let attack  = Float(0.008)
        let release = min(Float(0.12), fDur * 0.25)

        for i in 0..<n {
            let t   = Float(i) / Float(sr)
            let env: Float
            if      t < attack          { env = t / attack }
            else if t > fDur - release  { env = max(0, (fDur - t) / release) }
            else                        { env = 1.0 }

            var s: Float = 0
            for (freq, amp) in notes {
                let phase = 2 * Float.pi * freq * t
                switch wave {
                case .sine:
                    s += (sin(phase) * 0.70
                        + sin(phase * 2) * 0.18
                        + sin(phase * 3) * 0.08
                        + sin(phase * 4) * 0.04) * amp
                case .sawtooth:
                    var saw: Float = 0
                    for h in 1...10 {
                        saw += sin(phase * Float(h)) / Float(h)
                    }
                    s += saw * (2.0 / Float.pi) * amp
                case .square:
                    var sq: Float = 0
                    for h in stride(from: 1, through: 9, by: 2) {
                        sq += sin(phase * Float(h)) / Float(h)
                    }
                    s += sq * (4.0 / Float.pi) * 0.45 * amp
                }
            }

            s *= vol * env
            let clamped = max(-1.0, min(1.0, s))
            let sample = Int16(clamped * Float(Int16.max - 1))
            withUnsafeBytes(of: sample.littleEndian) { wav.append(contentsOf: $0) }
        }
        return wav
    }
}
