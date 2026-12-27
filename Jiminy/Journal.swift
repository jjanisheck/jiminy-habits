import Foundation
import SwiftData

/// A Gregorian calendar month independent of time zone or daylight saving changes.
struct Month: Hashable, Comparable {
    let index: Int
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.index < rhs.index }
    func offset(_ amount: Int) -> Self { Month(index: index + amount) }
    var year: Int { index / 12 }
    var number: Int { index % 12 + 1 }
    private var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = .gmt
        result.locale = .autoupdatingCurrent
        return result
    }
    private var start: Date {
        calendar.date(from: DateComponents(year: year, month: number, day: 1))!
    }
    var name: String { calendar.standaloneMonthSymbols[number - 1] }
    var count: Int { calendar.range(of: .day, in: .month, for: start)!.count }
    var firstWeekday: Int { calendar.component(.weekday, from: start) }
    var weekdays: [String] {
        let first = firstWeekday - 1
        let symbols = calendar.veryShortWeekdaySymbols
        return (0..<count).map { symbols[(first + $0) % 7] }
    }
}

struct JournalDay: Equatable {
    let month: Month
    let day: Int

    init(_ date: Date = .now, zone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        month = Month(index: parts.year! * 12 + parts.month! - 1)
        day = parts.day!
    }
}

struct Habit: Identifiable, Equatable {
    let id: UUID
    var name: String
    var symbol: String
    var color: Int

    init(id: UUID = UUID(), name: String, symbol: String, color: Int) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.color = color
    }
}

// Each change is a new record so offline devices don't overwrite a whole month.
// The edit ID breaks ties when devices use identical timestamps.
@Model final class Revision {
    var editID: UUID = UUID()
    var written: Date = Date.now
    var month: Int = 0
    var habitID: UUID = UUID()
    var name: String = ""
    var symbol: String = ""
    var color: Int = 0
    var removed: Bool = false

    init(_ habit: Habit, month: Month, removed: Bool = false, at date: Date = .now) {
        habitID = habit.id
        name = habit.name
        symbol = habit.symbol
        color = habit.color
        self.month = month.index
        self.removed = removed
        written = date
    }

    var habit: Habit { Habit(id: habitID, name: name, symbol: symbol, color: color) }
}

@Model final class Mark {
    var editID: UUID = UUID()
    var written: Date = Date.now
    var month: Int = 0
    var habitID: UUID = UUID()
    var day: Int = 0
    var done: Bool = false

    init(_ id: UUID, month: Month, day: Int, done: Bool, at date: Date = .now) {
        habitID = id
        self.month = month.index
        self.day = day
        self.done = done
        written = date
    }
}

/// Per-day records keep a memory independent of habit edits and month rollover.
@Model final class DayMemory {
    var recordID: UUID = UUID()
    var written: Date = Date.now
    var month: Int = 0
    var day: Int = 0
    var text: String = ""

    init(month: Month, day: Int, text: String, at date: Date = .now) {
        self.month = month.index
        self.day = day
        self.text = text
        written = date
    }

    /// Two offline devices can create records for the same date. Break ties consistently.
    static func latest(_ records: [DayMemory]) -> [Int: DayMemory] {
        Dictionary(records.map { ($0.day, $0) }, uniquingKeysWith: { a, b in
            (a.written, a.recordID.uuidString) > (b.written, b.recordID.uuidString) ? a : b
        })
    }
}

/// Retained for existing SwiftData and iCloud stores. These monthly ratings are never daily scores.
@Model final class AssessmentEdit {
    var editID: UUID = UUID()
    var written: Date = Date.now
    var month: Int = 0
    var slot: Int = 0
    var name: String?
    var score: Int?

    init(month: Month, slot: Int, name: String? = nil, score: Int? = nil, at date: Date = .now) {
        self.month = month.index
        self.slot = slot
        self.name = name
        self.score = score
        written = date
    }
}

enum ScoreKind: String, CaseIterable {
    case day, sleep

    var title: String {
        switch self {
        case .day: "Day Rating"
        case .sleep: "Sleep Score"
        }
    }
}

/// A separate edit for each metric lets devices rate the same day independently.
/// Zero represents an explicit clear, so a delayed iCloud edit cannot restore it.
@Model final class DailyScoreEdit {
    var editID: UUID = UUID()
    var written: Date = Date.now
    var month: Int = 0
    var day: Int = 0
    var metric: String = ""
    var value: Int = 0

    init(_ kind: ScoreKind, month: Month, day: Int, value: Int?, at date: Date = .now) {
        self.month = month.index
        self.day = day
        metric = kind.rawValue
        self.value = value ?? 0
        written = date
    }
}

struct MonthScores: Equatable {
    private var values: [ScoreKind: [Int: Int]] = [:]

    init(month: Month, edits: [DailyScoreEdit]) {
        let days = 1...month.count
        let ordered = edits.filter { $0.month == month.index }.sorted {
            ($0.written, $0.editID.uuidString) < ($1.written, $1.editID.uuidString)
        }
        for edit in ordered {
            guard days.contains(edit.day), let kind = ScoreKind(rawValue: edit.metric),
                  (0...5).contains(edit.value) else { continue }
            values[kind, default: [:]][edit.day] = edit.value == 0 ? nil : edit.value
        }
    }

