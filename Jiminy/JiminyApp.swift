import SwiftUI
import SwiftData
import CloudKit
import CoreData

@main
struct JiminyApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            Group {
                if let container = store.container {
                    Group {
                        #if os(iOS)
                        if #available(iOS 27.1, *) {
                            NavigationStack { Notebook() }
                        } else {
                            Notebook()
                        }
                        #else
                        Notebook()
                        #endif
                    }
                        .modelContainer(container)
                        .environment(store)
                } else if let problem = store.problem {
                    VStack(spacing: 20) {
                        ContentUnavailableView("Couldn’t open Jiminy", systemImage: "book.closed",
                                               description: Text(problem))
                        Button("Try again") { store = Store() }
                    }.padding()
                } else {
                    StartupPage().task { await store.open() }
                }
            }
            .preferredColorScheme(.dark)
            .onAppear {
                #if os(macOS)
                NSApp.appearance = NSAppearance(named: .darkAqua)
                #endif
                guard !store.demo, !store.local else { return }
                #if os(macOS)
                NSApplication.shared.registerForRemoteNotifications()
                #else
                UIApplication.shared.registerForRemoteNotifications()
                #endif
            }
            #if os(macOS)
            .frame(minWidth: 540, minHeight: 420)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1240, height: 890)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}

/// Matches the safe-area constraints in the iOS launch storyboard and fills
/// the Mac window while the journal opens. No timer delays a ready journal.
struct StartupPage: View {
    var body: some View {
        GeometryReader { proxy in
            let side = min(320, min(proxy.size.width, proxy.size.height) * 0.56)
            Image("Brand")
                .resizable().scaledToFit()
                .frame(width: side, height: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("Opening Jiminy")
        }
        .background(Color(hex: 0x010421).ignoresSafeArea())
    }
}

@MainActor @Observable
final class Store {
    static let cloudID = "iCloud.com.janisheck.Jiminy"
    var container: ModelContainer?
    var problem: String?
    var account: CKAccountStatus?
    var syncError: String?
    var lastTransfer: Date?
    var demo = false
    var local = false
    private var opening = false

    init() {
        #if DEBUG
        demo = ProcessInfo.processInfo.arguments.contains("-previewJournal")
        #endif
        #if LOCAL_ONLY
        local = true
        #endif
    }

    func open() async {
        guard !opening, container == nil else { return }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-previewStartup") { return }
        #endif
        opening = true
        defer { opening = false }
        do {
            let cloudID = Self.cloudID
            let container = try await Task.detached(priority: .userInitiated) { [demo, local] in
                let config = ModelConfiguration(isStoredInMemoryOnly: demo,
                                                cloudKitDatabase: local || demo ? .none : .private(cloudID))
                return try ModelContainer(for: Revision.self, Mark.self, DayMemory.self, AssessmentEdit.self,
                                          DailyScoreEdit.self, configurations: config)
            }.value
            #if DEBUG
            if demo { try preview(in: container.mainContext) }
            #endif
            self.container = container
        } catch {
            problem = error.localizedDescription
        }
    }

    var status: String {
        if demo { return "Preview" }
        if local { return "On this device" }
        if syncError != nil { return "Sync paused" }
        switch account {
        case .available: return "iCloud"
        case .noAccount: return "Sign in to iCloud"
        case nil: return "Checking iCloud"
        default: return "iCloud unavailable"
        }
    }

    var details: String {
        if demo { return "Sample data is kept in memory for this preview." }
        if local { return "This build saves locally. Use the iCloud-enabled build to sync." }
        if let syncError { return syncError }
        if account == .available {
            let last = lastTransfer.map { "\nLast transfer \($0.formatted(date: .abbreviated, time: .shortened))" } ?? ""
            return "Jiminy saves changes on this device and syncs through your private iCloud account. Use the same Apple Account on all your devices." + last
        }
        return "Check your Apple Account and iCloud settings. Jiminy saves your changes on this device while iCloud is unavailable."
    }

    func refresh() async {
        guard !demo, !local else { return }
        account = (try? await CKContainer(identifier: Self.cloudID).accountStatus()) ?? .couldNotDetermine
    }

    func handle(_ note: Notification) {
        guard let event = note.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                as? NSPersistentCloudKitContainer.Event, let end = event.endDate else { return }
        if let error = event.error {
            syncError = error.localizedDescription
        } else if event.succeeded, event.type != .setup {
            syncError = nil
            lastTransfer = end
        }
    }

    #if DEBUG
    private func preview(in context: ModelContext) throws {
        let today = JournalDay()
        let habits = Habit.suggestions + (ProcessInfo.processInfo.arguments.contains("-previewEight") ? [
            Habit(name: "Stretch", symbol: "heart", color: 6),
            Habit(name: "Practice", symbol: "music.note", color: 7)
        ] : [])
        for (i, habit) in habits.enumerated() {
            context.insert(Revision(habit, month: today.month.offset(-1)))
            for day in 1...today.day where (day * day + 3 * i * i + day * i + i) % 23 < (i < 2 ? 10 : 3) {
                context.insert(Mark(habit.id, month: today.month, day: day, done: true))
            }
        }
        let ratings = [3, 4, 4, 2, 3, 5, 4, 3, 2, 4, 5, 3, 1, 3, 4, 5, 4, 3, 4, 2, 5, 3, 4, 3, 5, 4, 5, 3, 3, 4, 5]
        let sleep = [4, 2, 3, 1, 3, 4, 3, 5, 4, 2, 3, 4, 2, 3, 2, 4, 4, 5, 3, 4, 3, 5, 2, 3, 4, 5, 4, 5, 3, 4, 2]
        for day in 1...today.day {
            if day > today.day - 5 {
                context.insert(DailyScoreEdit(.day, month: today.month, day: day, value: ratings[day - 1]))
            }
            if ![4, 5, 6, 7, 8, 9, 10, 11, 16].contains(day) {
                context.insert(DailyScoreEdit(.sleep, month: today.month, day: day, value: sleep[day - 1]))
            }
        }
        let memories = ["Caught the sunset on the walk home.", "Baked bread with Dad.",
                        "Finished the book on the train.", "Coffee with Sam by the lake."]
        for (offset, text) in memories.prefix(min(3, today.day - 1)).enumerated() {
            context.insert(DayMemory(month: today.month, day: today.day - offset - 1, text: text))
        }
        try context.save()
    }
    #endif
}
