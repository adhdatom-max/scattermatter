import Foundation
import SwiftUI
import UIKit

struct Photon: Sendable {
    var x: Double
    var y: Double
    var prevX: Double
    var prevY: Double
    var vx: Double
    var vy: Double
    var energy: Double
    var delay: Int
    var life: Int
    var alive: Bool
    var scattered: Bool
    var secondary: Bool
    var inObstacleIndex: Int?
}

struct SimulationState: Sendable {
    var photons: [Photon] = []
    var shots: Int = 0
    var dose: Double = 0
    var hits: Int = 0
    var noise: Int = 0
    var emitted: Int = 0
    var tick: Int = 0
    var running: Bool = false

    var scatterFraction: Double {
        let total = hits + noise
        return total > 0 ? Double(noise) / Double(total) : 0
    }
}

struct ExposureResult: Sendable {
    let pass: Bool
    let stars: Int
    let hits: Int
    let noise: Int
    let dose: Double
    let scatter: Double
}

struct LevelRecord: Codable, Sendable {
    var stars: Int
    var bestDose: Double
}

enum ScatterPhysics {
    static let worldWidth = ScatterLevels.worldWidth
    static let worldHeight = ScatterLevels.worldHeight

    static func mu(kind: ObstacleKind, energy: Double) -> Double {
        switch kind {
        case .lead:
            return energy >= 88.0 ? 0.08 : 0.6
        case .al:
            return 0.004 * pow(70.0 / energy, 3.0)
        case .bone:
            return 0.006 * pow(70.0 / energy, 2.5)
        case .cu:
            return 0.009 * pow(70.0 / energy, 3.0)
        case .def, .osc, .sc, .shut:
            return 0.0
        }
    }

    static func resetPositions(_ level: inout LevelDefinition) {
        for i in level.obstacles.indices {
            if let y0 = level.obstacles[i].y0 {
                level.obstacles[i].y = y0
            }
        }
        if let dy0 = level.detector.y0 {
            level.detector.y = dy0
        }
    }

    static func tickMotion(level: inout LevelDefinition, state: inout SimulationState) {
        state.tick += 1
        let t = Double(state.tick)
        if let amp = level.detector.amp, let y0 = level.detector.y0, let sp = level.detector.speed {
            level.detector.y = y0 + amp * sin(t * sp)
        }
        for i in level.obstacles.indices {
            if let amp = level.obstacles[i].amp, let y0 = level.obstacles[i].y0, let sp = level.obstacles[i].speed {
                level.obstacles[i].y = y0 + amp * sin(t * sp)
            }
        }
    }

    static func fire(level: LevelDefinition, state: inout SimulationState, angleDeg: Double, kvp: Double, mas: Double) {
        let a = angleDeg * Double.pi / 180.0
        let count = Int((mas * 12.0).rounded())
        let startX = level.tubeX + cos(a) * 34.0
        let startY = level.tubeY + sin(a) * 34.0

        state.photons.reserveCapacity(state.photons.count + count)
        for _ in 0..<count {
            let d = a + (Double.random(in: 0..<1) - 0.5) * 0.05
            let e = kvp * (0.4 + 0.6 * Double.random(in: 0..<1))
            let delay = Int(floor(Double.random(in: 0..<1) * 45.0))
            state.photons.append(
                Photon(
                    x: startX,
                    y: startY,
                    prevX: startX,
                    prevY: startY,
                    vx: cos(d),
                    vy: sin(d),
                    energy: e,
                    delay: delay,
                    life: 700,
                    alive: true,
                    scattered: false,
                    secondary: false,
                    inObstacleIndex: nil
                )
            )
        }
        state.shots += 1
        state.hits = 0
        state.noise = 0
        state.emitted = count
        state.dose += 0.03 * mas * pow(kvp / 80.0, 2.0)
        state.running = true
    }

