import SwiftUI

struct BillEditView: View {
    @Environment(\.dismiss) private var dismiss

    let bill: Bill
    let onSave: () -> Void

    @State private var amountText: String
    @State private var date: Date
    @State private var selectedCategory: String
    @State private var note: String
    @State private var categoryNames: [String] = []
    @State private var showCancelAlert = false
    @State private var showConfirmSheet = false

    init(bill: Bill, onSave: @escaping () -> Void) {
        self.bill   = bill
        self.onSave = onSave
        _amountText       = State(initialValue: String(bill.amount))
        _date             = State(initialValue: bill.date)
        _selectedCategory = State(initialValue: bill.category)
        _note             = State(initialValue: bill.note)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section("金额（元）") {
                        TextField("请输入整数金额", text: $amountText)
                            .keyboardType(.numberPad)
                    }
                    Section("日期") {
                        DatePicker("选择日期", selection: $date, displayedComponents: [.date])
                            .datePickerStyle(.compact)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                    }
                    Section("分类") {
                        Picker("选择分类", selection: $selectedCategory) {
                            ForEach(categoryNames, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }
                    Section("备注") {
                        TextField("选填", text: $note)
                    }
                }

                HStack(spacing: 16) {
                    Button { showCancelAlert = true } label: {
                        Text("返回")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color(.systemGray5)).foregroundColor(.primary)
                            .cornerRadius(12)
                    }
                    Button { showConfirmSheet = true } label: {
                        Text("提交")
                            .frame(maxWidth: .infinity).padding()
                            .background(amountValid ? Color.blue : Color.gray).foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(!amountValid)
                }
                .padding(.horizontal, 20).padding(.vertical, 16)
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("修改账单")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { showCancelAlert = true } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "chevron.left")
                            Text("返回")
                        }
                    }
                }
            }
        }
        .onAppear {
            categoryNames = DatabaseManager.shared.fetchCategoryNames()
            if !categoryNames.contains(selectedCategory) {
                selectedCategory = categoryNames.first ?? selectedCategory
            }
        }
        .alert("放弃修改？", isPresented: $showCancelAlert) {
            Button("放弃", role: .destructive) { dismiss() }
            Button("继续修改", role: .cancel) {}
        } message: { Text("修改的内容将不会保存") }
        .sheet(isPresented: $showConfirmSheet) {
            BillConfirmView(
                amount: Int(amountText) ?? 0,
                date: date,
                category: selectedCategory,
                note: note,
                onConfirm: saveEdit,
                onCancel: { showConfirmSheet = false }
            )
        }
    }

    private var amountValid: Bool {
        guard let val = Int(amountText) else { return false }
        return val >= 0
    }

    private func saveEdit() {
        DatabaseManager.shared.updateBill(
            id: bill.id,
            amount: Int(amountText) ?? 0,
            date: date,
            category: selectedCategory,
            note: note
        )
        showConfirmSheet = false
        onSave()
        dismiss()
    }
}