    subscript(_ kind: ScoreKind, _ day: Int) -> Int? { values[kind]?[day] }
}

struct Page {
    let month: Month
    let habits: [Habit]
    private var completed = [UUID: Set<Int>]()

    init(month: Month, revisions: [Revision], marks: [Mark]) {
        self.month = month
        // Effective dates preserve past names, colors and membership without a rollover job.
        let history = revisions.filter { $0.month <= month.index }.sorted {
            ($0.month, $0.written, $0.editID.uuidString) < ($1.month, $1.written, $1.editID.uuidString)
        }
        var order = [UUID]()
        var latest = [UUID: Revision]()
        for revision in history {
            if latest[revision.habitID] == nil { order.append(revision.habitID) }
            latest[revision.habitID] = revision
        }
        let active = order.compactMap { latest[$0] }.filter { !$0.removed }.map(\.habit)
        habits = Self.assignColors(active)

        for mark in marks.filter({ $0.month == month.index }).sorted(by: {
            ($0.written, $0.editID.uuidString) < ($1.written, $1.editID.uuidString)
        }) {
            if mark.done {
                completed[mark.habitID, default: []].insert(mark.day)
            } else {
                completed[mark.habitID]?.remove(mark.day)
            }
        }
    }

    // Resolve legacy duplicates and concurrent additions in the same order on every
    // device. Work on page copies so opening a month never rewrites its revisions.
    private static func assignColors(_ active: [Habit]) -> [Habit] {
        var result = active
        let count = Habit.palette.count
        for start in stride(from: 0, to: active.count, by: count) {
            let range = start..<min(start + count, active.count)
            var available = Array(start..<(start + count))
            var duplicates = [Int]()
            for index in range {
                let preferred = start + max(0, active[index].color) % count
                if let slot = available.firstIndex(of: preferred) {
                    result[index].color = available.remove(at: slot)
                } else {
                    duplicates.append(index)
                }
            }
            for (index, color) in zip(duplicates, available) { result[index].color = color }
        }
        return result
    }

    var nextColor: Int {
        let taken = Set(habits.map(\.color))
        return (0...habits.count).first { !taken.contains($0) } ?? habits.count
    }

    func days(_ habit: Habit) -> Set<Int> { completed[habit.id] ?? [] }
    func total(on day: Int) -> Int { habits.filter { days($0).contains(day) }.count }
    /// A zero means the day has arrived with no check-ins. Future days have no point.
    func dailyCounts(asOf today: JournalDay) -> [Int] {
        guard month <= today.month else { return [] }
        let lastDay = month == today.month ? today.day : month.count
        return (1...lastDay).map { total(on: $0) }
    }

    var total: Int { habits.reduce(0) { $0 + days($1).count } }
}

enum JournalError: LocalizedError {
    case locked, invalidDay, emptyName, invalidScore
    var errorDescription: String? {
        switch self {
        case .locked: return "The month has changed. Only the current month can be edited."
        case .invalidDay: return "Only dates through today can be edited."
        case .emptyName: return "Give the habit a name."
        case .invalidScore: return "Choose a score from 1 to 5, or clear the score."
        }
    }
}

@MainActor
struct Journal {
    let context: ModelContext
    let month: Month
    var now: () -> Date = { .now }

    func save(_ habit: Habit, removed: Bool = false) throws {
        let date = now()
        guard month == JournalDay(date).month else { throw JournalError.locked }
        var habit = habit
        habit.name = habit.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !habit.name.isEmpty else { throw JournalError.emptyName }
        context.insert(Revision(habit, month: month, removed: removed, at: date))
        try commit()
    }

    private func writableDate(day: Int) throws -> Date {
        let date = now()
        let today = JournalDay(date)
        guard month == today.month else { throw JournalError.locked }
        guard (1...today.day).contains(day) else { throw JournalError.invalidDay }
        return date
    }

    func saveMemory(_ text: String, day: Int) throws {
        let date = try writableDate(day: day)
        let index = month.index
        let records = try context.fetch(FetchDescriptor<DayMemory>(
            predicate: #Predicate { $0.month == index && $0.day == day }
        ))
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existing = DayMemory.latest(records)[day] {
            existing.text = value
            existing.written = date
        } else if !value.isEmpty {
            context.insert(DayMemory(month: month, day: day, text: value, at: date))
        }
        try commit()
    }

    func set(_ habit: Habit, day: Int, done: Bool) throws {
        let date = try writableDate(day: day)
        context.insert(Mark(habit.id, month: month, day: day, done: done, at: date))
        try commit()
    }

    func rate(_ kind: ScoreKind, day: Int, value: Int?) throws {
        let date = try writableDate(day: day)
        if let value, !(1...5).contains(value) { throw JournalError.invalidScore }
        context.insert(DailyScoreEdit(kind, month: month, day: day, value: value, at: date))
        try commit()
    }

    private func commit() throws {
        do { try context.save() }
        catch {
            context.rollback()
            throw error
        }
    }
}
