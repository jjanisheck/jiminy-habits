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
    @AppStorage("journalTypeface") private var typeface = JournalTypeface.atkinson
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
            // Navigation stacks can briefly propose zero width during transitions.
            let width = min(max(260, proxy.size.width), 1480)
            let compact = width < 620
            #if os(iOS)
            let portrait = compact && proxy.size.height > width
            #else
            let portrait = false
            #endif
            let margin: CGFloat = portrait ? 10 : (compact ? 16 : (width < 880 ? 26 : 42))
            let leading: CGFloat = hasSideInset ? (barEdge == .leading ? 2 : 8) : margin
            let trailing: CGFloat = hasSideInset ? (barEdge == .trailing ? 2 : 8) : margin
            let usable = width - leading - trailing
            let graphWidth = usable / 3
            // The controls and the rotated names share one shallow illustrated header.
            let headerHeight = actionHeight + DatesDown.labelHeight(for: usable - graphWidth)
            let available = proxy.size.height - headerHeight - 4
            ScrollView {
                ZStack(alignment: .top) {
                    heading(width: usable, height: headerHeight)
                    MonthContent(month: month, today: today, revisions: revisions,
                                 width: usable, height: max(available, portrait ? 390 : 440),
                                 edit: { editor = Draft(habit: $0, month: month) },
                                 add: newHabit, failure: $failure)
                        .id(month)
                        .padding(.top, actionHeight)
                }
            }
            .scrollIndicators(.hidden)
            .padding(.leading, leading)
            .padding(.trailing, trailing)
            .frame(width: width)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topTrailing) {
                actions(width: usable).padding(.trailing, hasSideInset ? trailing : 10)
            }
        }
        .background { Parchment() }
        .environment(\.journalTypeface, typeface)
        .font(.reader(18))
        .foregroundStyle(Color.ink)
        .buttonStyle(.plain)
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .tint(Color.sepia)
        .sheet(item: $editor) { draft in
            HabitEditor(draft: draft).preferredColorScheme(.light)
        }
        .sheet(isPresented: $aboutCloud) {
            JournalSettings(typeface: $typeface, cloudIcon: cloudIcon)
                .preferredColorScheme(.light)
        }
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
        let small = width < 960
        // On very narrow windows, use the empty space above the note column
        // for the logo so the month and year still have an entire line.
        let stacked = width < 330
        let logoSize: CGFloat = stacked ? 38 : (small ? min(62, width * 0.15) : 76)
        let titleInset: CGFloat = stacked ? 0 : logoSize + (small ? 4 : 10)
        let titleEnd = small ? width - controlWidth(width) - 5 : width * 0.275
        return ZStack(alignment: .topLeading) {
            Image("Brand")
                .resizable().scaledToFit()
                .frame(width: logoSize, height: logoSize)
                .colorInvert().hueRotation(.degrees(180)).contrast(1.18)
                .drawingGroup(opaque: true).blendMode(.multiply)
                .frame(height: height, alignment: stacked ? .bottom : .center)
                .accessibilityLabel("Jiminy")
            MonthCaption(name: month.name, year: String(month.year), compact: small)
                .frame(width: titleEnd - titleInset, height: small ? actionHeight : height, alignment: .leading)
                .padding(.leading, titleInset)
        }
        .frame(width: width, height: height, alignment: .leading)
        .background {
            MonthArt(month: month.number)
                .grayscale(1).colorInvert().contrast(1.08)
                .opacity(0.82).blendMode(.multiply)
        }
        .overlay(alignment: .bottom) { Color.rule.frame(height: 1) }
    }

    #if os(iOS)
    private let actionHeight: CGFloat = 40
    #else
    private let actionHeight: CGFloat = 36
    #endif

    private func controlWidth(_ width: CGFloat) -> CGFloat {
        width < 300 ? 132 : 164
    }

    private func actions(width: CGFloat) -> some View {
        let buttonWidth: CGFloat = width < 300 ? 34 : 44
        let arrowWidth = controlWidth(width) / 2 - buttonWidth
        return HStack(spacing: 0) {
            arrow(-1, width: arrowWidth)
            arrow(1, width: arrowWidth)
            if locked {
                Text("Locked").font(.reader(12, weight: 600))
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .frame(width: buttonWidth, height: 26)
                    .background(Color.paper.opacity(0.9), in: Capsule())
            } else {
                Button(action: newHabit) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.paper)
                        .frame(width: 30, height: 30).background(Color.sepia, in: Circle())
                        .frame(width: buttonWidth, height: actionHeight).contentShape(Rectangle())
                }
                .keyboardShortcut("n").accessibilityLabel("Add habit").help("Add habit")
            }
            Button { aboutCloud = true } label: {
                Image(systemName: cloudIcon)
                    .font(.system(size: 17))
                    .foregroundStyle(Color.ink)
                    .frame(width: 30, height: 30).background(Color.panel, in: Circle())
                    .frame(width: buttonWidth, height: actionHeight).contentShape(Rectangle())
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

    private func arrow(_ direction: Int, width: CGFloat) -> some View {
        let disabled = direction < 0 ? month <= first : !locked
        return Button { moveMonth(direction) } label: {
            Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                .font(.system(size: 12, weight: .semibold)).frame(width: 28, height: 28)
                .background(Color.paper.opacity(0.88), in: Circle())
                .overlay { Circle().strokeBorder(Color.rule, lineWidth: 1) }
                .frame(width: width, height: actionHeight).contentShape(Rectangle())
        }.disabled(disabled).opacity(disabled ? 0.62 : 1)
            .accessibilityLabel(direction < 0 ? "Previous month" : "Next month")
    }
}

