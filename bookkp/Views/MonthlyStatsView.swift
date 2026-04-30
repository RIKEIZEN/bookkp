import SwiftUI
import SwiftData
import Charts

struct CategoryStat: Identifiable {
    let id = UUID()
    let category: String
    let amount: Int
    let percentage: Double
}

private let chartColors: [Color] = [
    .blue, .orange, .green, .red, .purple, .yellow, .teal, .pink, .indigo, .mint
]

struct MonthlyStatsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var selectedDate = Date()
    @State private var stats: [CategoryStat] = []
    @State private var total = 0

    private var year:  Int { Calendar.current.component(.year,  from: selectedDate) }
    private var month: Int { Calendar.current.component(.month, from: selectedDate) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 总消费
                    VStack(spacing: 4) {
                        Text("本月总消费").font(.subheadline).foregroundColor(.secondary)
                        Text("¥\(total)").font(.system(size: 40, weight: .bold)).foregroundColor(.blue)
                    }
                    .padding(.top, 8)

                    if stats.isEmpty {
                        Text("本月暂无消费记录").foregroundColor(.secondary).padding(.top, 40)
                    } else {
                        // 分类列表
                        VStack(spacing: 0) {
                            ForEach(Array(stats.enumerated()), id: \.element.id) { index, stat in
                                HStack {
                                    Circle()
                                        .fill(chartColors[index % chartColors.count])
                                        .frame(width: 10, height: 10)
                                    Text(stat.category).font(.body)
                                    Spacer()
                                    Text("¥\(stat.amount)")
                                        .fontWeight(.medium)
                                    Text(String(format: "  %.1f%%", stat.percentage))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .frame(width: 52, alignment: .trailing)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                if index < stats.count - 1 {
                                    Divider().padding(.leading, 36)
                                }
                            }
                        }
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .padding(.horizontal)

                        // 环形图
                        Chart(Array(stats.enumerated()), id: \.element.id) { index, stat in
                            SectorMark(
                                angle: .value("金额", stat.amount),
                                innerRadius: .ratio(0.58),
                                angularInset: 1.5
                            )
                            .foregroundStyle(chartColors[index % chartColors.count])
                            .cornerRadius(4)
                            .annotation(position: .overlay) {
                                if stat.percentage >= 5 {
                                    Text(String(format: "%.0f", stat.percentage))
                                        .font(.caption2).fontWeight(.bold)
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .frame(height: 240)
                        .padding(.horizontal, 32)

                        // Legend
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(Array(stats.enumerated()), id: \.element.id) { index, stat in
                                HStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(chartColors[index % chartColors.count])
                                        .frame(width: 14, height: 14)
                                    Text(stat.category)
                                        .font(.caption)
                                        .lineLimit(1)
                                    Spacer()
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    Spacer(minLength: 32)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        HStack(spacing: 2) { Image(systemName: "chevron.left"); Text("返回") }
                    }
                }
                ToolbarItem(placement: .principal) {
                    monthSelector
                }
            }
        }
        .onAppear { loadStats() }
    }

    // MARK: - Month Selector

    private var monthSelector: some View {
        HStack(spacing: 4) {
            Button { changeMonth(by: -1) } label: {
                Image(systemName: "chevron.left").font(.subheadline)
            }
            Text(monthTitle).font(.headline).frame(minWidth: 100)
            Button { changeMonth(by: 1) } label: {
                Image(systemName: "chevron.right").font(.subheadline)
            }
        }
    }

    private var monthTitle: String {
        let f = DateFormatter(); f.dateFormat = "yyyy年M月"; f.locale = Locale(identifier: "zh_CN")
        return f.string(from: selectedDate)
    }

    private func changeMonth(by value: Int) {
        guard let d = Calendar.current.date(byAdding: .month, value: value, to: selectedDate) else { return }
        selectedDate = d
        loadStats()
    }

    // MARK: - Data

    private func loadStats() {
        let (start, end) = monthRange()
        let desc = FetchDescriptor<Bill>(
            predicate: #Predicate { $0.date >= start && $0.date < end }
        )
        let bills = (try? modelContext.fetch(desc)) ?? []

        total = bills.reduce(0) { $0 + $1.amount }
        guard total > 0 else { stats = []; return }

        var grouped: [String: Int] = [:]
        for bill in bills { grouped[bill.category, default: 0] += bill.amount }

        stats = grouped
            .map { CategoryStat(category: $0.key, amount: $0.value,
                                percentage: Double($0.value) / Double(total) * 100) }
            .sorted { $0.amount > $1.amount }
    }

    private func monthRange() -> (Date, Date) {
        var c = DateComponents(); c.year = year; c.month = month; c.day = 1
        let cal = Calendar.current
        let start = cal.date(from: c)!
        return (start, cal.date(byAdding: .month, value: 1, to: start)!)
    }
}
