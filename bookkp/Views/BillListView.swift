import SwiftUI
import SwiftData

struct BillListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var selectedDate = Date()
    @State private var bills: [Bill] = []
    @State private var totalCount = 0
    @State private var displayLimit = 10
    @State private var billToDelete: Bill?
    @State private var billToEdit: Bill?

    private var year:  Int { Calendar.current.component(.year,  from: selectedDate) }
    private var month: Int { Calendar.current.component(.month, from: selectedDate) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                monthSelector

                if bills.isEmpty {
                    Spacer()
                    Text("本月暂无消费记录").foregroundColor(.secondary)
                    Spacer()
                } else {
                    List {
                        ForEach(bills) { bill in
                            BillRowView(bill: bill)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) { billToDelete = bill } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                    Button { billToEdit = bill } label: {
                                        Label("修改", systemImage: "pencil")
                                    }
                                    .tint(.orange)
                                }
                        }
                        if bills.count < totalCount {
                            Button {
                                displayLimit += 10
                                loadBills()
                            } label: {
                                HStack {
                                    Spacer()
                                    Text("更多消费（还有 \(totalCount - bills.count) 条）")
                                        .font(.subheadline).foregroundColor(.blue)
                                    Spacer()
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("消费记录")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "chevron.left"); Text("返回")
                        }
                    }
                }
            }
        }
        .onAppear { loadBills() }
        .alert("确认删除？", isPresented: Binding(
            get: { billToDelete != nil },
            set: { if !$0 { billToDelete = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let bill = billToDelete {
                    modelContext.delete(bill)
                    try? modelContext.save()
                    billToDelete = nil
                    if bills.count - 1 < displayLimit - 10 { displayLimit = max(10, displayLimit - 10) }
                    loadBills()
                }
            }
            Button("取消", role: .cancel) { billToDelete = nil }
        } message: {
            if let bill = billToDelete {
                Text("将删除 ¥\(bill.amount) 的\(bill.category)记录，此操作不可撤销")
            }
        }
        .fullScreenCover(item: $billToEdit) { bill in
            BillEditView(bill: bill) { loadBills() }
        }
    }

    // MARK: - Month Selector

    private var monthSelector: some View {
        HStack {
            Button { changeMonth(by: -1) } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }
            Spacer()
            Text(monthTitle).font(.headline)
            Spacer()
            Button { changeMonth(by: 1) } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 8)
        .background(Color(.systemGroupedBackground))
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月"; f.locale = Locale(identifier: "zh_CN")
        return f.string(from: selectedDate)
    }

    private func changeMonth(by value: Int) {
        guard let d = Calendar.current.date(byAdding: .month, value: value, to: selectedDate) else { return }
        selectedDate = d
        displayLimit = 10
        loadBills()
    }

    private func loadBills() {
        let (start, end) = monthRange(year: year, month: month)
        var desc = FetchDescriptor<Bill>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        desc.fetchLimit = displayLimit
        bills = (try? modelContext.fetch(desc)) ?? []

        let countDesc = FetchDescriptor<Bill>(
            predicate: #Predicate { $0.date >= start && $0.date < end }
        )
        totalCount = (try? modelContext.fetchCount(countDesc)) ?? 0
    }

    private func monthRange(year: Int, month: Int) -> (Date, Date) {
        var c = DateComponents(); c.year = year; c.month = month; c.day = 1
        let cal = Calendar.current
        let start = cal.date(from: c)!
        return (start, cal.date(byAdding: .month, value: 1, to: start)!)
    }
}

// MARK: - Bill Row

struct BillRowView: View {
    let bill: Bill

    private var dateStr: String {
        let f = DateFormatter(); f.dateFormat = "M月d日"; f.locale = Locale(identifier: "zh_CN")
        return f.string(from: bill.date)
    }

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(bill.category).font(.headline)
                Text(dateStr).font(.caption).foregroundColor(.secondary)
                if !bill.note.isEmpty {
                    Text(bill.note).font(.caption).foregroundColor(.secondary).lineLimit(1)
                }
            }
            Spacer()
            Text("¥\(bill.amount)").font(.title3).fontWeight(.semibold).foregroundColor(.blue)
        }
        .padding(.vertical, 4)
    }
}
