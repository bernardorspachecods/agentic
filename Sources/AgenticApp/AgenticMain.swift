import AgenticCore
import SwiftUI

@main
struct AgenticMain: App {
    @State private var model = NotesModel()
    @State private var reposModel = ReposModel()
    @State private var mode: WindowMode = .notes
    @State private var usage = UsageModel()

    var body: some Scene {
        WindowGroup(AgenticInfo.appName) {
            ContentView(model: model, reposModel: reposModel, mode: $mode, usage: usage)
        }
        .commands {
            NotesCommands(model: model, isNotesMode: mode == .notes)
        }
    }
}
