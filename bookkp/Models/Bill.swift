import SwiftData
import Foundation

@Model
class Bill {
    var amount: Int
    var date: Date
    var category: String
    var note: String

    init(amount: Int, date: Date, category: String, note: String = "") {
        self.amount   = amount
        self.date     = date
        self.category = category
        self.note     = note
    }
}
