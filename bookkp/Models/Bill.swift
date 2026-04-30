import Foundation

struct Bill: Identifiable {
    let id: Int64
    var amount: Int
    var date: Date
    var category: Category

    enum Category: String, CaseIterable {
        case food       = "食物"
        case housing    = "住房"
        case transport  = "出行"
        case utilities  = "基础设施"
        case clothing   = "服装"
        case shopping   = "购物"
    }
}
