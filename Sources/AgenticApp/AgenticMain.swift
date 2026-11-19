import AgenticCore
import SwiftUI

@main
struct AgenticMain: App {
    @State private var model = NotesModel()

    var body: some Scene {
        WindowGroup(AgenticInfo.appName) {
            ContentView(model: model)
        }
        .commands {
            NotesCommands(model: model)
        }
    }
}
