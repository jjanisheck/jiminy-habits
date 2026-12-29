import SwiftUI

struct HabitGrid: View {
    @Environment(\.journalTypeface) private var typeface
    let page: Page
    let today: JournalDay
    let width: CGFloat
    let height: CGFloat
    let labelHeight: CGFloat
    @Binding var day: Int
    let entries: [Int: DayMemory]
    let edit: (Habit) -> Void
    let add: () -> Void
    let toggle: (Habit, Int, Bool) -> Void

    @State private var checklist = false

    var body: some View {
        let locked = page.month != today.month
        let last = locked ? page.month.count : today.day
        DatesDown(page: page, width: width, height: height, top: labelHeight, day: $day,
                  last: last, locked: locked, entries: entries, edit: edit, add: add) { habit, date in
            day = date
            #if os(iOS)
            checklist = true
            #else
            toggle(habit, date, !page.days(habit).contains(date))
            #endif
        }
        .sheet(isPresented: $checklist) { checklistView(last: last) }
    }

    private func checklistView(last: Int) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(page.month.name) \(day)").font(typeface.heading(26))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Button("Done") { checklist = false }.buttonStyle(ActionStyle())
            }
            HStack {
                Button { day -= 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 40) }
                    .disabled(day == 1).accessibilityLabel("Previous day")
                Spacer()
                Button { day += 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 40) }
                    .disabled(day >= last).accessibilityLabel("Next day")
            }
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(page.habits) { habit in
                        let done = page.days(habit).contains(day)
                        Button { toggle(habit, day, !done) } label: {
                            HStack(spacing: 12) {
                                HabitIcon(habit: habit)
                                Text(habit.name).multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: done ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(done ? habit.tint : Color.muted).font(.title2)
                            }.frame(minHeight: 47).contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("check-\(habit.name)")
                        .accessibilityValue(done ? "Completed" : "Unchecked")
                    }
                }
            }
        }
        .padding(18).font(typeface.text(20)).buttonStyle(.plain).foregroundStyle(Color.ink)
        .background { PanelBackground() }.preferredColorScheme(.dark)
        #if os(macOS)
        .frame(width: 380, height: 550)
        #endif
    }
}
