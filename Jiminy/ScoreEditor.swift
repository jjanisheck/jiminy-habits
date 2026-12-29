import SwiftUI
import SwiftData

struct ScoreEditor: View {
    @Environment(\.journalTypeface) private var typeface
    let month: Month
    @Binding var day: Int
    let last: Int
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var edits: [DailyScoreEdit]
    @State private var failure: String?

    init(month: Month, day: Binding<Int>, last: Int) {
        self.month = month
        _day = day
        self.last = last
        let index = month.index
        _edits = Query(filter: #Predicate<DailyScoreEdit> { $0.month == index })
    }

    var body: some View {
        let scores = MonthScores(month: month, edits: edits)
        VStack(spacing: 14) {
            HStack(spacing: 2) {
                Button { day -= 1 } label: {
                    Image(systemName: "chevron.left").frame(width: 40, height: 44)
                }.disabled(day == 1).accessibilityLabel("Previous day")
                Text("\(month.name) \(day)").font(typeface.heading(24)).lineLimit(1).minimumScaleFactor(0.65)
                Button { day += 1 } label: {
                    Image(systemName: "chevron.right").frame(width: 40, height: 44)
                }.disabled(day == last).accessibilityLabel("Next day")
                Spacer(minLength: 0)
                Button("Done") { dismiss() }.buttonStyle(ActionStyle()).keyboardShortcut(.defaultAction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(ScoreKind.allCases, id: \.self) { kind in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(kind.title)
                            HStack(spacing: 6) {
                                ForEach(ScoreScale.values, id: \.self) { score in
                                    choice(kind, value: score, selected: scores[kind, day] == score)
                                }
                            }
                        }
                    }
                    Text("5 is best. Tap the selected score again to clear it.")
                        .foregroundStyle(Color.muted).font(typeface.text(16))
                    if let failure { Text(failure).foregroundStyle(Color.warning) }
                }
            }
        }
        .padding(18).font(typeface.text(20)).buttonStyle(.plain)
        .foregroundStyle(Color.ink).background { PanelBackground() }
        #if os(macOS)
        .frame(width: 396, height: 345)
        #else
        .presentationDetents([.height(350), .large])
        #endif
    }

    private func choice(_ kind: ScoreKind, value: Int, selected: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8)
        return Button {
            do {
                try Journal(context: context, month: month).rate(kind, day: day, value: selected ? nil : value)
                failure = nil
            } catch { failure = error.localizedDescription }
        } label: {
            Text(String(value)).font(typeface.text(24, weight: 500))
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(selected ? Color(hex: 0x804AE8) : Color.panel, in: shape)
                .overlay { shape.strokeBorder(selected ? Color.ink : Color.rule, lineWidth: selected ? 2.5 : 0.5) }
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("score-\(kind.rawValue)-\(value)")
        .accessibilityLabel("\(kind.title), \(value) out of 5")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
