import SwiftUI

struct DatesDown: View {
    @Environment(\.journalTypeface) private var typeface
    @Environment(\.displayScale) private var displayScale
    let page: Page
    let width: CGFloat
    let height: CGFloat
    let top: CGFloat
    @Binding var day: Int
    let last: Int
    let locked: Bool
    let entries: [Int: DayMemory]
    let edit: (Habit) -> Void
    let add: () -> Void
    let check: (Habit, Int) -> Void

    @State private var group = 0
    @State private var writing = false

    static let rowTextScale: CGFloat = 0.8

    static func labelHeight(for width: CGFloat, short: Bool) -> CGFloat {
        short ? 29 : min(60, max(37, width * 0.06))
    }

    private let capacity = Habit.palette.count
    private var compact: Bool { width < 450 }
    private var lastGroup: Int { max(0, page.habits.count - 1) / capacity }
    private var slots: Int { min(capacity, max(6, page.habits.count - group * capacity)) }
    private var weekdayWidth: CGFloat { compact ? 14 : min(37, max(22, width * 0.035)) }
    private var dateWidth: CGFloat { compact ? 21 : min(60, max(32, width * 0.055)) }
    private var step: CGFloat {
        let share: CGFloat = slots == 6 ? 0.46 : 0.51
        return width * (compact ? share + 0.055 : share) / CGFloat(slots)
    }
    private var memoryWidth: CGFloat { width - weekdayWidth - dateWidth - CGFloat(slots) * step }
    private var row: CGFloat { height / CGFloat(page.month.count) }
    private var inset: CGFloat { compact ? 3 : min(20, width * 0.019) }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            dates
            memories
            ForEach(0..<slots, id: \.self) { slot in
                let index = group * capacity + slot
                if page.habits.indices.contains(index) { column(page.habits[index]) }
                else { emptyColumn }
            }
        }
        .frame(width: width, height: height + top)
        .background(alignment: .top) {
            RoundedRectangle(cornerRadius: min(6, row * 0.24)).fill(Color.selection)
                .frame(width: width + (compact ? 3 : 10), height: row)
                .offset(y: top + CGFloat(day - 1) * row)
        }
        .background(alignment: .bottomTrailing) {
            HStack(spacing: 0) {
                ForEach(0..<slots, id: \.self) { slot in
                    Color(hex: ScoreScale.habitBand(at: slot, count: slots))
                        .frame(width: step)
                }
            }
            .frame(height: height)
        }
        .overlay(alignment: .bottom) {
            DayRules(count: page.month.count, habitColumns: slots, columnWidth: step)
                .frame(height: height)
                .overlay(alignment: .top) { Color.rule.frame(height: 1 / displayScale) }
                .allowsHitTesting(false)
        }
        .sheet(isPresented: $writing) {
            MemoryEditor(month: page.month, day: day, locked: locked, original: entries[day]?.text ?? "")
        }
        .onChange(of: page.habits.count) { old, new in
            group = new > old ? lastGroup : min(group, lastGroup)
        }
    }

    private var dates: some View {
        let weekdays = page.month.weekdays
        let size = min(row * 0.84, compact ? 12 : 16) * Self.rowTextScale
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ColumnHeading(title: "D", weight: 400).frame(width: weekdayWidth)
                ColumnHeading(title: "#", weight: 400).frame(width: dateWidth)
            }
            .frame(height: top).accessibilityHidden(true)
            ForEach(1...page.month.count, id: \.self) { date in
                Button { day = date } label: {
                    HStack(spacing: 0) {
                        Text(weekdays[date - 1]).frame(width: weekdayWidth)
                        Text(String(date)).frame(width: dateWidth)
                    }
                    .font(typeface.text(size, weight: 400))
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(height: row).contentShape(Rectangle())
                }
                .buttonStyle(DateButtonStyle())
                .accessibilityLabel("\(page.month.name) \(date)").accessibilityIdentifier("date-\(date)")
                .accessibilityAddTraits(day == date ? .isSelected : [])
                .disabled(date > last)
            }
        }
    }

    // Keep future dates readable in the same gray while their buttons are disabled.
    private struct DateButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.foregroundStyle(Color.columnLabel)
                .opacity(configuration.isPressed ? 0.7 : 1)
        }
    }

    private var memories: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ColumnHeading(title: "NOTE")
                Spacer(minLength: 0)
                if lastGroup > 0 {
                    Button { group = group == lastGroup ? 0 : group + 1 } label: {
                        Image(systemName: group == lastGroup ? "chevron.left" : "chevron.right")
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.accent)
                            .frame(width: min(40, memoryWidth * 0.4), height: top).contentShape(Rectangle())
                    }
                    .accessibilityLabel(group == lastGroup ? "First habits" : "More habits")
                }
            }
            .padding(.leading, inset)
            .frame(width: memoryWidth, height: top)
            ForEach(1...page.month.count, id: \.self) { date in
                MemoryRow(month: page.month, date: date, text: entries[date]?.text ?? "",
                          selected: date == day, writable: !locked && date <= last,
                          compact: compact, height: row) {
                    day = date
                    writing = true
                }
                .padding(.leading, inset)
                .padding(.trailing, compact ? 3 : 8)
                .frame(width: memoryWidth, height: row)
            }
        }
    }

    private var tileWidth: CGFloat { step * (compact ? 0.91 : 0.79) }
    private var tileHeight: CGFloat { min(top * 0.82, tileWidth * 1.22) }

    private func column(_ habit: Habit) -> some View {
        let completed = page.days(habit)
        return VStack(spacing: 0) {
            Button { edit(habit) } label: {
                HabitIcon(habit: habit, size: tileHeight, width: tileWidth)
                    .frame(width: step, height: top).contentShape(Rectangle())
            }
            .disabled(locked).accessibilityIdentifier("habit-\(habit.name)")
            .accessibilityLabel(habit.name).help(habit.name)
            ForEach(1...page.month.count, id: \.self) { date in
                let done = completed.contains(date)
                Button { check(habit, date) } label: {
                    cell(done ? habit.tint : nil)
                }
                .disabled(locked || date > last)
                .accessibilityLabel("\(habit.name), \(page.month.name) \(date)")
                .accessibilityValue(done ? "Completed" : "Unchecked")
                .accessibilityIdentifier("mark-\(habit.name)-\(date)")
            }
        }
    }

    private func cell(_ tint: Color?) -> some View {
        ZStack {
            Color.clear
            if let tint {
                let size = min(step, row)
                let tick = Image(systemName: "checkmark")
                    .font(.system(size: size * 0.56, weight: .heavy))
                Rectangle().fill(tint.gradient)
                // Offset the dark edge upward to leave a thin highlight along the lower bevel.
                tick.foregroundStyle(.black.opacity(0.22))
                    .offset(y: -min(1, size * 0.045))
                tick.foregroundStyle(.white.opacity(0.10))
            }
        }
        .frame(width: step, height: row).contentShape(Rectangle())
    }

    private var emptyColumn: some View {
        VStack(spacing: 0) {
            if locked {
                Color.clear.frame(width: step, height: top)
            } else {
                Button(action: add) {
                    Image(systemName: "plus").font(.system(size: min(tileWidth * 0.64, tileHeight * 0.5)))
                        .foregroundStyle(Color.muted)
                        .frame(width: tileWidth, height: tileHeight)
                        .background(Color.panel, in: RoundedRectangle(cornerRadius: tileHeight * 0.26))
                        .frame(width: step, height: top).contentShape(Rectangle())
                }.accessibilityLabel("New habit").help("Add a habit")
            }
            Color.clear.frame(width: step, height: height)
        }
    }
}

// Draw shared boundaries once so neighboring fills meet without double borders.
struct DayRules: View {
    let count: Int
    var habitColumns = 0
    var columnWidth: CGFloat = 0
    @Environment(\.displayScale) private var scale
    var body: some View {
        Canvas { context, size in
            var path = Path()
            for day in 1...count {
                let y = (CGFloat(day) * size.height / CGFloat(count) * scale).rounded() / scale
                path.addRect(.init(x: 0, y: y - 1 / scale, width: size.width, height: 1 / scale))
            }
            for column in 0..<habitColumns {
                let x = ((size.width - CGFloat(column + 1) * columnWidth) * scale).rounded() / scale
                path.addRect(.init(x: x, y: 0, width: 1 / scale, height: size.height))
            }
            context.fill(path, with: .color(Color(hex: 0x878AB9).opacity(0.28)), style: FillStyle(antialiased: false))
        }
        .allowsHitTesting(false)
    }
}
