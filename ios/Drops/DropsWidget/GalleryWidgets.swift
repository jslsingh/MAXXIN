import WidgetKit
import SwiftUI
import AppIntents

// Gallery widgets: bold black and white tiles with the user's accent colour.
// They share DropsProvider and the snapshot the app writes.

private let black = Color.black
private let white = Color.white

private struct Tile<Content: View>: View {
    let dark: Bool
    @ViewBuilder var content: Content
    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .foregroundStyle(dark ? white : black)
    }
}

private func small(_ t: String, _ dark: Bool) -> some View {
    Text(t).font(.system(size: 11, weight: .semibold)).foregroundStyle((dark ? white : black).opacity(0.6))
}

// MARK: Up next

struct UpNextView: View {
    let s: WSnapshot
    var body: some View {
        let a = Color(hex: s.accent), m = s.minsToNext
        Tile(dark: true) {
            VStack(alignment: .leading, spacing: 2) {
                small(m == nil ? "up next" : "up next in", true)
                Text(m == nil ? "all clear" : m! < 1 ? "now" : m! < 60 ? "\(m!) mins" : "\(m! / 60)h \(m! % 60)m")
                    .font(.system(size: 22, weight: .black))
                Spacer()
                if let t = s.nextTime { small(t, true) }
                Text(s.nextTitle ?? "nothing timed left").font(.system(size: 15, weight: .heavy)).lineLimit(2)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(white: 0.15))
                        Capsule().fill(a).frame(width: g.size.width * CGFloat(max(0.08, 1 - Double(min(m ?? 0, 180)) / 180)))
                    }
                }.frame(height: 5).padding(.top, 6)
            }
        }
    }
}

// MARK: Today % with bars

struct TodayBarsView: View {
    let s: WSnapshot
    var body: some View {
        let a = Color(hex: s.accent)
        Tile(dark: false) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill").foregroundStyle(a).font(.system(size: 16))
                    Text("\(s.pct)%").font(.system(size: 28, weight: .black))
                }
                HStack(alignment: .bottom, spacing: 5) {
                    ForEach(s.habits.prefix(7)) { h in
                        GeometryReader { g in
                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 9).fill(Color(white: 0.91))
                                Rectangle().fill(a).frame(height: g.size.height * (h.kind == "limit" ? (h.count <= h.goal ? 1 : 0) : h.progress))
                            }.clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                    }
                }
                Text("\(s.doneCount) of \(s.habits.count) done today").font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(black.opacity(0.6)).frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: Single habit ring (tap to log)

struct HabitRingView: View {
    let s: WSnapshot
    var body: some View {
        let a = Color(hex: s.accent)
        Tile(dark: true) {
            if let h = s.habits.first(where: { !$0.done && $0.goal > 1 }) ?? s.habits.first {
                Button(intent: ToggleHabitIntent(habitID: h.id)) {
                    VStack(alignment: .leading, spacing: 2) {
                        small("habits", true)
                        Text(h.name).font(.system(size: 15, weight: .heavy)).lineLimit(2)
                        Text(h.done ? "done" : "\(max(0, h.goal - h.count)) \(h.unit.isEmpty ? "left" : h.unit + " left")")
                            .font(.system(size: 11, weight: .heavy)).foregroundStyle(a)
                        Spacer()
                        HStack { Spacer()
                            ZStack {
                                Circle().stroke(Color(white: 0.16), lineWidth: 6)
                                Circle().trim(from: 0, to: h.progress).stroke(a, style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                            }.frame(width: 50, height: 50)
                        }
                    }
                }.buttonStyle(.plain)
            } else { small("add a habit in maxxin", true) }
        }
    }
}

// MARK: Streak calendar

struct StreakCalendarView: View {
    let s: WSnapshot
    var body: some View {
        let a = Color(hex: s.accent), cal = Calendar.current, now = Date()
        let days = cal.range(of: .day, in: .month, for: now)?.count ?? 30, today = cal.component(.day, from: now)
        let prefix = String(HabitStore.today().prefix(7)), on = Set(s.active ?? []), fz = Set(s.frozen ?? [])
        let month = now.formatted(.dateTime.month(.wide).year()).lowercased()
        Tile(dark: true) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    Text("habit\nstreak").font(.system(size: 20, weight: .black)).lineSpacing(-2)
                    Spacer()
                    Text(month).font(.system(size: 10, weight: .heavy)).padding(.horizontal, 9).padding(.vertical, 5)
                        .background(Capsule().fill(Color(white: 0.12)))
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(1...days, id: \.self) { d in
                        let k = prefix + String(format: "-%02d", d)
                        let isOn = on.contains(k), isFz = fz.contains(k)
                        Text("\(d)").font(.system(size: 11, weight: .heavy))
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                            .background(Circle().fill(d == today ? white : isOn ? a : isFz ? Color(red: 0.07, green: 0.19, blue: 0.27) : Color(white: d > today ? 0.07 : 0.11)))
                            .foregroundStyle(d == today ? black : isOn ? black : Color(white: d > today ? 0.27 : 0.45))
                    }
                }
            }
        }
    }
}

