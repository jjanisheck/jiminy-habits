import SwiftUI

struct DatesDown: View {
    @Environment(\.journalTypeface) private var typeface
    let page: Page
    let width: CGFloat
    let height: CGFloat
    @Binding var day: Int
    let last: Int
    let locked: Bool
    let entries: [Int: DayMemory]
    let edit: (Habit) -> Void
    let add: () -> Void
    let check: (Habit, Int) -> Void

    @State private var group = 0
    @State private var writing = false
    private static let compactWidth: CGFloat = 450
    static func labelHeight(for width: CGFloat) -> CGFloat {
        width < compactWidth ? 46 : 60
    }

    private let slots = Habit.palette.count
    private var compact: Bool { width < Self.compactWidth }
    private var dateWidth: CGFloat { compact ? 19 : 38 }
    private var step: CGFloat {
        let available = width - dateWidth
        let share: CGFloat = compact ? 0.60 : 0.54
        let preferred = min(48, max(row + 1.5, available * share / CGFloat(slots)))
        let minimumMemory = compact ? available * 0.36 : min(70, available * 0.34)
        return min(preferred, (available - minimumMemory) / CGFloat(slots))
    }
    private var memoryWidth: CGFloat { width - dateWidth - CGFloat(slots) * step }
    private var top: CGFloat { Self.labelHeight(for: width) }
    private var row: CGFloat { height / CGFloat(page.month.count) }
    private var gap: CGFloat { compact ? 1.3 : 2 }
    private var cellWidth: CGFloat { step - gap }
    private var cellHeight: CGFloat { row - gap }
    private var cellShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: min(4, cellHeight * 0.16), style: .continuous)
    }
    private var lastGroup: Int { max(0, page.habits.count - 1) / slots }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            memories
            ForEach(0..<slots, id: \.self) { slot in
                let index = group * slots + slot
                if page.habits.indices.contains(index) {
                    column(page.habits[index])
                } else {
                    emptyColumn
                }
            }
            dates
        }
        .frame(width: width, height: height + top)
        .background(alignment: .topTrailing) {
            LinearGradient(colors: [.clear, Color.paper.opacity(0.43), Color.paper.opacity(0.6)],
                           startPoint: .top, endPoint: .bottom)
                .frame(width: width - memoryWidth + 50, height: top)
                .mask {
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 50)
                        Color.black
                    }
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

    private var memories: some View {
        let inset: CGFloat = compact ? 5 : 14
        return VStack(spacing: 0) {
            Color.clear.frame(width: memoryWidth, height: top).allowsHitTesting(false)
            ForEach(1...page.month.count, id: \.self) { date in
                MemoryRow(month: page.month, date: date, text: entries[date]?.text ?? "",
                          selected: date == day, writable: !locked && date <= last,
                          compact: compact, height: row) {
                    day = date
                    writing = true
                }
                .padding(.horizontal, inset)
                .frame(width: memoryWidth, height: row)
            }
        }
    }

    private var dates: some View {
        VStack(spacing: 0) {
            ZStack {
                if lastGroup > 0 {
                    Button { group = group == lastGroup ? 0 : group + 1 } label: {
                        Image(systemName: group == lastGroup ? "chevron.left" : "chevron.right")
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.sepia)
                            .frame(width: dateWidth, height: top).contentShape(Rectangle())
                    }
                    .accessibilityLabel(group == lastGroup ? "First habits" : "More habits")
                }
            }.frame(width: dateWidth, height: top)
            ForEach(1...page.month.count, id: \.self) { date in
                Button { day = date } label: {
                    Text(String(date))
                        .font(typeface.text(min(row, compact ? 13 : 17), weight: 600))
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .foregroundStyle(day == date ? Color.sepia : Color.ink)
                        .frame(width: dateWidth, height: row).contentShape(Rectangle())
                }
                .accessibilityLabel("\(page.month.name) \(date)").accessibilityIdentifier("date-\(date)")
                .disabled(date > last).opacity(date > last ? 0.86 : 1)
            }
        }
    }

    private func column(_ habit: Habit) -> some View {
        let completed = page.days(habit)
        return VStack(spacing: 0) {
            Button { edit(habit) } label: {
                Text(habit.columnName)
                    .font(typeface.text(min(compact ? 13 : 17, step - 1), weight: 600))
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .frame(width: top - 6, alignment: .leading)
                    .rotationEffect(.degrees(-90))
                    .offset(y: -1.5)
                    .frame(width: step, height: top)
                    .foregroundStyle(habit.lettering).contentShape(Rectangle())
            }
            .disabled(locked).accessibilityIdentifier("habit-\(habit.name)")
            .accessibilityLabel(habit.name).help(habit.name)
            ForEach(1...page.month.count, id: \.self) { date in
                let done = completed.contains(date)
                Button { check(habit, date) } label: {
                    cellShape.fill(done ? habit.tint : habit.tint.opacity(0.09))
                        .overlay {
                            if !done {
                                cellShape.strokeBorder(date == day ? habit.lettering : habit.lettering.opacity(0.58),
                                                       lineWidth: date == day ? 1.2 : 0.7)
                            }
                        }
                        .frame(width: cellWidth, height: cellHeight)
                        .frame(width: step, height: row).contentShape(Rectangle())
                }
                .disabled(locked || date > last).opacity(date > last ? 0.72 : 1)
                .accessibilityLabel("\(habit.name), \(page.month.name) \(date)")
                .accessibilityValue(done ? "Completed" : "Unchecked")
                .accessibilityIdentifier("mark-\(habit.name)-\(date)")
            }
        }
    }

    private var emptyColumn: some View {
        VStack(spacing: 0) {
            if locked {
                Color.clear.frame(width: step, height: top)
            } else {
                Button(action: add) {
                    Image(systemName: "plus").font(.system(size: compact ? 11 : 15))
                        .foregroundStyle(Color.muted).padding(.bottom, 9)
                        .frame(width: step, height: top, alignment: .bottom).contentShape(Rectangle())
                }.accessibilityLabel("New habit").help("Add a habit")
            }
            ForEach(1...page.month.count, id: \.self) { _ in
                cellShape.strokeBorder(Color.rule, lineWidth: 0.8)
                    .frame(width: cellWidth, height: cellHeight).frame(width: step, height: row)
            }
        }
    }
}