    /// Advances one photon by one simulation frame. Returns true if it hit the detector or bounced off a deflector.
    static func stepPhoton(
        level: LevelDefinition,
        state: inout SimulationState,
        photon p: inout Photon
    ) -> (bounced: Bool, detectorHit: Bool) {
        if p.delay > 0 {
            p.delay -= 1
            return (false, false)
        }

        p.prevX = p.x
        p.prevY = p.y
        var bounced = false

        for _ in 0..<3 {
            let sp = 2.4
            var nx = p.x + p.vx * sp
            var ny = p.y + p.vy * sp
            var curObstacle: Int? = nil

            if ny < 0 || ny > worldHeight {
                if Double.random(in: 0..<1) < 0.25 {
                    p.alive = false
                    return (bounced, false)
                }
                p.vy = -p.vy
                p.energy *= 0.8
                ny = p.y
                bounced = true
            }
            if nx < 0 || nx > worldWidth {
                if Double.random(in: 0..<1) < 0.25 {
                    p.alive = false
                    return (bounced, false)
                }
                p.vx = -p.vx
                p.energy *= 0.8
                nx = p.x
                bounced = true
            }

            for i in level.obstacles.indices {
                let o = level.obstacles[i]
                if !o.contains(x: nx, y: ny) { continue }

                if o.kind == .def {
                    if !(p.x >= o.x && p.x <= o.x + o.w) {
                        p.vx = -p.vx
                    } else {
                        p.vy = -p.vy
                    }
                    nx = p.x
                    ny = p.y
                    bounced = true
                } else {
                    if o.kind == .shut {
                        p.alive = false
                        return (bounced, false)
                    }
                    if o.kind == .osc || o.kind == .sc {
                        curObstacle = i
                        if p.inObstacleIndex != i {
                            if o.kind == .osc {
                                if Double.random(in: 0..<1) < 0.5 {
                                    p.alive = false
                                    return (bounced, false)
                                }
                            } else if state.photons.count < 900 {
                                state.photons.append(
                                    Photon(
                                        x: nx,
                                        y: ny,
                                        prevX: p.x,
                                        prevY: p.y,
                                        vx: p.vx,
                                        vy: p.vy,
                                        energy: p.energy * 0.6,
                                        delay: 0,
                                        life: p.life,
                                        alive: true,
                                        scattered: p.scattered,
                                        secondary: true,
                                        inObstacleIndex: i
                                    )
                                )
                            }
                        }
                    } else if Double.random(in: 0..<1) > exp(-mu(kind: o.kind, energy: p.energy) * sp) {
                        p.alive = false
                        return (bounced, false)
                    }

                    if o.kind == .bone && Double.random(in: 0..<1) < 0.04 {
                        p.scattered = true
                        let r = (Double.random(in: 0..<1) - 0.5) * 1.4
                        let c = cos(r)
                        let sn = sin(r)
                        let newVx = p.vx * c - p.vy * sn
                        p.vy = p.vx * sn + p.vy * c
                        p.vx = newVx
                    }
                }
            }

            p.inObstacleIndex = curObstacle
            p.x = nx
            p.y = ny

            let dx = p.x - level.detector.x
            let dy = p.y - level.detector.y
            if dx * dx + dy * dy < level.detector.radius * level.detector.radius {
                if p.scattered {
                    state.noise += 1
                } else {
                    state.hits += 1
                }
                p.alive = false
                return (bounced, true)
            }
        }

        p.life -= 1
        if p.life <= 0 {
            p.alive = false
        }
        return (bounced, false)
    }

    /// Advances one 60Hz simulation frame. Returns (finished, anyDetectorHit).
    static func frame(level: inout LevelDefinition, state: inout SimulationState) -> (finished: Bool, detectorHit: Bool) {
        tickMotion(level: &level, state: &state)
        var anyAlive = false
        var anyHit = false
        var idx = 0
        while idx < state.photons.count {
            if state.photons[idx].alive {
                var p = state.photons[idx]
                let stepOut = stepPhoton(level: level, state: &state, photon: &p)
                state.photons[idx] = p
                if stepOut.detectorHit { anyHit = true }
                if p.alive { anyAlive = true }
            }
            idx += 1
        }
        state.photons.removeAll { !$0.alive }
        if !anyAlive && state.photons.isEmpty {
            state.running = false
            return (true, anyHit)
        }
        return (false, anyHit)
    }

    static func judge(level: LevelDefinition, state: SimulationState) -> ExposureResult {
        let scatter = state.scatterFraction
        let pass = state.hits >= level.need && scatter <= 0.10
        let roundedDose = (state.dose * 100.0).rounded() / 100.0
        let stars: Int
        if pass {
            if roundedDose <= level.par {
                stars = 3
            } else if roundedDose <= level.par * 2.0 {
                stars = 2
            } else {
                stars = 1
            }
        } else {
            stars = 0
        }
        return ExposureResult(
            pass: pass,
            stars: stars,
            hits: state.hits,
            noise: state.noise,
            dose: state.dose,
            scatter: scatter
        )
    }
}

