import SwiftUI
import SwiftData

struct MemoryRow: View {
    @Environment(\.journalTypeface) private var typeface
    let month: Month
    let date: Int
    let text: String
    let selected: Bool
    let writable: Bool
    let compact: Bool
    let height: CGFloat
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 4) {
                if !text.isEmpty {
                    Text(text).lineLimit(1).foregroundStyle(Color.ink)
                } else if writable && selected {
                    Text(compact ? "Note…" : "Write a note…").italic().lineLimit(1).foregroundStyle(Color.ink)
                }
                Spacer(minLength: 0)
            }
            .font(typeface.text(min(height * 0.86, compact ? 13 : 17) * DatesDown.rowTextScale))
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .contentShape(Rectangle())
        }
        .disabled(!writable && text.isEmpty)
        .accessibilityIdentifier("memory-\(date)")
        .accessibilityLabel("Memory for \(month.name) \(date)")
        .accessibilityValue(text)
        .help(text.isEmpty && writable ? "Write a note" : text)
    }
}

struct MemoryEditor: View {
    @Environment(\.journalTypeface) private var typeface
    let month: Month
    let day: Int
    let locked: Bool
    let original: String
    @State private var draft: String
    @State private var error: String?
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    init(month: Month, day: Int, locked: Bool, original: String) {
        self.month = month
        self.day = day
        self.locked = locked
        self.original = original
        _draft = State(initialValue: original)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button(locked ? "Done" : "Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if !locked {
                    Button("Save") {
                        do {
                            try Journal(context: context, month: month).saveMemory(draft, day: day)
                            dismiss()
                        } catch { self.error = error.localizedDescription }
                    }
                    .buttonStyle(ActionStyle()).keyboardShortcut("s")
                    .accessibilityIdentifier("save-memory")
                }
            }
            Text("\(month.name) \(day), \(String(month.year))")
                .font(typeface.heading(28)).lineLimit(1).minimumScaleFactor(0.7)
            if locked {
                ScrollView { Text(original).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
            } else {
                TextEditor(text: $draft)
                    .focused($focused).scrollContentBackground(.hidden)
                    .padding(10).background(Color.panel, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Daily memory").accessibilityIdentifier("memory-field")
            }
            if let error { Text(error).foregroundStyle(.red) }
            Spacer(minLength: 0)
        }
        .font(typeface.text(20)).padding(20)
        .foregroundStyle(Color.ink).tint(Color.accent).background { PanelBackground() }
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled(draft != original)
        .onAppear { focused = !locked }
        #if os(macOS)
        .frame(width: 470, height: 345)
        #endif
    }
}
