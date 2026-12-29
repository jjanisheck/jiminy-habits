import SwiftUI
import SwiftData

struct Draft: Identifiable {
    var habit: Habit
    let month: Month
    let new: Bool
    let originalName: String
    var id: UUID { habit.id }

    init(habit: Habit, month: Month) {
        self.habit = habit
        self.month = month
        originalName = habit.name
        new = false
    }

    init(newFor month: Month, color: Int) {
        habit = Habit(name: "", symbol: "leaf", color: color)
        self.month = month
        originalName = ""
        new = true
    }
}

struct HabitEditor: View {
    @Environment(\.journalTypeface) private var typeface
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var revisions: [Revision]
    @State var draft: Draft
    @FocusState private var focused: Bool
    @State private var confirming = false
    @State private var failure: String?

    private var name: String { draft.habit.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var valid: Bool {
        !name.isEmpty && (name == draft.originalName || !name.contains(where: \.isWhitespace))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(draft.new ? "Add habit" : "Save") { save() }
                    .buttonStyle(ActionStyle()).keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("save-habit")
                    .disabled(!valid).opacity(valid ? 1 : 0.45)
            }.padding(.bottom, 16)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(draft.new ? "New habit" : "Edit habit")
                        .font(typeface.heading(28))
                    HStack {
                        HabitIcon(habit: draft.habit, size: 42)
                        TextField("Habit name", text: $draft.habit.name)
                            .textFieldStyle(.plain).font(typeface.text(21))
                            .focused($focused).onSubmit { if valid { save() } }
                    }
                    .padding(8).background(Color.panel, in: RoundedRectangle(cornerRadius: 14))
                    Text("Choose a name, color and icon. Use one word.")
                        .font(typeface.text(16))
                        .foregroundStyle(name.isEmpty || valid ? Color.muted : Color.warning)
                    colors
                    Caption("Icon")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 6), spacing: 7) {
                        ForEach(Habit.symbols, id: \.self) { symbol in
                            let selected = symbol == draft.habit.symbol
                            Button { draft.habit.symbol = symbol } label: {
                                HabitSymbol(name: symbol, size: 21)
                                    .frame(maxWidth: .infinity, minHeight: 42)
                                    .foregroundStyle(Color.ink)
                                    .background(selected ? draft.habit.tint.opacity(0.52) : Color.panel,
                                                in: RoundedRectangle(cornerRadius: 11))
                                    .contentShape(Rectangle())
                            }.accessibilityLabel(symbol).accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                    Text("Applies to \(draft.month.name) and future months. Previous months stay locked.")
                        .font(typeface.text(16)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                    if !draft.new {
                        Button("Remove habit", role: .destructive) { confirming = true }
                            .foregroundStyle(Color.warning).padding(.vertical, 8)
                    }
                }
            }
        }.padding(22)
        .font(typeface.text(18))
        .foregroundStyle(Color.ink).tint(Color.accent).buttonStyle(.plain)
        .background { PanelBackground() }
        #if os(macOS)
        .frame(width: 430, height: 580)
        #endif
        .onAppear { focused = draft.new }
        .confirmationDialog("Remove this habit?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Remove habit", role: .destructive) { save(remove: true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the habit and its check-ins from this month and stops it carrying over. Past months are unchanged.")
        }
        .alert("Couldn’t save", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("OK") {}
        } message: { Text(failure ?? "") }
    }

    private var colors: some View {
        let active = Page(month: draft.month, revisions: revisions, marks: []).habits
        let taken = Set(active.filter { $0.id != draft.id }.map(\.color))
        let start = draft.habit.color / Habit.palette.count * Habit.palette.count
        return VStack(alignment: .leading, spacing: 6) {
            Caption("Color")
            HStack(spacing: 0) {
                ForEach(Habit.palette.indices, id: \.self) { index in
                    let color = start + index
                    let selected = color == draft.habit.color
                    let reserved = taken.contains(color)
                    Button { draft.habit.color = color } label: {
                        Circle().fill(Habit.tint(for: color))
                            .frame(maxWidth: 32, maxHeight: 32)
                            .overlay {
                                if selected {
                                    Image(systemName: "checkmark").font(.body.bold()).foregroundStyle(Color.midnight)
                                }
                            }.frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
                    }
                    .disabled(reserved).opacity(reserved ? 0.24 : 1)
                    .accessibilityLabel(Habit.palette[index].name)
                    .accessibilityValue(reserved ? "In use" : "")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private func save(remove: Bool = false) {
        do {
            var habit = draft.habit
            if remove && !valid { habit.name = "Removed habit" }
            try Journal(context: context, month: draft.month).save(habit, removed: remove)
            dismiss()
        } catch { failure = error.localizedDescription }
    }
}
