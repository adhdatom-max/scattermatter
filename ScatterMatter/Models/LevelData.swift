import Foundation
import SwiftUI

enum ObstacleKind: String, CaseIterable, Sendable {
    case lead
    case al
    case bone
    case def
    case osc
    case sc
    case shut
    case cu

    var displayName: String {
        switch self {
        case .lead: return "Lead"
        case .al: return "Aluminium"
        case .bone: return "Bone"
        case .def: return "Deflector"
        case .osc: return "Oscillating Filter"
        case .sc: return "Scintillating Screen"
        case .shut: return "Lead Shutter"
        case .cu: return "Copper"
        }
    }

    var shortDescription: String {
        switch self {
        case .lead: return "Blocks almost all X-ray photons"
        case .al: return "Light filter that removes soft photons"
        case .bone: return "Absorbs and Compton-scatters photons (orange)"
        case .def: return "Mirrors photons cleanly without energy loss"
        case .osc: return "Moving filter that halves photons passing through"
        case .sc: return "Emits a secondary green copy of each photon"
        case .shut: return "Moving lead shutter that absorbs everything it touches"
        case .cu: return "Heavy filter requiring higher kVp to penetrate"
        }
    }

    var color: Color {
        switch self {
        case .lead: return Color(red: 0.420, green: 0.447, blue: 0.502) // #6b7280
        case .al:   return Color(red: 0.722, green: 0.776, blue: 0.827) // #b8c6d3
        case .bone: return Color(red: 0.937, green: 0.890, blue: 0.761) // #efe3c2
        case .def:  return Color(red: 1.000, green: 0.373, blue: 0.635) // #ff5fa2
        case .osc:  return Color(red: 1.000, green: 0.722, blue: 0.302) // #ffb84d
        case .sc:   return Color(red: 0.490, green: 1.000, blue: 0.690) // #7dffb0
        case .shut: return Color(red: 0.839, green: 0.271, blue: 0.239) // #d6453d
        case .cu:   return Color(red: 0.784, green: 0.467, blue: 0.227) // #c8773a
        }
    }

    var badgeText: String {
        switch self {
        case .lead: return "Pb"
        case .al: return "Al"
        case .bone: return "Ca"
        case .def: return "M"
        case .osc: return "F"
        case .sc: return "Sc"
        case .shut: return "Sh"
        case .cu: return "Cu"
        }
    }
}

struct Obstacle: Identifiable, Sendable {
    let id: Int
    let kind: ObstacleKind
    var x: Double
    var y: Double
    let w: Double
    let h: Double
    let y0: Double?
    let amp: Double?
    let speed: Double?

    init(
        id: Int,
        kind: ObstacleKind,
        x: Double,
        y: Double,
        w: Double,
        h: Double,
        y0: Double? = nil,
        amp: Double? = nil,
        speed: Double? = nil
    ) {
        self.id = id
        self.kind = kind
        self.x = x
        self.y = y
        self.w = w
        self.h = h
        self.y0 = y0
        self.amp = amp
        self.speed = speed
    }

    func contains(x px: Double, y py: Double) -> Bool {
        px >= x && px <= x + w && py >= y && py <= y + h
    }
}

struct Detector: Sendable {
    var x: Double
    var y: Double
    let radius: Double
    let y0: Double?
    let amp: Double?
    let speed: Double?
}

struct LevelDefinition: Identifiable, Sendable {
    let id: Int // 0-based index (0...19)
    let number: Int // 1...20
    let name: String
    let tubeX: Double
    let tubeY: Double
    var detector: Detector
    let need: Int
    let par: Double
    let hint: String
    var obstacles: [Obstacle]

    var hasMotion: Bool {
        detector.amp != nil || obstacles.contains { $0.amp != nil }
    }
}

struct PhysicsLesson: Identifiable, Sendable {
    let id: String
    let title: String
    let icon: String
    let body: String
    let inGame: String
}

struct DiscoverArticle: Identifiable, Sendable {
    let id: String
    let title: String
    let body: String
}