struct MonthCaption: View {
    @Environment(\.journalTypeface) private var typeface
    let name: String
    let year: String
    let compact: Bool

    var body: some View {
        // Measure the complete pair before choosing a size. An ellipsized
        // month would otherwise count as a successful fit.
        ViewThatFits(in: .horizontal) {
            if !compact {
                pair(40, 21).fixedSize()
                pair(34, 19).fixedSize()
                pair(29, 17).fixedSize()
            }
            pair(26, 15).fixedSize()
            pair(23, 14).fixedSize()
            pair(20, 13).fixedSize()
            pair(17, 12).fixedSize()
            pair(15, 11).minimumScaleFactor(0.2)
        }
        .lineLimit(1)
    }

    private func pair(_ size: CGFloat, _ yearSize: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: size * 0.27) {
            Text(verbatim: name).font(typeface.month(size))
                .tracking(typeface == .handwriting ? 0 : -size * 0.025)
                .accessibilityIdentifier("month-title")
            Text(verbatim: year).font(typeface.text(yearSize, weight: 500))
                .foregroundStyle(Color.muted)
                .fixedSize()
                .accessibilityIdentifier("month-year")
        }
    }
}

private struct MonthContent: View {
    @Environment(\.modelContext) private var context
    @Query private var marks: [Mark]
    @Environment(\.displayScale) private var displayScale
    @Query private var memories: [DayMemory]
    @Query private var scoreEdits: [DailyScoreEdit]
    @State private var selected: Int?
    let month: Month
    let today: JournalDay
    let revisions: [Revision]
    let width: CGFloat
    let height: CGFloat
    let edit: (Habit) -> Void
    let add: () -> Void
    @Binding var failure: String?

    init(month: Month, today: JournalDay, revisions: [Revision],
         width: CGFloat, height: CGFloat,
         edit: @escaping (Habit) -> Void, add: @escaping () -> Void, failure: Binding<String?>) {
        self.month = month
        self.today = today
        self.revisions = revisions
        self.width = width
        self.height = height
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
            HabitGrid(page: page, today: today, width: gridWidth, height: height,
                      day: day, entries: entries, edit: edit, add: add) { habit, date, value in
                do { try Journal(context: context, month: month).set(habit, day: date, done: value) }
                catch { failure = error.localizedDescription }
            }
            ScoreGraphs(month: month, scores: scores, last: last, locked: locked, day: day,
                        width: graphWidth, height: height, labelHeight: DatesDown.labelHeight(for: gridWidth))
        }
        .frame(width: width)
        .background(alignment: .bottom) { dayLines(day.wrappedValue) }
        .onChange(of: last) { selected = nil }
    }

    // Draw one rule per day across the entire row. Snap to physical pixels so
    // fractional row heights never give adjacent rules different weights.
    private func dayLines(_ day: Int) -> some View {
        let row = height / CGFloat(month.count)
        let thickness = max(1, (displayScale * 0.65).rounded()) / displayScale
        return Canvas { context, size in
            let selected = CGRect(x: 0, y: CGFloat(day - 1) * row, width: size.width, height: row)
            context.fill(Path(selected), with: .color(.wash))
            var lines = Path()
            for date in 1...month.count {
                let y = (CGFloat(date) * row * displayScale).rounded() / displayScale
                lines.addRect(CGRect(x: 0, y: y - thickness, width: size.width, height: thickness))
            }
            context.fill(lines, with: .color(.rule), style: FillStyle(antialiased: false))
        }
        .frame(height: height)
        .allowsHitTesting(false)
    }
}
