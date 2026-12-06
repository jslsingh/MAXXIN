import AppIntents
import WidgetKit

/// Runs when someone taps a habit on the widget (iOS 17+). No app launch needed.
struct ToggleHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Tick a habit"
    static var description = IntentDescription("Ticks a drops habit, or adds one step to it.")

    @Parameter(title: "Habit ID")
    var habitID: String

    init() {}
    init(habitID: String) { self.habitID = habitID }

    func perform() async throws -> some IntentResult {
        HabitStore.toggle(habitID)
        return .result()
    }
}
