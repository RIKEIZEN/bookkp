import SwiftUI

struct BillFormView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var amountText = ""
    @State private var date = Date()
    @State private var category = Bill.Category.food
    @State private var showCancelAlert = false
    @State private var showConfirmSheet = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section("金额（元）") {
                        TextField("请输入金额", text: $amountText)
                            .keyboardType(.numberPad)
                    }

                    Section("日期") {
                        DatePicker(
                            "选择日期",
                            selection: $date,
                            displayedComponents: [.date]
                        )
                        .datePickerStyle(.graphical)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                    }

                    Section("分类") {
                        Picker("分类", selection: $category) {
                            ForEach(Bill.Category.allCases, id: \.self) { cat in
                                Text(cat.rawValue).tag(cat)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(height: 120)
                    }
                }

                // 底部按钮
                HStack(spacing: 16) {
                    Button {
                        showCancelAlert = true
                    } label: {
                        Text("返回")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray5))
                            .foregroundColor(.primary)
                            .cornerRadius(12)
                    }

                    Button {
                        showConfirmSheet = true
                    } label: {
                        Text("提交")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(amountValid ? Color.blue : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(!amountValid)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("录入账单")
            .navigationBarTitleDisplayMode(.inline)
        }
        .alert("放弃录入？", isPresented: $showCancelAlert) {
            Button("放弃", role: .destructive) { dismiss() }
            Button("继续录入", role: .cancel) {}
        } message: {
            Text("已输入的信息将不会保存")
        }
        .sheet(isPresented: $showConfirmSheet) {
            BillConfirmView(
                amount: Int(amountText) ?? 0,
                date: date,
                category: category,
                onConfirm: saveBill,
                onCancel: { showConfirmSheet = false }
            )
        }
    }

    private var amountValid: Bool {
        guard let val = Int(amountText) else { return false }
        return val >= 0
    }

    private func saveBill() {
        let amount = Int(amountText) ?? 0
        DatabaseManager.shared.insertBill(amount: amount, date: date, category: category.rawValue)
        showConfirmSheet = false
        dismiss()
    }
}

struct BillConfirmView: View {
    let amount: Int
    let date: Date
    let category: Bill.Category
    let onConfirm: () -> Void
    let onCancel: () -> Void

    private var dateStr: String {
        let f = DateFormatter()
        f.dateStyle = .long
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer().frame(height: 32)

                Text("确认账单信息")
                    .font(.title2).fontWeight(.bold)

                Spacer().frame(height: 32)

                VStack(spacing: 0) {
                    infoRow(label: "金额", value: "¥\(amount)")
                    Divider().padding(.leading)
                    infoRow(label: "日期", value: dateStr)
                    Divider().padding(.leading)
                    infoRow(label: "分类", value: category.rawValue)
                }
                .background(Color(.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .padding(.horizontal)

                Spacer()

                HStack(spacing: 16) {
                    Button(action: onCancel) {
                        Text("返回修改")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray5))
                            .foregroundColor(.primary)
                            .cornerRadius(12)
                    }
                    Button(action: onConfirm) {
                        Text("确认提交")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color(.systemGroupedBackground))
        }
        .presentationDetents([.medium])
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label).foregroundColor(.secondary)
            Spacer()
            Text(value).fontWeight(.medium)
        }
        .padding()
    }
}