// MARK: Challenge or streak goal

struct ChallengeView: View {
    let s: WSnapshot
    var body: some View {
        let a = Color(hex: s.accent)
        let name = s.chalName ?? (s.streak > 0 ? "\(s.streak) day streak" : "start your streak")
        let day = s.chalDay ?? s.streak
        let goal = s.chalGoal ?? ([3, 7, 14, 21, 30, 50, 66, 100, 150, 200, 365].first { $0 > s.streak } ?? s.streak + 7)
        Tile(dark: false) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Circle().fill(Color(white: 0.55)).frame(width: 40, height: 40)
                        .overlay(Image(systemName: "flame.fill").foregroundStyle(white))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(name).font(.system(size: 16, weight: .black)).lineLimit(1)
                        small(s.chalName == nil ? "next milestone · \(goal) days" : "challenge", false)
                    }
                    Spacer()
                    Circle().fill(a).frame(width: 9, height: 9)
                }
                Spacer()
                HStack { small("day \(day)", false); Spacer(); small("goal \(goal)", false) }
                GeometryReader { g in
                    let f = CGFloat(min(1, Double(day) / Double(max(1, goal))))
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(white: 0.9)).frame(height: 4)
                        Capsule().fill(black).frame(width: g.size.width * f, height: 4)
                        Circle().fill(black).frame(width: 14, height: 14).offset(x: g.size.width * f - 7)
                    }
                }.frame(height: 14)
            }
        }
    }
}

// MARK: Streak at risk

struct AtRiskView: View {
    let s: WSnapshot
    var body: some View {
        let a = Color(hex: s.accent), risk = s.left > 0
        Tile(dark: true) {
            VStack(alignment: .leading, spacing: 6) {
                Label(risk ? "streak at risk" : "maxxed today", systemImage: "flame.fill")
                    .font(.system(size: 12, weight: .heavy)).foregroundStyle(a)
                Spacer()
                Text(risk ? "\(s.left) left today" : "everything ticked. rest up.").font(.system(size: 12, weight: .semibold))
                RoundedRectangle(cornerRadius: 9).stroke(white, lineWidth: 2).frame(height: 30)
                    .overlay(alignment: .leading) {
                        GeometryReader { g in
                            RoundedRectangle(cornerRadius: 5).fill(a)
                                .frame(width: max(10, (g.size.width - 6) * CGFloat(s.pct) / 100)).padding(3)
                        }
                    }
            }
        }
    }
}

// MARK: Widget definitions

private struct GalleryBG: ViewModifier {
    let dark: Bool
    func body(content: Content) -> some View {
        content.containerBackground(for: .widget) { dark ? black : white }
    }
}

private func gallery<V: View>(_ kind: String, _ name: String, _ desc: String, _ fams: [WidgetFamily], dark: Bool,
                              @ViewBuilder _ view: @escaping (WSnapshot) -> V) -> some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: DropsProvider()) { e in view(e.snap).modifier(GalleryBG(dark: dark)) }
        .configurationDisplayName(name).description(desc).supportedFamilies(fams).contentMarginsDisabled()
}

struct UpNextWidget: Widget {
    var body: some WidgetConfiguration {
        gallery("MaxxinUpNext", "up next", "what's coming and how long until it.", [.systemSmall], dark: true) { UpNextView(s: $0).padding(14) }
    }
}
struct TodayBarsWidget: Widget {
    var body: some WidgetConfiguration {
        gallery("MaxxinToday", "today %", "how much of today is done.", [.systemSmall], dark: false) { TodayBarsView(s: $0).padding(14) }
    }
}
struct HabitRingWidget: Widget {
    var body: some WidgetConfiguration {
        gallery("MaxxinRing", "one habit", "tap to log your next glass, page or step.", [.systemSmall], dark: true) { HabitRingView(s: $0).padding(14) }
    }
}
struct StreakCalendarWidget: Widget {
    var body: some WidgetConfiguration {
        gallery("MaxxinCalendar", "habit streak", "your month at a glance.", [.systemLarge], dark: true) { StreakCalendarView(s: $0).padding(18) }
    }
}
struct ChallengeWidget: Widget {
    var body: some WidgetConfiguration {
        gallery("MaxxinChallenge", "challenge", "your challenge or next streak milestone.", [.systemMedium], dark: false) { ChallengeView(s: $0).padding(16) }
    }
}
struct AtRiskWidget: Widget {
    var body: some WidgetConfiguration {
        gallery("MaxxinRisk", "streak at risk", "a heads-up when the day isn't done.", [.systemSmall], dark: true) { AtRiskView(s: $0).padding(14) }
    }
}
