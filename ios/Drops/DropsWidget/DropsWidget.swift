import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline

struct DropsEntry: TimelineEntry {
    let date: Date
    let snap: WSnapshot
}

struct DropsProvider: TimelineProvider {
    func placeholder(in context: Context) -> DropsEntry { DropsEntry(date: .now, snap: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (DropsEntry) -> Void) {
        let snap = HabitStore.load()
        completion(DropsEntry(date: .now, snap: context.isPreview || snap.habits.isEmpty ? .sample : snap))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DropsEntry>) -> Void) {
        // Refresh at midnight so a new day starts unticked.
        let midnight = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
        // Refresh every 15 minutes for "up next", and always at midnight.
        let next = min(midnight, Date().addingTimeInterval(15 * 60))
        completion(Timeline(entries: [DropsEntry(date: .now, snap: HabitStore.load())], policy: .after(next)))
    }
}

// MARK: - Look

extension Color {
    init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

struct Palette {
    let accent: Color, ink: Color, muted: Color, bg: Color, line: Color, onAccent: Color
    init(_ s: WSnapshot) {
        accent = Color(hex: s.accent)
        ink = s.dark ? Color(white: 0.95) : Color(white: 0.12)
        muted = s.dark ? Color(white: 0.6) : Color(white: 0.42)
        bg = s.dark ? Color(red: 0.08, green: 0.08, blue: 0.11) : Color(red: 0.96, green: 0.95, blue: 0.98)
        line = s.dark ? Color(white: 0.2) : Color(white: 0.88)
        onAccent = s.accent.uppercased() == "#F2B705" ? Color(white: 0.1) : .white
    }
}

/// One tappable habit. A plain button bound to the intent, so ticking happens on the home screen.
struct HabitButton: View {
    let h: WHabit
    let p: Palette
    var compact = false

    var body: some View {
        Button(intent: ToggleHabitIntent(habitID: h.id)) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().stroke(h.done ? p.accent : p.muted.opacity(0.6), lineWidth: 1.6)
                    if h.done {
                        Circle().fill(p.accent)
                        Image(systemName: "checkmark").font(.system(size: 9, weight: .heavy)).foregroundStyle(p.onAccent)
                    } else if h.goal > 1 && h.count > 0 {
                        Circle().trim(from: 0, to: h.progress).stroke(p.accent, style: StrokeStyle(lineWidth: 2.2, lineCap: .round)).rotationEffect(.degrees(-90))
                    }
                }
                .frame(width: 20, height: 20)
                VStack(alignment: .leading, spacing: 1) {
                    Text(h.name)
                        .font(.system(size: compact ? 12 : 13, weight: .semibold))
                        .foregroundStyle(h.done ? p.muted : p.ink)
                        .strikethrough(h.done, color: p.muted)
                        .lineLimit(1)
                    if h.goal > 1 && !compact {
                        Text("\(h.count)/\(h.goal) \(h.unit)").font(.system(size: 10, weight: .medium)).foregroundStyle(p.muted)
                    }
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct Brand: View {
    let p: Palette
    var body: some View {
        HStack(spacing: 0) {
            Text("maxxin").font(.system(size: 12, weight: .black)).foregroundStyle(p.ink)
            Text(".").font(.system(size: 12, weight: .black)).foregroundStyle(p.accent)
        }
    }
}

// MARK: - Icons (line SF Symbols, matched by name like the app)

func symbol(for name: String) -> String {
    let n = name.lowercased()
    let map: [(String, String)] = [
        ("water", "drop"), ("read", "book"), ("page", "book"), ("workout", "dumbbell"), ("gym", "dumbbell"),
        ("walk", "figure.walk"), ("step", "figure.walk"), ("run", "figure.run"), ("cycl", "bicycle"), ("swim", "figure.pool.swim"),
        ("meditat", "wind"), ("breath", "wind"), ("sleep", "moon"), ("bed", "moon"), ("wake", "sun.max"),
        ("journal", "pencil"), ("write", "pencil"), ("phone", "iphone"), ("social", "iphone"), ("screen", "iphone"), ("gaming", "gamecontroller"),
        ("caffeine", "cup.and.saucer"), ("coffee", "cup.and.saucer"), ("med", "pills"), ("pill", "pills"), ("vitamin", "pills"),
        ("teeth", "mouth"), ("floss", "mouth"), ("smok", "nosign"), ("alcohol", "nosign"), ("sugar", "fork.knife"), ("eat", "fork.knife"),
        ("fruit", "carrot"), ("veg", "carrot"), ("spend", "dollarsign.circle"), ("money", "dollarsign.circle"),
        ("plan", "list.bullet"), ("priorit", "list.bullet"), ("inbox", "tray"), ("focus", "scope"), ("deep work", "scope"), ("study", "scope"),
        ("stretch", "figure.flexibility"), ("yoga", "figure.yoga"), ("learn", "graduationcap"), ("language", "character.bubble"),
        ("call", "phone"), ("practi", "music.note"), ("project", "laptopcomputer")
    ]
    return map.first { n.contains($0.0) }?.1 ?? "sparkle"
}

// MARK: - Square: 4 icons, no text

struct IconCell: View {
    let h: WHabit; let p: Palette
    var body: some View {
        Button(intent: ToggleHabitIntent(habitID: h.id)) {
            ZStack {
                Circle().fill(h.done ? p.accent : Color.white.opacity(0.14))
                if !h.done && h.goal > 1 && h.count > 0 {
                    Circle().trim(from: 0, to: h.progress).stroke(p.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90)).padding(1.5)
                }
                Image(systemName: symbol(for: h.name)).font(.system(size: 18, weight: .medium))
                    .foregroundStyle(h.done ? p.onAccent : p.ink)
            }
        }
        .buttonStyle(.plain)
    }
}

struct SquareView: View {
    let s: WSnapshot; let p: Palette
    var body: some View {
        let hs = Array(s.habits.prefix(4))
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow { cell(hs, 0); cell(hs, 1) }
            GridRow { cell(hs, 2); cell(hs, 3) }
        }
    }
    @ViewBuilder func cell(_ hs: [WHabit], _ i: Int) -> some View {
        if i < hs.count { IconCell(h: hs[i], p: p) } else { Circle().fill(Color.white.opacity(0.06)) }
    }
}

// MARK: - Rectangle: pills with icon + text

struct PillCell: View {
    let h: WHabit; let p: Palette
    var body: some View {
        Button(intent: ToggleHabitIntent(habitID: h.id)) {
            HStack(spacing: 7) {
                Image(systemName: symbol(for: h.name)).font(.system(size: 13, weight: .semibold))
                Text(h.name).font(.system(size: 12, weight: .bold)).lineLimit(1)
                Spacer(minLength: 0)
            }
            .foregroundStyle(h.done ? p.onAccent : p.ink)
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Capsule().fill(h.done ? p.accent : Color.white.opacity(0.14)))
        }
        .buttonStyle(.plain)
    }
}

