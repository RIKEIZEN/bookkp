import SwiftUI
import SwiftData

@main
struct BookKPApp: App {
    var body: some Scene {
        WindowGroup {
            AuthView()
        }
        .modelContainer(for: [Bill.self, Category.self])
    }
}
