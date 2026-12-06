import Foundation
import WidgetKit

/// One habit as the widget sees it. Mirrors the web app's habit fields.
struct WHabit: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var count: Int
    var goal: Int
    var unit: String
    var isBreak: Bool
    var kind: String? = nil
    var step: Int? = nil
    var done: Bool { kind == "limit" ? false : count >= goal }
    var progress: Double { goal > 0 ? min(1, Double(count) / Double(goal)) : 0 }
}

/// Everything the widgets need, written by the app and read by the widget extension.
struct WSnapshot: Codable {
    var day: String
    var habits: [WHabit]
    var streak: Int
    var accent: String
    var dark: Bool
    // Added for the gallery widgets. Optional so older snapshots still decode.
    var active: [String]? = nil      // ISO days this month with at least one tick
    var frozen: [String]? = nil      // ISO days saved by a streak freeze
    var nextTitle: String? = nil     // next timed item today
    var nextTime: String? = nil      // "HH:mm"
    var weekPct: Int? = nil          // 0-100, last 7 days
    var chalName: String? = nil
    var chalDay: Int? = nil
    var chalGoal: Int? = nil
    var freezes: Int? = nil

    var doneCount: Int { habits.filter { $0.done }.count }
    var left: Int { habits.count - doneCount }
    var nextUp: WHabit? { habits.first { !$0.done } }
    var pct: Int { habits.isEmpty ? 0 : Int((Double(doneCount) / Double(habits.count) * 100).rounded()) }
    /// Minutes until the next timed item, or nil.
    var minsToNext: Int? {
        guard let t = nextTime else { return nil }
        let parts = t.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let d = parts[0] * 60 + parts[1] - ((c.hour ?? 0) * 60 + (c.minute ?? 0))
        return d >= -20 ? max(0, d) : nil
    }

    static let sample = WSnapshot(
        day: HabitStore.today(),
        habits: [
            WHabit(id: "a", name: "morning meds", count: 1, goal: 1, unit: "", isBreak: false),
            WHabit(id: "b", name: "workout", count: 0, goal: 30, unit: "min", isBreak: false),
            WHabit(id: "c", name: "drink water", count: 3, goal: 8, unit: "glasses", isBreak: false),
            WHabit(id: "d", name: "brush teeth, night", count: 0, goal: 1, unit: "", isBreak: false)
        ],
        streak: 12, accent: "#F2B705", dark: true,
        active: (1...5).map { String(format: "%@-%02d", String(HabitStore.today().prefix(7)), $0) },
        nextTitle: "night routine", nextTime: "21:30", weekPct: 89,
        chalName: "30 days no sugar", chalDay: 12, chalGoal: 30, freezes: 2)
}

/// Shared storage. Both the app and the widget extension must have the
/// App Group below switched on in Signing & Capabilities.
enum HabitStore {
    static let group = "group.app.drops"
    private static let snapKey = "drops.snapshot"
    private static let pendingKey = "drops.pending"
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

    static func today() -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static func load() -> WSnapshot {
        guard let data = defaults.data(forKey: snapKey),
              var snap = try? JSONDecoder().decode(WSnapshot.self, from: data) else {
            return WSnapshot(day: today(), habits: [], streak: 0, accent: "#F2B705", dark: true)
        }
        // New day: show fresh, unticked habits even before the app is opened.
        if snap.day != today() {
            snap.day = today()
            snap.habits = snap.habits.map { var h = $0; h.count = 0; return h }
        }
        return snap
    }

    static func save(_ snap: WSnapshot) {
        if let data = try? JSONEncoder().encode(snap) { defaults.set(data, forKey: snapKey) }
    }

    /// Step size matches the web app: big goals move in bigger steps.
    static func step(_ h: WHabit) -> Int {
        if h.goal >= 100 { return Int(ceil(Double(h.goal) / 10)) }
        if h.goal >= 10 && !["glasses", "times", "servings", "things", "done", "blocks", "cups max"].contains(h.unit) {
            return Int(ceil(Double(h.goal) / 4))
        }
        return 1
    }

    /// Called by the widget button. Updates the snapshot and queues the change for the app.
    static func toggle(_ id: String) {
        var snap = load()
        guard let i = snap.habits.firstIndex(where: { $0.id == id }) else { return }
        var h = snap.habits[i]
        switch h.kind ?? "check" {
        case "limit": h.count += 1
        case "time": h.count = h.done ? 0 : h.goal
        default: h.count = h.done ? 0 : min(h.goal, h.count + (h.step ?? step(h)))
        }
        snap.habits[i] = h
        save(snap)
        var pending = defaults.dictionary(forKey: pendingKey) as? [String: Int] ?? [:]
        pending[id] = h.count
        defaults.set(pending, forKey: pendingKey)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// The app reads widget ticks once, then clears them.
    static func takePending() -> [String: Int] {
        let pending = defaults.dictionary(forKey: pendingKey) as? [String: Int] ?? [:]
        defaults.removeObject(forKey: pendingKey)
        return pending
    }
}