enum ScatterProgress {
    static func isComplete(starsByLevel: [Int: Int], levelCount: Int) -> Bool {
        guard levelCount > 0 else { return false }
        for index in 0..<levelCount {
            if (starsByLevel[index] ?? 0) <= 0 { return false }
        }
        return true
    }

    static func firstUnbeatenIndex(starsByLevel: [Int: Int], levelCount: Int) -> Int? {
        for index in 0..<levelCount {
            if (starsByLevel[index] ?? 0) <= 0 { return index }
        }
        return nil
    }

    /// Before every level is beaten, only the first unbeaten level can be opened.
    /// The level already on screen stays available so Try Again still works.
    static func canOpenLevel(index: Int, starsByLevel: [Int: Int], levelCount: Int, currentIndex: Int) -> Bool {
        guard index >= 0 && index < levelCount else { return false }
        if isComplete(starsByLevel: starsByLevel, levelCount: levelCount) { return true }
        if index == currentIndex { return true }
        return index == firstUnbeatenIndex(starsByLevel: starsByLevel, levelCount: levelCount)
    }
}

enum ScatterLevels {
    static let worldWidth: Double = 800
    static let worldHeight: Double = 500

    static let all: [LevelDefinition] = [
        // Level 1
        LevelDefinition(
            id: 0, number: 1, name: "Over the top",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 28, par: 0.30,
            hint: "Lead blocks the straight line. Walls bounce photons, so try the ceiling.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 370, y: 130, w: 40, h: 240)
            ]
        ),
        // Level 2
        LevelDefinition(
            id: 1, number: 2, name: "Under the wall",
            tubeX: 60, tubeY: 440,
            detector: Detector(x: 740, y: 80, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 28, par: 0.28,
            hint: "A lead wall hangs from the ceiling. Go low and let the floor lift the beam.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 380, y: 0, w: 40, h: 280),
                Obstacle(id: 1, kind: .def, x: 520, y: 380, w: 18, h: 18)
            ]
        ),
        // Level 3
        LevelDefinition(
            id: 2, number: 3, name: "Dose or detour",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 26, par: 0.32,
            hint: "Straight through works at a high kVp, but the dose adds up. Is there a cheaper route?",
            obstacles: [
                Obstacle(id: 0, kind: .bone, x: 140, y: 300, w: 40, h: 40),
                Obstacle(id: 1, kind: .al, x: 250, y: 120, w: 130, h: 260),
                Obstacle(id: 2, kind: .lead, x: 520, y: 330, w: 20, h: 120)
            ]
        ),
        // Level 4
        LevelDefinition(
            id: 3, number: 4, name: "Steep climb",
            tubeX: 60, tubeY: 440,
            detector: Detector(x: 740, y: 440, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 18, par: 0.30,
            hint: "A tall lead block hides the detector. Bounced photons lose energy, and the aluminium near the detector will filter the weak ones.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 370, y: 200, w: 40, h: 300),
                Obstacle(id: 1, kind: .al, x: 610, y: 300, w: 42, h: 200)
            ]
        ),
        // Level 5
        LevelDefinition(
            id: 4, number: 5, name: "Ceiling shot",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 80, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 20, par: 0.28,
            hint: "Lead blocks the direct line and guards the detector. A shallow ceiling bounce threads between them.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 350, y: 120, w: 40, h: 260),
                Obstacle(id: 1, kind: .lead, x: 620, y: 60, w: 20, h: 80),
                Obstacle(id: 2, kind: .def, x: 600, y: 300, w: 20, h: 20),
                Obstacle(id: 3, kind: .lead, x: 280, y: 468, w: 220, h: 32)
            ]
        ),
        // Level 6
        LevelDefinition(
            id: 5, number: 6, name: "Moving screens",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 42, par: 0.28,
            hint: "The orange filter slides across the beam and halves what it covers. Time your Expose. The green scintillating screen adds a weaker copy of every photon through it.",
            obstacles: [
                Obstacle(id: 0, kind: .al, x: 250, y: 150, w: 60, h: 200),
                Obstacle(id: 1, kind: .osc, x: 450, y: 215, w: 30, h: 70, y0: 215, amp: 80, speed: 0.05),
                Obstacle(id: 2, kind: .sc, x: 600, y: 190, w: 20, h: 120)
            ]
        ),
        // Level 7 (v2.0 redesigned shutter)
        LevelDefinition(
            id: 6, number: 7, name: "Shutter",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 22, par: 0.28,
            hint: "A lead shutter slides across the beam and absorbs everything it touches. Press Expose when it opens.",
            obstacles: [
                Obstacle(id: 0, kind: .shut, x: 400, y: 110, w: 30, h: 260, y0: 110, amp: 150, speed: 0.045),
                Obstacle(id: 1, kind: .lead, x: 0, y: 0, w: 800, h: 14),
                Obstacle(id: 2, kind: .lead, x: 0, y: 486, w: 800, h: 14)
            ]
        ),
        // Level 8
        LevelDefinition(
            id: 7, number: 8, name: "Copper wall",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 26, par: 0.36,
            hint: "Copper filters soft photons far harder than aluminium. More kVp punches through, but costs dose.",
            obstacles: [
                Obstacle(id: 0, kind: .cu, x: 350, y: 0, w: 50, h: 500)
            ]
        ),
        // Level 9
        LevelDefinition(
            id: 8, number: 9, name: "The Oscillator",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 32, par: 0.42,
            hint: "Get through the copper and time your exposure through the shutter. Too early and the lead eats it.",
            obstacles: [
                Obstacle(id: 0, kind: .cu, x: 250, y: 0, w: 40, h: 500),
                Obstacle(id: 1, kind: .shut, x: 500, y: 215, w: 30, h: 70, y0: 215, amp: 90, speed: 0.05),
                Obstacle(id: 2, kind: .lead, x: 0, y: 0, w: 800, h: 14),
                Obstacle(id: 3, kind: .lead, x: 0, y: 486, w: 800, h: 14)
            ]
        ),
        // Level 10 (v2.0 rebalanced)
        LevelDefinition(
            id: 9, number: 10, name: "Pocket",
            tubeX: 60, tubeY: 440,
            detector: Detector(x: 740, y: 80, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 78, par: 0.28,
            hint: "Floor bounce again, but the shutter guards the gap. The scintillating screen near the detector helps.",
            obstacles: [
                Obstacle(id: 0, kind: .shut, x: 380, y: 100, w: 40, h: 180, y0: 100, amp: 120, speed: 0.04),
                Obstacle(id: 1, kind: .sc, x: 640, y: 60, w: 20, h: 100)
            ]
        ),
        // Level 11
        LevelDefinition(
            id: 10, number: 11, name: "Double bounce",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 36, y0: nil, amp: nil, speed: nil),
            need: 12, par: 0.24,
            hint: "Two bounces, ceiling then floor. The lead blocks stop every shortcut, and the right wall is lined with lead.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 300, y: 200, w: 40, h: 100),
                Obstacle(id: 1, kind: .lead, x: 600, y: 80, w: 40, h: 270),
                Obstacle(id: 2, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 12
        LevelDefinition(
            id: 11, number: 12, name: "Echo",
            tubeX: 60, tubeY: 100,
            detector: Detector(x: 300, y: 410, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 24, par: 0.24,
            hint: "The detector is hidden behind lead. Only the pink deflector wall sends photons back to it, and the ceiling and floor are lead-lined.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 130, y: 180, w: 40, h: 120),
                Obstacle(id: 1, kind: .def, x: 700, y: 0, w: 20, h: 480),
                Obstacle(id: 2, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 3, kind: .lead, x: 0, y: 490, w: 800, h: 10)
            ]
        ),
        // Level 13
        LevelDefinition(
            id: 12, number: 13, name: "Bone field",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 20, par: 0.24,
            hint: "Bone scatters photons, and scatter over 10% fails the image. Go over the top and time the orange filter.",
            obstacles: [
                Obstacle(id: 0, kind: .bone, x: 300, y: 150, w: 200, h: 200),
                Obstacle(id: 1, kind: .osc, x: 640, y: 150, w: 30, h: 60, y0: 150, amp: 100, speed: 0.05),
                Obstacle(id: 2, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 3, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 14 (v2.0 rebalanced moving target)
        LevelDefinition(
            id: 13, number: 14, name: "Moving target",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 22, y0: 250, amp: 110, speed: 0.035),
            need: 26, par: 0.24,
            hint: "The detector slides up and down behind a shutter. Aim where it will be, then time your Expose.",
            obstacles: [
                Obstacle(id: 0, kind: .shut, x: 420, y: 150, w: 30, h: 120, y0: 150, amp: 140, speed: 0.05),
                Obstacle(id: 1, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 2, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 3, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 15
        LevelDefinition(
            id: 14, number: 15, name: "Copper sandwich",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 26, par: 0.42,
            hint: "Two copper plates and lead-lined walls. Only a high kVp pushes enough photons through.",
            obstacles: [
                Obstacle(id: 0, kind: .cu, x: 300, y: 150, w: 40, h: 200),
                Obstacle(id: 1, kind: .cu, x: 500, y: 150, w: 40, h: 200),
                Obstacle(id: 2, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 3, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 4, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 16 (v2.0 rebalanced triple shutter)
        LevelDefinition(
            id: 15, number: 16, name: "Triple shutter",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 26, y0: nil, amp: nil, speed: nil),
            need: 16, par: 0.28,
            hint: "Three shutters at different speeds. Wait for a gap that lines up, then fire.",
            obstacles: [
                Obstacle(id: 0, kind: .shut, x: 250, y: 170, w: 30, h: 160, y0: 170, amp: 170, speed: 0.05),
                Obstacle(id: 1, kind: .shut, x: 450, y: 170, w: 30, h: 160, y0: 170, amp: 170, speed: 0.07),
                Obstacle(id: 2, kind: .shut, x: 620, y: 170, w: 30, h: 160, y0: 170, amp: 170, speed: 0.045),
                Obstacle(id: 3, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 4, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 5, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 17
        LevelDefinition(
            id: 16, number: 17, name: "Needle",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 214, radius: 22, y0: nil, amp: nil, speed: nil),
            need: 22, par: 0.24,
            hint: "Two narrow gaps in lead. One precise angle threads both.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 330, y: 0, w: 40, h: 214),
                Obstacle(id: 1, kind: .lead, x: 330, y: 258, w: 40, h: 242),
                Obstacle(id: 2, kind: .lead, x: 560, y: 0, w: 40, h: 202),
                Obstacle(id: 3, kind: .lead, x: 560, y: 246, w: 40, h: 254),
                Obstacle(id: 4, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 5, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 6, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 18
        LevelDefinition(
            id: 17, number: 18, name: "Prism",
            tubeX: 60, tubeY: 450,
            detector: Detector(x: 740, y: 450, radius: 26, y0: nil, amp: nil, speed: nil),
            need: 26, par: 0.24,
            hint: "A lead wall hides the detector and the walls are lined. Use the pink deflector as a mirror.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 380, y: 150, w: 40, h: 350),
                Obstacle(id: 1, kind: .def, x: 340, y: 60, w: 120, h: 16),
                Obstacle(id: 2, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 3, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 4, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 19
        LevelDefinition(
            id: 18, number: 19, name: "Hall of mirrors",
            tubeX: 60, tubeY: 60,
            detector: Detector(x: 740, y: 60, radius: 30, y0: nil, amp: nil, speed: nil),
            need: 24, par: 0.26,
            hint: "Bank the beam off the floor deflector, then slip past the orange filter.",
            obstacles: [
                Obstacle(id: 0, kind: .lead, x: 250, y: 0, w: 40, h: 250),
                Obstacle(id: 1, kind: .def, x: 340, y: 440, w: 120, h: 16),
                Obstacle(id: 2, kind: .osc, x: 640, y: 140, w: 30, h: 70, y0: 140, amp: 90, speed: 0.05),
                Obstacle(id: 3, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 4, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 5, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        ),
        // Level 20
        LevelDefinition(
            id: 19, number: 20, name: "Gauntlet",
            tubeX: 60, tubeY: 250,
            detector: Detector(x: 740, y: 250, radius: 24, y0: nil, amp: nil, speed: nil),
            need: 22, par: 0.52,
            hint: "Copper, filter, shutter and aluminium in a row, with no bounces. High kVp and good timing.",
            obstacles: [
                Obstacle(id: 0, kind: .cu, x: 200, y: 150, w: 30, h: 200),
                Obstacle(id: 1, kind: .osc, x: 350, y: 215, w: 30, h: 70, y0: 215, amp: 80, speed: 0.05),
                Obstacle(id: 2, kind: .shut, x: 500, y: 170, w: 30, h: 160, y0: 170, amp: 170, speed: 0.06),
                Obstacle(id: 3, kind: .al, x: 650, y: 150, w: 40, h: 200),
                Obstacle(id: 4, kind: .lead, x: 0, y: 0, w: 800, h: 10),
                Obstacle(id: 5, kind: .lead, x: 0, y: 490, w: 800, h: 10),
                Obstacle(id: 6, kind: .lead, x: 790, y: 0, w: 10, h: 500)
            ]
        )
    ]

    static let lessons: [PhysicsLesson] = [
        PhysicsLesson(
            id: "attenuation",
            title: "Attenuation",
            icon: "Pb",
            body: "Attenuation is the loss of X-ray photons from the beam as it passes through matter. Photons are absorbed or scattered, so fewer reach the detector. How much is lost depends on the material (lead and bone attenuate strongly, soft tissue less), its thickness, and the photon energy.",
            inGame: "In Scatter Matter the grey lead blocks absorb every photon, while aluminium, copper and bone let some through. Find a route that keeps enough photons on the detector."
        ),
        PhysicsLesson(
            id: "kv-mas",
            title: "kV vs mAs",
            icon: "kV",
            body: "kVp (tube voltage) controls the energy and penetrating power of the beam: a higher kVp means more energetic photons that pass through more material. mAs (tube current × time) controls the quantity of photons: doubling the mAs doubles the number of photons. Both increase patient dose, and mAs raises dose in direct proportion while kVp raises it faster.",
            inGame: "Use the Tube voltage and Exposure sliders. Copper walls need a higher kVp, but every extra kVp and mAs adds to your simulated dose, and stars reward the lowest dose."
        ),
        PhysicsLesson(
            id: "compton",
            title: "Compton scatter",
            icon: "C",
            body: "In Compton scattering an X-ray photon hits an outer-shell electron, knocks it out, and carries on in a new direction with less energy. Compton scatter is the main source of scattered radiation in diagnostic imaging, and scatter reaching the detector fogs the image and lowers contrast.",
            inGame: "Orange photons are scatter from bone. If more than 10% of the photons captured on the detector are scatter, the image fails."
        ),
        PhysicsLesson(
            id: "photoelectric",
            title: "Photoelectric effect",
            icon: "PE",
            body: "In the photoelectric effect a photon is completely absorbed by an inner-shell electron, which is ejected from the atom. It happens more often with lower-energy photons and with high atomic number materials such as bone, iodine and lead. It is what gives radiographs their contrast between bone and soft tissue, and it is also why lead shields so well.",
            inGame: "Bone shows up because it absorbs more photons than soft tissue. Lead blocks stop the beam almost completely."
        ),
        PhysicsLesson(
            id: "shielding",
            title: "Shielding",
            icon: "Sh",
            body: "Radiation protection relies on three basics: time (spend less time near the source), distance (dose falls quickly as you move away, by the inverse square law) and shielding (barriers such as lead-lined walls, lead glass, aprons and thyroid collars). Lead is used because its high atomic number and density attenuate X-rays strongly.",
            inGame: "The lead-lined ceilings, floors and walls in the later levels absorb photons instead of bouncing them, so plan your route carefully."
        ),
        PhysicsLesson(
            id: "collimation",
            title: "Collimation",
            icon: "Co",
            body: "Collimation uses adjustable lead shutters on the X-ray tube to restrict the beam to the area of interest. A smaller field means less tissue is exposed, less scatter is produced, and image contrast improves. Checking the light field before exposure helps avoid repeats.",
            inGame: "The sliding lead shutters in levels such as Shutter and Triple shutter block everything they touch. Expose when the gap lines up."
        )
    ]

    static let discover: [DiscoverArticle] = [
        DiscoverArticle(
            id: "radiographer",
            title: "What does a radiographer do?",
            body: "Diagnostic radiographers are registered healthcare professionals who produce medical images using X-rays, CT, fluoroscopy and other imaging. They care for patients, position them accurately, choose the right exposure factors and keep doses as low as reasonably practicable. Their images help doctors diagnose broken bones, chest disease, cancer and much more."
        ),
        DiscoverArticle(
            id: "medical-xray",
            title: "Medical X-ray imaging",
            body: "In a medical X-ray, the tube sends a short burst of photons through the patient to a detector. Dense structures such as bone absorb more photons and appear lighter; air-filled lungs absorb fewer and appear darker. The radiographer balances image quality against dose using kVp, mAs, collimation, grids and correct positioning."
        ),
        DiscoverArticle(
            id: "ndt",
            title: "NDT radiography: seeing inside without breaking",
            body: "Non-destructive testing (NDT) radiography uses X-rays or gamma rays to look inside welds, castings, pipelines, aircraft parts and bridges without damaging them. Cracks, porosity and inclusions show up on the image, much like a fracture on a medical radiograph. Industrial radiographers use higher energies and strict exclusion zones and shielding to keep everyone safe."
        ),
        DiscoverArticle(
            id: "same-physics",
            title: "Same physics, different patients",
            body: "Medical and industrial radiography share the same physics: attenuation, scatter, filtration, collimation and shielding. The difference is the subject. One checks a person's health, the other checks the safety of a weld or a component. Both need careful technique and respect for radiation safety."
        ),
        DiscoverArticle(
            id: "career",
            title: "Thinking of a career?",
            body: "Routes into radiography include university degrees in diagnostic radiography, apprenticeships, and accredited training schemes for industrial radiography. It suits people who enjoy science, technology and working with people. Scatter Matter is a playful way to explore the physics behind the profession."
        )
    ]

    static let levelFacts: [String] = [
        "Lead absorbs X-rays strongly, which is why lead aprons and screens are used for shielding.",
        "Distance protects: radiation intensity falls with the square of the distance from the source.",
        "Aluminium filtration removes lower-energy photons that would otherwise add dose without improving the image.",
        "Photons that interact in the patient can lose energy, and lower-energy photons are absorbed more easily by filters.",
        "Collimation limits the beam to the area of interest and reduces scatter.",
        "Indirect digital detectors use scintillators, which convert X-rays into visible light.",
        "Exposure time matters: short exposures help freeze movement and reduce blur.",
        "Copper filtration can reduce unnecessary low-energy radiation reaching the patient.",
        "Timing an exposure matters when something is moving, just as radiographers ask patients to keep still.",
        "Scintillating screens convert X-ray energy to light; in this game their copies are only visual.",
        "Scattered photons change direction and lose energy.",
        "Scatter reaching the detector reduces image contrast.",
        "Bone attenuates more X-rays than soft tissue, which creates contrast, but it also produces scatter.",
        "Movement during an exposure can blur anatomical detail.",
        "Increasing kVp makes the beam more penetrating.",
        "Accurate positioning before exposure helps avoid unnecessary repeat images.",
        "Precise collimation restricts the beam to the anatomy of interest.",
        "Anti-scatter grids reduce scatter reaching the detector but may need a higher exposure.",
        "Added filtration hardens the beam by preferentially removing lower-energy photons.",
        "Optimisation balances adequate image quality against unnecessary radiation dose."
    ]
}
