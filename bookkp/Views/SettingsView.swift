import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showCategoryList = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showCategoryList = true
                    } label: {
                        Label("消费类型管理", systemImage: "tag")
                            .foregroundColor(.primary)
                    }
                }
            }
            .navigationTitle("软件设置")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "chevron.left")
                            Text("返回")
                        }
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showCategoryList) {
            CategoryListView()
        }
    }
}
