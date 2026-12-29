import SwiftUI
import SwiftData
import CoreData
import CloudKit

private extension EnvironmentValues {
    var journalToolbarEdge: HorizontalEdge? {
        #if os(iOS)
        if #available(iOS 27.1, *) { return toolbarVerticalEdge }
        #endif
        return nil
    }
}

struct Notebook: View {
    @Environment(\.journalToolbarEdge) private var barEdge
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("journalTypeface") private var typeface = JournalTypeface.fraunces
    @Query private var revisions: [Revision]
    @Query private var firstMemory: [DayMemory]
    @Query private var firstScore: [DailyScoreEdit]
    @State private var today = JournalDay()
    @State private var archive: Month?
    @State private var editor: Draft?
    @State private var aboutCloud = false
    @State private var failure: String?

    private var hasSideInset: Bool { barEdge != nil }
    private var cloudIcon: String {
        store.account == .available && store.syncError == nil ? "icloud" : "icloud.slash"
    }

    private var month: Month { archive ?? today.month }
    private var locked: Bool { month != today.month }
    init() {
        var first = FetchDescriptor<DayMemory>(sortBy: [SortDescriptor(\.month)])
        first.fetchLimit = 1
        _firstMemory = Query(first)
        var score = FetchDescriptor<DailyScoreEdit>(sortBy: [SortDescriptor(\.month)])
        score.fetchLimit = 1
        _firstScore = Query(score)
    }

    private var first: Month {
        let earliestHabit = revisions.map(\.month).min() ?? today.month.index
        let earliestRating = firstScore.first?.month ?? today.month.index
        return Month(index: min(today.month.index, earliestHabit, earliestRating, firstMemory.first?.month ?? today.month.index))
    }

    var body: some View {
        GeometryReader { proxy in
            let width = min(max(260, proxy.size.width), 2200)
            let short = proxy.size.height < 510
            let margin: CGFloat = width < 620 ? 9 : min(38, width * 0.016)
            let leading: CGFloat = hasSideInset ? (barEdge == .leading ? 2 : 8) : margin
            let trailing: CGFloat = hasSideInset ? (barEdge == .trailing ? 2 : 8) : margin
            let usable = width - leading - trailing
            let banner = short ? 40 : max(50, min(102, width * 0.061, proxy.size.height * 0.109))
            let labels = DatesDown.labelHeight(for: usable * 2 / 3, short: short)
            let bottom = short ? 4 : (width < 620 ? 6 : min(28, proxy.size.height * 0.03))
            let available = max(1, proxy.size.height - banner - labels - bottom)
            VStack(spacing: 0) {
                heading(width: usable, height: banner)
                    .padding(.leading, leading).padding(.trailing, trailing)
                    .frame(maxWidth: .infinity)
                    .background {
                        MonthArt(month: month.number, compact: width < 620)
                            .ignoresSafeArea(edges: [.horizontal, .top])
                    }
                MonthContent(month: month, today: today, revisions: revisions,
                             width: usable, height: available, labelHeight: labels,
                             edit: { editor = Draft(habit: $0, month: month) },
                             add: newHabit, failure: $failure)
                    .id(month)
                    .padding(.leading, leading).padding(.trailing, trailing)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background(Color.midnight.ignoresSafeArea())
        .font(typeface.text(18))
        .foregroundStyle(Color.ink)
        .buttonStyle(.plain)
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .tint(Color.accent)
        .sheet(item: $editor) { draft in
            HabitEditor(draft: draft).preferredColorScheme(.dark)
        }
        .sheet(isPresented: $aboutCloud) {
            JournalSettings(typeface: $typeface, cloudIcon: cloudIcon)
                .preferredColorScheme(.dark)
        }
        .environment(\.journalTypeface, typeface)
        .alert("Couldn’t save", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK") {}
        } message: { Text(failure ?? "") }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .active { refreshDay(); Task { await store.refresh() } }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshDay() }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in refreshDay() }
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in refreshDay() }
        .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
            Task { await store.refresh() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSPersistentCloudKitContainer.eventChangedNotification)) {
            store.handle($0)
        }
    }

    private func refreshDay() {
        let newDay = JournalDay()
        if newDay.month != today.month { archive = nil; editor = nil }
        today = newDay
    }

    private func newHabit() {
        let page = Page(month: month, revisions: revisions, marks: [])
        editor = Draft(newFor: month, color: page.nextColor)
    }

    private func heading(width: CGFloat, height: CGFloat) -> some View {
        let compact = width < 700
        let logoSide = min(height * 0.55, width * 0.084)
        let button = min(width < 345 ? 32 : (compact ? 38 : 64), height * 0.82)
        let controls = 4 * button
        let inset: CGFloat = compact ? 0 : 10
        let titleSpace = compact ? width - controls - logoSide - 12 : width - 2 * controls - 32
        let titleOffset = compact ? (logoSide - controls) / 2 : 0
        return HStack(spacing: 0) {
            JiminyMark()
                .frame(width: logoSide, height: logoSide)
                .padding(.leading, inset)
            Spacer(minLength: 0)
            actions(size: button)
        }
        .frame(width: width, height: height)
        .overlay {
            MonthCaption(name: month.name, year: String(month.year), size: min(46, height * 0.47))
                .frame(width: max(1, titleSpace))
                .offset(x: titleOffset)
                .allowsHitTesting(false)
        }
    }

    private func actions(size: CGFloat) -> some View {
        let side = min(size * 0.79, 48)
        return HStack(spacing: 0) {
            arrow(-1, size: size)
            arrow(1, size: size)
            if locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: side * 0.46)).foregroundStyle(Color.muted)
                    .frame(width: size, height: size)
                    .accessibilityLabel("Locked")
            } else {
                Button(action: newHabit) {
                    Image(systemName: "plus")
                        .font(.system(size: side * 0.5, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .frame(width: side, height: side).background(Color.action, in: Circle())
                        .frame(width: size, height: size).contentShape(Rectangle())
                }
                .keyboardShortcut("n").accessibilityLabel("Add habit").help("Add habit")
            }
            Button { aboutCloud = true } label: {
                Image(systemName: cloudIcon)
                    .font(.system(size: side * 0.55, weight: .medium))
                    .shadow(color: .black.opacity(0.55), radius: 2)
                    .frame(width: size, height: size).contentShape(Rectangle())
            }
            .accessibilityIdentifier("cloud-status")
            .accessibilityLabel("iCloud").accessibilityValue(store.status)
            .accessibilityHint("Check sync status and change the journal typeface")
            .help("iCloud and journal typeface")
            #if os(macOS)
            .keyboardShortcut(",")
            #endif
        }
    }

    private func moveMonth(_ direction: Int) {
        let target = month.offset(direction)
        guard target >= first, target <= today.month else { return }
        archive = target == today.month ? nil : target
    }

    private func arrow(_ direction: Int, size: CGFloat) -> some View {
        let disabled = direction < 0 ? month <= first : !locked
        let side = min(46, size * 0.76)
        return Button { moveMonth(direction) } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: side * 0.43, weight: .bold))
                .frame(width: side, height: side)
                .background(Color.midnight.opacity(0.6), in: Circle())
                .overlay { Circle().strokeBorder(.white.opacity(0.22), lineWidth: 1) }
                .frame(width: size, height: size).contentShape(Rectangle())
        }.disabled(disabled).opacity(disabled ? 0.74 : 1)
            .accessibilityLabel(direction < 0 ? "Previous month" : "Next month")
    }
}

