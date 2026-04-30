import Foundation

struct Bill: Identifiable {
    let id: Int64
    var amount: Int
    var date: Date
    var category: String
    var note: String
}
