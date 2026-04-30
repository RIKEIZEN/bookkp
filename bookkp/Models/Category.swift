import SwiftData
import Foundation

@Model
class Category {
    var name: String
    var order: Int

    init(name: String, order: Int) {
        self.name  = name
        self.order = order
    }
}