struct MonthCaption: View {
    @Environment(\.journalTypeface) private var typeface
    let name: String
    let year: String
    let size: CGFloat

    var body: some View {
        ViewThatFits(in: .horizontal) {
            pair(size).fixedSize()
            pair(size * 0.87).fixedSize()
            pair(size * 0.74).fixedSize()
            pair(size * 0.63).fixedSize()
            pair(size * 0.54).minimumScaleFactor(0.5)
        }
        .lineLimit(1)
        .shadow(color: .black.opacity(0.48), radius: 3, y: 1)
    }

    private func pair(_ fontSize: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: fontSize * 0.27) {
            Text(verbatim: name).font(typeface.heading(fontSize))
                .accessibilityIdentifier("month-title")
            Text(verbatim: year)
                .font(typeface.heading(fontSize))
                .foregroundStyle(Color.accent)
                .accessibilityIdentifier("month-year")
        }
    }
}

private struct MonthContent: View {
    @Environment(\.modelContext) private var context
    @Query private var marks: [Mark]
    @Query private var memories: [DayMemory]
    @Query private var scoreEdits: [DailyScoreEdit]
    @State private var selected: Int?
    let month: Month
    let today: JournalDay
    let revisions: [Revision]
    let width: CGFloat
    let height: CGFloat
    let labelHeight: CGFloat
    let edit: (Habit) -> Void
    let add: () -> Void
    @Binding var failure: String?

    init(month: Month, today: JournalDay, revisions: [Revision],
         width: CGFloat, height: CGFloat, labelHeight: CGFloat,
         edit: @escaping (Habit) -> Void, add: @escaping () -> Void, failure: Binding<String?>) {
        self.month = month
        self.today = today
        self.revisions = revisions
        self.width = width
        self.height = height
        self.labelHeight = labelHeight
        self.edit = edit
        self.add = add
        _failure = failure
        let index = month.index
        _marks = Query(filter: #Predicate<Mark> { $0.month == index })
        _memories = Query(filter: #Predicate<DayMemory> { $0.month == index })
        _scoreEdits = Query(filter: #Predicate<DailyScoreEdit> { $0.month == index })
    }

    var body: some View {
        let page = Page(month: month, revisions: revisions, marks: marks)
        let locked = month != today.month
        let last = locked ? month.count : today.day
        let day = Binding(get: { min(selected ?? last, last) }, set: { selected = $0 })
        let entries = DayMemory.latest(memories)
        let graphWidth = width / 3
        let gridWidth = width - graphWidth
        let scores = MonthScores(month: month, edits: scoreEdits)
        HStack(alignment: .bottom, spacing: 0) {
            HabitGrid(page: page, today: today, width: gridWidth, height: height, labelHeight: labelHeight,
                      day: day, entries: entries, edit: edit, add: add) { habit, date, value in
                do { try Journal(context: context, month: month).set(habit, day: date, done: value) }
                catch { failure = error.localizedDescription }
            }
            ScoreGraphs(month: month, scores: scores, last: last, locked: locked, day: day,
                        width: graphWidth, height: height, labelHeight: labelHeight)
        }
        .frame(width: width)
        .environment(\.columnTitleHeight, min(labelHeight * 0.39, graphWidth < 220 ? 14 : 20))
        .onChange(of: last) { selected = nil }
    }
}
