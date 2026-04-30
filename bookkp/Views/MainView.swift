import SwiftUI
import SwiftData

struct MainView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showBillForm   = false
    @State private var showBillList   = false
    @State private var showStatistics = false
    @State private var showSettings   = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()
                Image(systemName: "book.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                Text("记账软件")
                    .font(.largeTitle).fontWeight(.bold)
                Spacer()
                VStack(spacing: 12) {
                    Button { showBillForm = true } label: {
                        Label("录入账单", systemImage: "plus.circle.fill")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.blue).foregroundColor(.white).cornerRadius(12)
                    }
                    Button { showBillList = true } label: {
                        Label("消费记录", systemImage: "list.bullet.rectangle")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color(.systemGray5)).foregroundColor(.primary).cornerRadius(12)
                    }
                    Button { showStatistics = true } label: {
                        Label("消费统计", systemImage: "chart.pie")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color(.systemGray5)).foregroundColor(.primary).cornerRadius(12)
                    }
                    Button { showSettings = true } label: {
                        Label("软件设置", systemImage: "gearshape")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color(.systemGray5)).foregroundColor(.primary).cornerRadius(12)
                    }
                }
                .padding(.horizontal, 32).padding(.bottom, 48)
            }
            .navigationTitle("BookKP")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { seedCategoriesIfNeeded() }
        .fullScreenCover(isPresented: $showBillForm)      { BillFormView() }
        .fullScreenCover(isPresented: $showBillList)      { BillListView() }
        .fullScreenCover(isPresented: $showStatistics)    { StatisticsView() }
        .fullScreenCover(isPresented: $showSettings)      { SettingsView() }
    }

    private func seedCategoriesIfNeeded() {
        let count = (try? modelContext.fetchCount(FetchDescriptor<Category>())) ?? 0
        guard count == 0 else { return }
        let defaults = ["食物", "住房", "出行", "基础设施", "服装", "购物"]
        for (i, name) in defaults.enumerated() {
            modelContext.insert(Category(name: name, order: i))
        }
    }
}
