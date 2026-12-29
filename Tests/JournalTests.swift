import XCTest
import SwiftData
import SwiftUI
import CoreText
@testable import Jiminy

final class JournalTests: XCTestCase {
    private let december = Month(index: 2026 * 12 + 11)
    private let habit = Habit(name: "Walk", symbol: "figure.walk", color: 1)

    func testBundledJournalFonts() throws {
        let pairs = JournalTypeface.allCases
        XCTAssertEqual(pairs.map(\.label), [
            "Fraunces + Figtree", "Bricolage Grotesque + Geist",
            "Newsreader + Instrument Sans", "Caprasimo + Sometype Mono"
        ])
        XCTAssertEqual(JournalTypeface(rawValue: "syne"), .caprasimo)
        XCTAssertEqual(pairs.compactMap { JournalTypeface(rawValue: $0.rawValue) }, pairs)
        XCTAssertNil(JournalTypeface(rawValue: "unknown"))
        for family in pairs.flatMap({ [$0.fonts.display, $0.fonts.body] }) {
            for weight: CGFloat in [400, 450, 500, 600, 650, 700] {
                let font = try XCTUnwrap(family.ctFont(size: 17, weight: weight))
                XCTAssertEqual(CTFontCopyFamilyName(font) as String, family.name)
                if family.name == "Caprasimo" {
                    XCTAssertEqual(CTFontCopyPostScriptName(font) as String, "Caprasimo-Regular")
                    XCTAssertFalse(CTFontGetSymbolicTraits(font).contains(.boldTrait))
                    continue
                }
                // Core Text omits the override when the requested weight is the font's default.
                let axes = try XCTUnwrap(CTFontCopyVariationAxes(font) as? [[String: Any]])
                let axis = try XCTUnwrap(axes.first { $0[kCTFontVariationAxisIdentifierKey as String] as? Int == 0x77676874 })
                let base = try XCTUnwrap(axis[kCTFontVariationAxisDefaultValueKey as String] as? NSNumber)
                let overrides = CTFontCopyVariation(font) as? [Int: NSNumber]
                XCTAssertEqual((overrides?[0x77676874] ?? base).doubleValue, Double(weight), family.name)
            }
        }
    }

