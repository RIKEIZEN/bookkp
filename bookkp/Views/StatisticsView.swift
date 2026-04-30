import SwiftUI

struct StatisticsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showMonthly = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                Button { showMonthly = true } label: {
                    Label("月度统计", systemImage: "calendar")
                        .frame(maxWidth: .infinity).padding()
                        .background(Color.blue).foregroundColor(.white).cornerRadius(12)
                }
                Button {} label: {
                    Label("年度统计", systemImage: "chart.bar")
                        .frame(maxWidth: .infinity).padding()
                        .background(Color(.systemGray5)).foregroundColor(.secondary).cornerRadius(12)
                }
                Text("年度统计开发中").font(.caption).foregroundColor(.secondary)
                Spacer()
            }
            .padding(.horizontal, 32)
            .navigationTitle("消费统计")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        HStack(spacing: 2) { Image(systemName: "chevron.left"); Text("返回") }
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showMonthly) { MonthlyStatsView() }
    }
}
