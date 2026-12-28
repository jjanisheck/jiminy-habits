import SwiftUI

struct JournalSettings: View {
    @Binding var typeface: JournalTypeface
    let cloudIcon: String
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label(store.status, systemImage: cloudIcon)
                    .font(.journalHeading(23))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 6)
                Button("Done") { dismiss() }
                    .buttonStyle(ActionStyle()).keyboardShortcut(.defaultAction)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Journal typeface").font(.reader(17, weight: 600))
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                        ForEach(JournalTypeface.allCases, id: \.self) { choice in
                            let selected = typeface == choice
                            Button { typeface = choice } label: {
                                Text(choice.rawValue)
                                    .font(choice.text(16, weight: 500))
                                    .lineLimit(1).minimumScaleFactor(0.72)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(Color.ink)
                                    .background(selected ? Color(hex: 0x7C46DE) : Color.clear, in: RoundedRectangle(cornerRadius: 9))
                                    .contentShape(Rectangle())
                            }
                            .accessibilityIdentifier("typeface-\(choice.rawValue)")
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                    .padding(4)
                    .background(Color.panel, in: RoundedRectangle(cornerRadius: 13))
                    Text("Applies to all months on this device.")
                        .foregroundStyle(Color.muted)
                    Divider().padding(.vertical, 4)
                    Text(store.details)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .font(.reader(16)).buttonStyle(.plain).foregroundStyle(Color.ink)
        .background { PanelBackground() }
        #if os(macOS)
        .frame(width: 430, height: 372)
        #else
        .presentationDetents([.height(384), .large])
        #endif
    }
}