    func testGregorianCalendarAndLocalBoundary() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2027-01-01T03:00:00Z"))
        let chicago = JournalDay(date, zone: try XCTUnwrap(TimeZone(identifier: "America/Chicago")))
        XCTAssertEqual(chicago.month, december)
        XCTAssertEqual(chicago.day, 31)
        XCTAssertEqual(JournalDay(date, zone: .gmt).month, december.offset(1))
        XCTAssertEqual(december.offset(1).year, 2027)
        XCTAssertEqual(december.offset(1).number, 1)
        XCTAssertEqual(december.offset(2).count, 28)
        XCTAssertEqual(december.offset(14).count, 29)
        XCTAssertEqual(december.offset(14).weekdays.count, 29)
        XCTAssertEqual(december.offset(-1).count, 30)
        XCTAssertEqual(december.count, 31)
        XCTAssertFalse(december.name.isEmpty)
    }

    func testCompactHeadingsLeaveExistingNamesIntact() {
        var old = habit
        old.name = "Drink water"
        XCTAssertEqual(old.columnName, "Water")
        XCTAssertEqual(old.name, "Drink water")
        old.name = "Walk outside"
        XCTAssertEqual(old.columnName, "Walk")
        old.name = "Morning yoga"
        XCTAssertEqual(old.columnName, "MorningYoga")
        XCTAssertEqual(habit.columnName, "Walk")
    }

    func testHabitColumnsShareTheScoreGraphBands() {
        for indices in [[0, 1, 2, 2, 3, 4], [0, 1, 1, 2, 3, 3, 4], [0, 1, 1, 2, 2, 3, 3, 4]] {
            let colors = indices.indices.map { ScoreScale.habitBand(at: $0, count: indices.count) }
            XCTAssertEqual(colors, indices.map { ScoreScale.bands[$0] })
        }
    }

    func testScoreColorsRunFromGreenAtFiveToRedAtOne() {
        let stops = ScoreScale.traceGradient.stops
        let colors = [0x42DD78, 0xB2E443, 0xFFDA32, 0xFF952B, 0xFF5055].map(Color.init(hex:))
        XCTAssertEqual(ScoreScale.values, [5, 4, 3, 2, 1])
        XCTAssertEqual(stops.map(\.color), colors)
        XCTAssertEqual(stops.map(\.location), [0, 0.25, 0.5, 0.75, 1])
    }

    func testDistinctHabitColorsAcrossDevicesAndGroups() {
        let records = (0..<17).map { index in
            let entry = Habit(name: "Habit\(index)", symbol: "star", color: 0)
            return Revision(entry, month: december, at: Date(timeIntervalSince1970: Double(index)))
        }
        let page = Page(month: december, revisions: records, marks: [])
        let reversed = Page(month: december, revisions: records.reversed(), marks: [])
        let next = Page(month: december.offset(1), revisions: records, marks: [])
        XCTAssertEqual(page.habits, reversed.habits)
        XCTAssertEqual(page.habits, next.habits)
        XCTAssertEqual(page.habits.map(\.color), Array(0..<17))
        XCTAssertEqual(Set(page.habits.map(\.tint)).count, 17)
        XCTAssertEqual(page.nextColor, 17)
        XCTAssertTrue(records.allSatisfy { $0.color == 0 })
    }

    func testColorsAfterEditsAndRemoval() {
        let start = Date()
        let first = Revision(habit, month: december, at: start)
        var renamed = habit
        renamed.name = "Hike"
        let second = Habit(name: "Read", symbol: "book", color: 1)
        let third = Habit(name: "Run", symbol: "star", color: 0)
        let records = [first, Revision(second, month: december, at: start.addingTimeInterval(1)),
                       Revision(third, month: december, at: start.addingTimeInterval(2)),
                       Revision(renamed, month: december, at: start.addingTimeInterval(3)),
                       Revision(third, month: december.offset(1), removed: true)]
        let page = Page(month: december, revisions: records, marks: [])
        XCTAssertEqual(page.habits.map(\.color), [1, 2, 0])
        XCTAssertEqual(page.nextColor, 3)
        let next = Page(month: december.offset(1), revisions: records, marks: [])
        XCTAssertEqual(next.habits.map(\.color), [1, 0])
        XCTAssertEqual(next.nextColor, 2)
    }

    func testScoresMergeByDayAndMetricAndRespectClears() {
        let time = Date()
        let edits = [
            DailyScoreEdit(.day, month: december, day: 1, value: 2, at: time),
            DailyScoreEdit(.sleep, month: december, day: 1, value: 5, at: time),
            DailyScoreEdit(.day, month: december, day: 1, value: nil, at: time.addingTimeInterval(1)),
            DailyScoreEdit(.day, month: december, day: 2, value: 3, at: time),
            DailyScoreEdit(.day, month: december, day: 2, value: 4, at: time),
            DailyScoreEdit(.sleep, month: december, day: 2, value: 8, at: time),
            DailyScoreEdit(.sleep, month: december, day: 32, value: 4, at: time),
            DailyScoreEdit(.sleep, month: december.offset(1), day: 1, value: 1, at: time)
        ]
        let scores = MonthScores(month: december, edits: edits)
        XCTAssertEqual(scores, MonthScores(month: december, edits: edits.reversed()))
        XCTAssertNil(scores[.day, 1])
        XCTAssertEqual(scores[.sleep, 1], 5)
        XCTAssertTrue([3, 4].contains(scores[.day, 2] ?? 0))
        XCTAssertNil(scores[.sleep, 2])
        XCTAssertNil(scores[.sleep, 32])
        let next = MonthScores(month: december.offset(1), edits: edits)
        XCTAssertNil(next[.day, 2])
        XCTAssertEqual(next[.sleep, 1], 1)
    }

    @MainActor
    func testDailyScoresUpgradeKeepsExistingJournalAndLegacyRatings() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let config = ModelConfiguration(url: dir.appending(path: "journal.store"), cloudKitDatabase: .none)
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-10T12:00:00Z"))
        do {
            let old = try ModelContainer(for: Revision.self, Mark.self, DayMemory.self, AssessmentEdit.self,
                                         configurations: config)
            let journal = Journal(context: old.mainContext, month: december, now: { date })
            try journal.save(habit)
            try journal.set(habit, day: 1, done: true)
            old.mainContext.insert(AssessmentEdit(month: december, slot: 0, name: "Fitness", score: 8))
            try journal.saveMemory("A walk", day: 1)
        }
        func open() throws -> ModelContainer {
            try ModelContainer(for: Revision.self, Mark.self, DayMemory.self, AssessmentEdit.self,
                               DailyScoreEdit.self, configurations: config)
        }
        do {
            let db = try open()
            let journal = Journal(context: db.mainContext, month: december, now: { date })
            XCTAssertEqual(try db.mainContext.fetchCount(FetchDescriptor<DailyScoreEdit>()), 0)
            try journal.rate(.day, day: 1, value: 5)
            try journal.rate(.sleep, day: 1, value: 2)
            XCTAssertThrowsError(try journal.rate(.day, day: 1, value: 0))
            XCTAssertThrowsError(try journal.rate(.sleep, day: 1, value: 6))
            XCTAssertThrowsError(try journal.rate(.day, day: 0, value: 4))
            XCTAssertThrowsError(try journal.rate(.sleep, day: 20, value: 5))
        }
        let reopened = try open()
        let context = reopened.mainContext
        let edits = try context.fetch(FetchDescriptor<DailyScoreEdit>())
        XCTAssertEqual(edits.count, 2)
        let scores = MonthScores(month: december, edits: edits)
        XCTAssertEqual(scores[.day, 1], 5)
        XCTAssertEqual(scores[.sleep, 1], 2)
        XCTAssertEqual(try context.fetch(FetchDescriptor<AssessmentEdit>()).first?.score, 8)
        XCTAssertEqual(try context.fetch(FetchDescriptor<DayMemory>()).first?.text, "A walk")
        XCTAssertEqual(try context.fetch(FetchDescriptor<Revision>()).first?.habit, habit)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Mark>()).first?.done, true)
    }

    @MainActor
    func testScoresLockAndResetAtLocalMidnight() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try ModelContainer(for: DailyScoreEdit.self, configurations: config)
        let calendar = Calendar(identifier: .gregorian)
        var now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59)))
        let journal = Journal(context: store.mainContext, month: december, now: { now })
        try journal.rate(.day, day: 31, value: 1)
        try journal.rate(.sleep, day: 31, value: 3)
        now.addTimeInterval(1)
        try journal.rate(.sleep, day: 31, value: nil)
        now.addTimeInterval(60)
        XCTAssertThrowsError(try journal.rate(.day, day: 31, value: nil))
        XCTAssertThrowsError(try journal.rate(.sleep, day: 31, value: 4))
        let edits = try store.mainContext.fetch(FetchDescriptor<DailyScoreEdit>())
        let previous = MonthScores(month: december, edits: edits)
        XCTAssertEqual(previous[.day, 31], 1)
        XCTAssertNil(previous[.sleep, 31])
        XCTAssertEqual(MonthScores(month: december.offset(1), edits: edits),
                       MonthScores(month: december.offset(1), edits: []))
    }

    func testHistoryAndSkippedMonths() {
        let old = Revision(habit, month: december)
        var changed = habit
        changed.name = "Long walk"
        changed.color = 4
        let renamed = Revision(changed, month: december.offset(1))
        let added = Habit(name: "Read", symbol: "book", color: 5)
        let second = Revision(added, month: december.offset(1))
        let removed = Revision(changed, month: december.offset(4), removed: true)
        let marks = [Mark(habit.id, month: december, day: 28, done: true)]
        func page(_ offset: Int) -> Page {
            Page(month: december.offset(offset), revisions: [removed, second, old, renamed], marks: marks)
        }
        XCTAssertTrue(page(-1).habits.isEmpty)
        XCTAssertEqual(page(0).habits, [habit])
        XCTAssertEqual(page(0).total, 1)
        XCTAssertEqual(page(1).habits, [changed, added])
        XCTAssertEqual(page(1).total, 0)
        XCTAssertEqual(page(3).habits, [changed, added])
        XCTAssertEqual(page(4).habits, [added])
        XCTAssertEqual(page(20).habits, [added])
    }

    func testIndependentOfflineEditsAndUndo() {
        let time = Date()
        let first = Mark(habit.id, month: december, day: 1, done: true, at: time)
        let undo = Mark(habit.id, month: december, day: 1, done: false, at: time.addingTimeInterval(1))
        let other = Mark(habit.id, month: december, day: 2, done: true, at: time)
        let revisions = [Revision(habit, month: december)]
        for order in [[first, undo, other], [other, undo, first, other]] {
            let page = Page(month: december, revisions: revisions, marks: order)
            XCTAssertEqual(page.total(on: 1), 0)
            XCTAssertEqual(page.total(on: 2), 1)
            XCTAssertEqual(page.total, 1)
        }
    }

    func testDailyGraphCountsOnlyCompletedHabitsThroughToday() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-04T12:00:00Z"))
        let today = JournalDay(date, zone: .gmt)
        let second = Habit(name: "Read", symbol: "book", color: 2)
        let revisions = [Revision(habit, month: december), Revision(second, month: december)]
        let marks = [
            Mark(habit.id, month: december, day: 1, done: true),
            Mark(second.id, month: december, day: 1, done: true),
            Mark(habit.id, month: december, day: 2, done: false, at: date),
            Mark(habit.id, month: december, day: 2, done: true, at: date.addingTimeInterval(-1)),
            Mark(second.id, month: december, day: 4, done: true)
        ]
        let page = Page(month: december, revisions: revisions, marks: marks)
        XCTAssertEqual(page.dailyCounts(asOf: today), [2, 0, 0, 1])
        let next = JournalDay(date.addingTimeInterval(31 * 86400), zone: .gmt)
        let history = page.dailyCounts(asOf: next)
        XCTAssertEqual(history.count, 31)
        XCTAssertEqual(history.reduce(0, +), page.total)
        let newPage = Page(month: next.month, revisions: revisions, marks: marks)
        XCTAssertEqual(newPage.dailyCounts(asOf: next), [0, 0, 0, 0])
        XCTAssertTrue(newPage.dailyCounts(asOf: today).isEmpty)
    }

    func testSimultaneousChangesResolveConsistently() {
        let time = Date()
        let a = Mark(habit.id, month: december, day: 1, done: true, at: time)
        let b = Mark(habit.id, month: december, day: 1, done: false, at: time)
        let revisions = [Revision(habit, month: december)]
        XCTAssertEqual(Page(month: december, revisions: revisions, marks: [a,b]).total,
                       Page(month: december, revisions: revisions, marks: [b,a]).total)
    }

    @MainActor
    func testMidnightLocksEveryWriteAndStartsBlankPage() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try ModelContainer(for: Revision.self, Mark.self, configurations: config)
        let context = store.mainContext
        let calendar = Calendar(identifier: .gregorian)
        var now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59)))
        let journal = Journal(context: context, month: december, now: { now })
        var empty = habit
        empty.name = " \n "
        XCTAssertThrowsError(try journal.save(empty))
        try journal.save(habit)
        try journal.set(habit, day: 31, done: true)
        now.addTimeInterval(60)
        XCTAssertThrowsError(try journal.save(habit))
        XCTAssertThrowsError(try journal.save(habit, removed: true))
        XCTAssertThrowsError(try journal.set(habit, day: 1, done: true))
        XCTAssertThrowsError(try journal.set(habit, day: 31, done: false))
        let next = Journal(context: context, month: december.offset(1), now: { now })
        XCTAssertThrowsError(try next.set(habit, day: 2, done: true))
        XCTAssertThrowsError(try next.set(habit, day: 0, done: true))
        let revisions = try context.fetch(FetchDescriptor<Revision>())
        let marks = try context.fetch(FetchDescriptor<Mark>())
        XCTAssertEqual(revisions.count, 1)
        XCTAssertEqual(marks.count, 1)
        XCTAssertEqual(Page(month: december, revisions: revisions, marks: marks).total, 1)
        XCTAssertEqual(Page(month: next.month, revisions: revisions, marks: marks).total, 0)
        try next.set(habit, day: 1, done: true)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Mark>()), 2)
    }

    @MainActor
    func testMemoryIsIndependentOfHabitsAndLockedAtRollover() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let store = try ModelContainer(for: Revision.self, Mark.self, DayMemory.self, configurations: config)
        let context = store.mainContext
        let calendar = Calendar(identifier: .gregorian)
        var now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59)))
        let journal = Journal(context: context, month: december, now: { now })
        try journal.saveMemory("A hike", day: 1)
        try journal.saveMemory("A hike with Jo", day: 1)
        try journal.saveMemory("End of year", day: 31)
        XCTAssertThrowsError(try journal.saveMemory("Invalid", day: 0))
        XCTAssertThrowsError(try journal.saveMemory("Invalid", day: 32))
        try journal.save(habit)
        try journal.save(habit, removed: true)
        now.addTimeInterval(60)
        XCTAssertThrowsError(try journal.saveMemory("Changed", day: 1))
        let next = Journal(context: context, month: december.offset(1), now: { now })
        XCTAssertThrowsError(try next.saveMemory("Tomorrow", day: 2))
        try next.saveMemory(" New year ", day: 1)
        let records = try context.fetch(FetchDescriptor<DayMemory>())
        XCTAssertEqual(records.count, 3)
        let old = DayMemory.latest(records.filter { $0.month == december.index })
        XCTAssertEqual(old[1]?.text, "A hike with Jo")
        XCTAssertEqual(old[31]?.text, "End of year")
        XCTAssertEqual(records.first { $0.month == next.month.index }?.text, "New year")
        try next.saveMemory("", day: 1)
        XCTAssertEqual(records.first { $0.month == next.month.index }?.text, "")
    }

    @MainActor
    func testDiskPersistenceAcrossReopen() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let config = ModelConfiguration(url: dir.appending(path: "journal.store"), cloudKitDatabase: .none)
        do {
            let store = try ModelContainer(for: Revision.self, Mark.self, configurations: config)
            let journal = Journal(context: store.mainContext, month: JournalDay().month)
            try journal.save(habit)
            try journal.set(habit, day: 1, done: true)
        }
        // Upgrade a store created by the original two-model app.
        do {
            let upgraded = try ModelContainer(for: Revision.self, Mark.self, DayMemory.self, configurations: config)
            let journal = Journal(context: upgraded.mainContext, month: JournalDay().month)
            try journal.saveMemory("First day", day: 1)
        }
        let reopened = try ModelContainer(for: Revision.self, Mark.self, DayMemory.self, configurations: config)
        let memories = try reopened.mainContext.fetch(FetchDescriptor<DayMemory>())
        XCTAssertEqual(memories.map(\.text), ["First day"])
        let page = try Page(month: JournalDay().month,
                            revisions: reopened.mainContext.fetch(FetchDescriptor<Revision>()),
                            marks: reopened.mainContext.fetch(FetchDescriptor<Mark>()))
        XCTAssertEqual(page.habits, [habit])
        XCTAssertEqual(page.days(habit), [1])
    }
}
