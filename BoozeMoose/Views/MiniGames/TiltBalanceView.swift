import SwiftUI
import CoreMotion

struct TiltBalanceView: View {
    @EnvironmentObject var gameVM: GameViewModel

    @State private var ballPos: CGPoint = CGPoint(x: 60, y: 40)
    @State private var velX: CGFloat = 0
    @State private var velY: CGFloat = 0
    @State private var countdownLeft = 3
    @State private var countdownStarted = false
    @State private var isPlaying = false
    @State private var startTime: Date? = nil
    @State private var progress: CGFloat = 0
    @State private var eliminated = false
    @State private var finished = false
    @State private var finishTime: Double = 0
    @State private var submitted = false
    @State private var fallbackTimer: Timer? = nil

    private let motionMgr = CMMotionManager()
    private let trackW: CGFloat = 58
    private let ballR: CGFloat = 13
    private let canvasW: CGFloat = 300
    private let canvasH: CGFloat = 500

    // Serpentine track waypoints (in canvas coordinate space)
    private let waypoints: [CGPoint] = [
        CGPoint(x: 60,  y: 40),
        CGPoint(x: 240, y: 40),
        CGPoint(x: 240, y: 155),
        CGPoint(x: 60,  y: 155),
        CGPoint(x: 60,  y: 270),
        CGPoint(x: 240, y: 270),
        CGPoint(x: 240, y: 385),
        CGPoint(x: 150, y: 460),
    ]