struct RectView: View {
    let s: WSnapshot; let p: Palette
    var body: some View {
        let hs = Array(s.habits.prefix(4))
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow { pill(hs, 0); pill(hs, 1) }
            GridRow { pill(hs, 2); pill(hs, 3) }
        }
    }
    @ViewBuilder func pill(_ hs: [WHabit], _ i: Int) -> some View {
        if i < hs.count { PillCell(h: hs[i], p: p) } else { Capsule().fill(Color.white.opacity(0.06)) }
    }
}

struct CircularView: View {
    let s: WSnapshot
    var body: some View {
        Gauge(value: Double(s.doneCount), in: 0...Double(max(1, s.habits.count))) {
            Text("maxxin")
        } currentValueLabel: {
            Text("\(s.doneCount)").font(.system(size: 16, weight: .black))
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }
}

struct RectangularView: View {
    let s: WSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("maxxin.").font(.system(size: 13, weight: .black))
            Text(s.left == 0 ? "all done today" : "\(s.left) left today").font(.system(size: 12, weight: .semibold))
            if let n = s.nextUp { Text("next: \(n.name)").font(.system(size: 11)).lineLimit(1).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DropsWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: DropsEntry

    var body: some View {
        let s = entry.snap, p = Palette(s)
        Group {
            switch family {
            case .systemSmall: SquareView(s: s, p: p)
            case .systemMedium: RectView(s: s, p: p)
            case .accessoryCircular: CircularView(s: s)
            case .accessoryRectangular: RectangularView(s: s)
            case .accessoryInline: Text(s.left == 0 ? "maxxin · all done" : "maxxin · \(s.left) left")
            default: SquareView(s: s, p: p)
            }
        }
        .containerBackground(for: .widget) {
            ZStack {
                p.bg
                LinearGradient(colors: [Color.white.opacity(entry.snap.dark ? 0.16 : 0.55), Color.white.opacity(0.02)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [p.accent.opacity(0.22), .clear], center: .topTrailing, startRadius: 0, endRadius: 220)
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(entry.snap.dark ? 0.18 : 0.6), lineWidth: 1)
            }
        }
    }
}

// MARK: - Widget

struct DropsWidget: Widget {
    let kind = "DropsWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DropsProvider()) { DropsWidgetView(entry: $0) }
            .configurationDisplayName("maxxin.")
            .description("tap an icon to tick it. no need to open maxxin.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct DropsWidgets: WidgetBundle {
    var body: some Widget {
        DropsWidget()
        UpNextWidget()
        TodayBarsWidget()
        HabitRingWidget()
        StreakCalendarWidget()
        ChallengeWidget()
        AtRiskWidget()
    }
}

#Preview(as: .systemMedium) { DropsWidget() } timeline: { DropsEntry(date: .now, snap: .sample) }
