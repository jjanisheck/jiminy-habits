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
        .background(alignment: .bottom) {
            DayRules(count: page.month.count)
                .frame(height: height)
                .overlay(alignment: .top) { Color.rule.frame(height: 1 / displayScale) }
                .overlay(alignment: .top) {
                    RoundedRectangle(cornerRadius: min(6, row * 0.24)).fill(Color.selection)
                        .frame(width: width + (compact ? 3 : 10), height: row)
                        .offset(y: CGFloat(day - 1) * row)
                }
                .allowsHitTesting(false)
        }
        .sheet(isPresented: $writing) {
            MemoryEditor(month: page.month, day: day, locked: locked, original: entries[day]?.text ?? "")
        }
        .onChange(of: page.habits.count) { old, new in
            group = new > old ? lastGroup : min(group, lastGroup)
        }
    }

    private var headingFont: Font { typeface.text(min(compact ? 13 : 20, top * 0.42), weight: 600) }
    private var dates: some View {
        let weekdays = page.month.weekdays
        let size = min(row * 0.84, compact ? 12 : 16)
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text("D").frame(width: weekdayWidth)
                Text("#").frame(width: dateWidth)
            }
            .font(headingFont).foregroundStyle(Color.muted)
            .frame(height: top).accessibilityHidden(true)
            ForEach(1...page.month.count, id: \.self) { date in
                Button { day = date } label: {
                    HStack(spacing: 0) {
                        Text(weekdays[date - 1]).font(typeface.text(size))
                            .frame(width: weekdayWidth)
                        Text(String(date)).font(typeface.text(size, weight: 700))
                            .frame(width: dateWidth)
                    }
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(height: row).contentShape(Rectangle())
                }
                .accessibilityLabel("\(page.month.name) \(date)").accessibilityIdentifier("date-\(date)")
                .accessibilityAddTraits(day == date ? .isSelected : [])
                .disabled(date > last)
            }
        }
    }

    private var memories: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text("Note").font(headingFont).foregroundStyle(Color.muted)
                    .lineLimit(1).minimumScaleFactor(0.7)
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
                    pill(done ? habit.tint : nil)
                }
                .disabled(locked || date > last)
                .accessibilityLabel("\(habit.name), \(page.month.name) \(date)")
                .accessibilityValue(done ? "Completed" : "Unchecked")
                .accessibilityIdentifier("mark-\(habit.name)-\(date)")
            }
        }
    }

    private func pill(_ tint: Color?) -> some View {
        let w = step * (compact ? 0.86 : 0.70)
        let h = min(row * 0.78, w * 0.98)
        return ZStack {
            if let tint {
                Capsule().fill(tint.gradient)
                    .overlay { Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.8) }
                Image(systemName: "checkmark")
                    .font(.system(size: min(w, h) * 0.7, weight: .heavy))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.18), radius: 0.7, y: 0.5)
            } else {
                Capsule().fill(.white.opacity(0.11))
                    .overlay { Capsule().strokeBorder(Color(hex: 0x8B95CB).opacity(0.34), lineWidth: 1) }
            }
        }
        .frame(width: w, height: h)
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
            ForEach(1...page.month.count, id: \.self) { _ in pill(nil).opacity(0.58) }
        }
    }
}

// Draw a single, pixel-aligned rule per row in the table and each plot.
struct DayRules: View {
    let count: Int
    @Environment(\.displayScale) private var scale
    var body: some View {
        Canvas { context, size in
            var path = Path()
            for day in 1...count {
                let y = (CGFloat(day) * size.height / CGFloat(count) * scale).rounded() / scale
                path.addRect(.init(x: 0, y: y - 1 / scale, width: size.width, height: 1 / scale))
            }
            context.fill(path, with: .color(Color(hex: 0x878AB9).opacity(0.28)), style: FillStyle(antialiased: false))
        }
        .allowsHitTesting(false)
    }
}