    var body: some View {
        VStack(spacing: 16) {
            if countdownLeft > 0 {
                VStack(spacing: 12) {
                    Text("\(countdownLeft)")
                        .font(.system(size: 86, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                    Text("Hold steady")
                        .font(.headline)
                        .foregroundColor(.cyan.opacity(0.85))
                }
                .onAppear { startCountdown() }
            } else {
                HStack(spacing: 8) {
                    Text("Progress")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                    ProgressView(value: progress)
                        .tint(.cyan)
                        .frame(maxWidth: 180)
                    Text("\(Int(progress * 100))%")
                        .font(.caption.bold())
                        .foregroundColor(.cyan)
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
                .padding(.horizontal, 20)

                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.black.opacity(0.24))

                    trackShape
                        .stroke(Color.white.opacity(0.12), lineWidth: trackW + 6)
                    trackShape
                        .stroke(Color.cyan.opacity(0.42), lineWidth: trackW)
                    trackShape
                        .stroke(Color.white.opacity(0.08), lineWidth: 2)

                    // Start marker
                    Circle()
                        .fill(Color.green)
                        .frame(width: 18, height: 18)
                        .position(waypoints[0])

                    // Goal marker
                    ZStack {
                        Circle()
                            .fill(Color.yellow.opacity(0.25))
                            .frame(width: 36, height: 36)
                        Image(systemName: "flag.checkered")
                            .font(.title3)
                            .foregroundColor(.yellow)
                    }
                    .position(waypoints[waypoints.count - 1])

                    // Ball
                    if !eliminated && !finished {
                        Circle()
                            .fill(
                                RadialGradient(colors: [.cyan, .blue.opacity(0.8)],
                                               center: .center,
                                               startRadius: 0, endRadius: ballR)
                            )
                            .frame(width: ballR * 2, height: ballR * 2)
                            .shadow(color: .cyan.opacity(0.9), radius: 8)
                            .position(ballPos)
                    }

                    if eliminated {
                        VStack(spacing: 8) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 44))
                                .foregroundColor(.red)
                            Text("Fell off!")
                                .font(.headline.bold())
                                .foregroundColor(.red)
                            Text("\(Int(progress * 100))% complete")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.7))
                        .onAppear { submitEliminated() }
                    }

                    if finished {
                        VStack(spacing: 8) {
                            Image(systemName: "flag.checkered")
                                .font(.system(size: 44))
                                .foregroundColor(.yellow)
                            Text("Finished!")
                                .font(.headline.bold())
                                .foregroundColor(.yellow)
                            Text(String(format: "%.1f seconds", finishTime))
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.7))
                        .onAppear { submitFinished() }
                    }
                }
                .frame(width: canvasW, height: canvasH)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.cyan.opacity(0.35), lineWidth: 1.5)
                )
            }
        }
        .frame(maxWidth: .infinity)
        .onDisappear {
            motionMgr.stopAccelerometerUpdates()
            fallbackTimer?.invalidate()
        }
    }

    private var trackShape: Path {
        var p = Path()
        p.move(to: waypoints[0])
        waypoints.dropFirst().forEach { p.addLine(to: $0) }
        return p
    }

    // MARK: - Countdown

    private func startCountdown() {
        guard !countdownStarted else { return }
        countdownStarted = true
        Task {
            for i in stride(from: 3, through: 1, by: -1) {
                await MainActor.run { countdownLeft = i }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            await MainActor.run {
                countdownLeft = 0
                startTime = Date()
                isPlaying = true
                startMotion()
            }
            // Auto-eliminate after 90s
            try? await Task.sleep(nanoseconds: 90_000_000_000)
            await MainActor.run {
                if !eliminated && !finished { eliminated = true }
            }
        }
    }

    // MARK: - Motion

    private func startMotion() {
        if motionMgr.isAccelerometerAvailable {
            motionMgr.accelerometerUpdateInterval = 1.0 / 60.0
            motionMgr.startAccelerometerUpdates(to: .main) { data, _ in
                guard let data, isPlaying, !eliminated, !finished else { return }
                updateBall(ax: CGFloat(data.acceleration.x),
                           ay: -CGFloat(data.acceleration.y))
            }
        } else {
            startSimulatorFallback()
        }
    }

    private func startSimulatorFallback() {
        var simProgress: CGFloat = 0
        fallbackTimer?.invalidate()
        fallbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { t in
            guard isPlaying, !eliminated, !finished else { t.invalidate(); return }
            simProgress = min(1.0, simProgress + 0.004)
            ballPos = pointOnTrack(at: simProgress)
            progress = simProgress
            if simProgress >= 1.0 { handleFinish() }
        }
    }

    // MARK: - Physics

    private func updateBall(ax: CGFloat, ay: CGFloat) {
        let sensitivity: CGFloat = 2.8
        let friction: CGFloat = 0.85
        velX = velX * friction + ax * sensitivity
        velY = velY * friction + ay * sensitivity

        let candidate = CGPoint(x: ballPos.x + velX, y: ballPos.y + velY)
        let (dist, _, newProgress) = nearestOnPath(to: candidate)

        if dist > trackW / 2 - ballR {
            // Ball went off track — clamp it back or eliminate
            let clamped = clampToCenterline(candidate, maxDist: trackW / 2 - ballR - 1)
            let (clampedDist, _, _) = nearestOnPath(to: clamped)
            if clampedDist > trackW / 2 - ballR + 2 {
                handleEliminate()
                return
            }
            ballPos = clamped
            // Kill velocity component pushing off-track
            velX *= 0.1
            velY *= 0.1
        } else {
            ballPos = candidate
        }

        progress = newProgress
        if newProgress >= 0.98 {
            handleFinish()
        }
    }

    // MARK: - Path math

    /// Returns (distance to path centerline, nearest point, normalized progress 0–1)
    private func nearestOnPath(to point: CGPoint) -> (CGFloat, CGPoint, CGFloat) {
        var bestDist = CGFloat.infinity
        var bestPoint = waypoints[0]
        var bestProgress: CGFloat = 0
        let total = totalLength()
        var accumulated: CGFloat = 0

        for i in 0..<(waypoints.count - 1) {
            let a = waypoints[i], b = waypoints[i + 1]
            let segLen = dist(a, b)
            let (d, p, t) = nearestOnSegment(a: a, b: b, to: point)
            if d < bestDist {
                bestDist = d
                bestPoint = p
                bestProgress = (accumulated + t * segLen) / total
            }
            accumulated += segLen
        }
        return (bestDist, bestPoint, bestProgress)
    }

    private func nearestOnSegment(a: CGPoint, b: CGPoint, to pt: CGPoint) -> (CGFloat, CGPoint, CGFloat) {
        let dx = b.x - a.x, dy = b.y - a.y
        let lenSq = dx * dx + dy * dy
        guard lenSq > 0 else { return (dist(a, pt), a, 0) }
        let t = max(0, min(1, ((pt.x - a.x) * dx + (pt.y - a.y) * dy) / lenSq))
        let proj = CGPoint(x: a.x + t * dx, y: a.y + t * dy)
        return (dist(proj, pt), proj, t)
    }

    private func clampToCenterline(_ point: CGPoint, maxDist: CGFloat) -> CGPoint {
        let (_, nearest, _) = nearestOnPath(to: point)
        let dx = point.x - nearest.x
        let dy = point.y - nearest.y
        let d = sqrt(dx * dx + dy * dy)
        guard d > 0 else { return nearest }
        return CGPoint(x: nearest.x + dx / d * maxDist,
                       y: nearest.y + dy / d * maxDist)
    }

    private func pointOnTrack(at t: CGFloat) -> CGPoint {
        let total = totalLength()
        var remaining = t * total
        for i in 0..<(waypoints.count - 1) {
            let a = waypoints[i], b = waypoints[i + 1]
            let segLen = dist(a, b)
            if remaining <= segLen {
                let ratio = remaining / segLen
                return CGPoint(x: a.x + ratio * (b.x - a.x),
                               y: a.y + ratio * (b.y - a.y))
            }
            remaining -= segLen
        }
        return waypoints.last ?? .zero
    }

    private func totalLength() -> CGFloat {
        zip(waypoints, waypoints.dropFirst()).reduce(0) { $0 + dist($1.0, $1.1) }
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2))
    }

    // MARK: - Elimination / Finish

    private func handleEliminate() {
        guard !eliminated, !finished else { return }
        eliminated = true
        isPlaying = false
        motionMgr.stopAccelerometerUpdates()
        fallbackTimer?.invalidate()
        SoundManager.shared.hapticError()
    }

    private func handleFinish() {
        guard !eliminated, !finished else { return }
        finished = true
        isPlaying = false
        finishTime = startTime.map { Date().timeIntervalSince($0) } ?? 0
        motionMgr.stopAccelerometerUpdates()
        fallbackTimer?.invalidate()
        SoundManager.shared.hapticSuccess()
    }

    private func submitEliminated() {
        guard !submitted else { return }
        submitted = true
        // Score 0.0–0.99: higher progress = higher score = better rank
        gameVM.submitMiniGameScore(Double(progress) * 0.99)
    }

    private func submitFinished() {
        guard !submitted else { return }
        submitted = true
        // Score > 1.0: faster time = higher score = better rank
        gameVM.submitMiniGameScore(1_000_000.0 / max(0.1, finishTime))
    }
}