@MainActor
final class GameEngine: ObservableObject {
    private static let recordsKey = "sm_ios_records_v1"
    private static let lastLevelKey = "sm_ios_last_level_v1"
    private static let factsKey = "sm_ios_facts_enabled_v1"
    private static let hapticsKey = "sm_ios_haptics_enabled_v1"
    private static let startedKey = "sm_ios_started_v1"

    @Published var currentLevelIndex: Int = 0
    @Published var level: LevelDefinition = ScatterLevels.all[0]
    @Published var state: SimulationState = SimulationState()

    @Published var angleDeg: Double = 0
    @Published var kvp: Double = 80
    @Published var mas: Double = 5

    @Published var isLevelCleared: Bool = false
    @Published var lastResult: ExposureResult? = nil
    @Published var showHint: Bool = false
    @Published var showFactBanner: Bool = false
    @Published var flashFrames: Int = 0
    @Published var frameCounter: UInt64 = 0

    @Published var records: [Int: LevelRecord] = [:]
    @Published var factsEnabled: Bool = true {
        didSet { UserDefaults.standard.set(factsEnabled, forKey: Self.factsKey) }
    }
    @Published var hapticsEnabled: Bool = true {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: Self.hapticsKey) }
    }

    private var lastRenderTime: TimeInterval? = nil
    private var accumulator: TimeInterval = 0
    private var lastHitHapticTime: TimeInterval = 0

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let notificationFeedback = UINotificationFeedbackGenerator()

    init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Self.factsKey) != nil {
            factsEnabled = defaults.bool(forKey: Self.factsKey)
        }
        if defaults.object(forKey: Self.hapticsKey) != nil {
            hapticsEnabled = defaults.bool(forKey: Self.hapticsKey)
        }
        if let data = defaults.data(forKey: Self.recordsKey),
           let decoded = try? JSONDecoder().decode([Int: LevelRecord].self, from: data) {
            records = decoded
        }
        let savedIndex = defaults.integer(forKey: Self.lastLevelKey)
        let clamped = max(0, min(ScatterLevels.all.count - 1, savedIndex))
        loadLevel(resumeLevelIndex(savedIndex: clamped), showFact: factsEnabled)
    }

    var hasSavedProgress: Bool {
        if !records.isEmpty { return true }
        if UserDefaults.standard.bool(forKey: Self.startedKey) { return true }
        return UserDefaults.standard.integer(forKey: Self.lastLevelKey) > 0
    }

    var continueLevelName: String {
        let index = max(0, min(ScatterLevels.all.count - 1, currentLevelIndex))
        let level = ScatterLevels.all[index]
        return "Level \(level.number) · \(level.name)"
    }

    func markStarted() {
        UserDefaults.standard.set(true, forKey: Self.startedKey)
    }

    var totalClearedCount: Int {
        records.values.filter { $0.stars > 0 }.count
    }

    var totalStarsCount: Int {
        records.values.reduce(0) { $0 + $1.stars }
    }

    private var starsByLevel: [Int: Int] {
        records.mapValues(\.stars)
    }

    var allLevelsComplete: Bool {
        ScatterProgress.isComplete(starsByLevel: starsByLevel, levelCount: ScatterLevels.all.count)
    }

    var firstUnbeatenLevelIndex: Int? {
        ScatterProgress.firstUnbeatenIndex(starsByLevel: starsByLevel, levelCount: ScatterLevels.all.count)
    }

    var canRoamLevels: Bool {
        allLevelsComplete
    }

    func isLevelSelectable(_ index: Int) -> Bool {
        ScatterProgress.canOpenLevel(
            index: index,
            starsByLevel: starsByLevel,
            levelCount: ScatterLevels.all.count,
            currentIndex: currentLevelIndex
        )
    }

    func resumeLevelIndex(savedIndex: Int) -> Int {
        if allLevelsComplete { return savedIndex }
        return firstUnbeatenLevelIndex ?? 0
    }

    func resumePlay() {
        let target = resumeLevelIndex(savedIndex: currentLevelIndex)
        if target != currentLevelIndex {
            loadLevel(target, showFact: false)
        }
    }

    var currentFact: String {
        guard currentLevelIndex >= 0 && currentLevelIndex < ScatterLevels.levelFacts.count else { return "" }
        return ScatterLevels.levelFacts[currentLevelIndex]
    }

    func loadLevel(_ index: Int, showFact: Bool = false) {
        let requested = max(0, min(ScatterLevels.all.count - 1, index))
        let clamped = isLevelSelectable(requested) ? requested : (firstUnbeatenLevelIndex ?? 0)
        currentLevelIndex = clamped
        UserDefaults.standard.set(clamped, forKey: Self.lastLevelKey)

        var fresh = ScatterLevels.all[clamped]
        ScatterPhysics.resetPositions(&fresh)
        level = fresh
        state = SimulationState()
        angleDeg = 0
        kvp = 80
        mas = 5
        isLevelCleared = false
        lastResult = nil
        showHint = false
        showFactBanner = showFact && factsEnabled
        flashFrames = 0
        lastRenderTime = nil
        accumulator = 0
        frameCounter &+= 1
    }

    func resetLevel() {
        loadLevel(currentLevelIndex, showFact: false)
        triggerLightHaptic()
    }

    func prepareRetry() {
        guard isLevelCleared, !state.running else { return }
        let keepAngle = angleDeg
        let keepKvp = kvp
        let keepMas = mas
        loadLevel(currentLevelIndex, showFact: false)
        angleDeg = keepAngle
        kvp = keepKvp
        mas = keepMas
    }

    func fireExposure() {
        guard !state.running else { return }
        if isLevelCleared {
            prepareRetry()
        }
        showFactBanner = false
        lastResult = nil
        state.hits = 0
        state.noise = 0
        ScatterPhysics.fire(level: level, state: &state, angleDeg: angleDeg, kvp: kvp, mas: mas)
        triggerMediumHaptic()
        frameCounter &+= 1
    }

    func setAngleFromCanvasPoint(worldX: Double, worldY: Double) {
        guard !state.running else { return }
        let dx = max(worldX - level.tubeX, 1.0)
        let dy = worldY - level.tubeY
        let deg = atan2(dy, dx) * 180.0 / Double.pi
        let clamped = max(-80.0, min(80.0, deg.rounded()))
        if clamped != angleDeg {
            angleDeg = clamped
            if Int(clamped) % 10 == 0 {
                triggerLightHaptic()
            }
        }
    }

    func advance(to timestamp: TimeInterval) {
        let fixedStep: TimeInterval = 1.0 / 60.0
        guard let prev = lastRenderTime else {
            lastRenderTime = timestamp
            return
        }
        lastRenderTime = timestamp
        let dt = min(max(timestamp - prev, 0), 0.05)
        accumulator += dt

        var steps = 0
        var didChange = false
        while accumulator >= fixedStep && steps < 3 {
            accumulator -= fixedStep
            steps += 1
            if stepOnce(now: timestamp) {
                didChange = true
            }
        }
        if didChange {
            frameCounter &+= 1
        }
    }

    private func stepOnce(now: TimeInterval) -> Bool {
        var changed = false
        if state.running {
            let outcome = ScatterPhysics.frame(level: &level, state: &state)
            if outcome.detectorHit && (now - lastHitHapticTime) > 0.08 {
                lastHitHapticTime = now
                triggerLightHaptic()
            }
            if outcome.finished {
                finishExposure()
            }
            changed = true
        } else if level.hasMotion {
            ScatterPhysics.tickMotion(level: &level, state: &state)
            changed = true
        }

        if flashFrames > 0 {
            flashFrames -= 1
            changed = true
        }
        return changed
    }

    private func finishExposure() {
        let result = ScatterPhysics.judge(level: level, state: state)
        lastResult = result
        if result.pass {
            isLevelCleared = true
            flashFrames = 40
            let prev = records[currentLevelIndex]
            let bestStars = max(prev?.stars ?? 0, result.stars)
            let bestDose = prev.map { min($0.bestDose, result.dose) } ?? result.dose
            records[currentLevelIndex] = LevelRecord(stars: bestStars, bestDose: bestDose)
            saveRecords()
            if hapticsEnabled {
                notificationFeedback.notificationOccurred(.success)
            }
        } else {
            if hapticsEnabled {
                notificationFeedback.notificationOccurred(.warning)
            }
        }
    }

    func resetAllProgress() {
        records = [:]
        UserDefaults.standard.removeObject(forKey: Self.recordsKey)
        UserDefaults.standard.removeObject(forKey: Self.lastLevelKey)
        UserDefaults.standard.removeObject(forKey: Self.startedKey)
        loadLevel(0, showFact: factsEnabled)
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: Self.recordsKey)
        }
    }

    func triggerLightHaptic() {
        guard hapticsEnabled else { return }
        lightImpact.impactOccurred()
    }

    func triggerMediumHaptic() {
        guard hapticsEnabled else { return }
        mediumImpact.impactOccurred()
    }
}
