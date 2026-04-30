import SwiftUI

struct CategoryListView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var categories: [Category] = []
    @State private var categoryToDelete: Category?
    @State private var categoryToEdit: Category?
    @State private var editName = ""
    @State private var showEditAlert = false
    @State private var showAddAlert = false
    @State private var newCategoryName = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(categories) { cat in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(cat.name)
                                .font(.headline)
                            Text("共 \(cat.billCount) 条消费记录")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button {
                            categoryToEdit = cat
                            editName = cat.name
                            showEditAlert = true
                        } label: {
                            Text("修改")
                                .font(.subheadline)
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(.borderless)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if cat.billCount == 0 {
                            Button(role: .destructive) {
                                categoryToDelete = cat
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        } else {
                            Button {} label: {
                                Label("删除", systemImage: "trash")
                            }
                            .tint(Color(.systemGray3))
                        }
                    }
                }
            }
            .navigationTitle("消费类型管理")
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        newCategoryName = ""
                        showAddAlert = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .onAppear { loadCategories() }
        // 修改分类
        .alert("修改分类名称", isPresented: $showEditAlert) {
            TextField("分类名称", text: $editName)
            Button("确认") {
                guard let cat = categoryToEdit, !editName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                DatabaseManager.shared.updateCategory(id: cat.id, newName: editName.trimmingCharacters(in: .whitespaces))
                loadCategories()
            }
            Button("取消", role: .cancel) {}
        }
        // 添加分类
        .alert("添加消费类型", isPresented: $showAddAlert) {
            TextField("类型名称", text: $newCategoryName)
            Button("添加") {
                let name = newCategoryName.trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty else { return }
                DatabaseManager.shared.insertCategory(name: name)
                loadCategories()
            }
            Button("取消", role: .cancel) {}
        }
        // 确认删除
        .alert("确认删除？", isPresented: Binding(
            get: { categoryToDelete != nil },
            set: { if !$0 { categoryToDelete = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let cat = categoryToDelete {
                    DatabaseManager.shared.deleteCategory(id: cat.id)
                    categoryToDelete = nil
                    loadCategories()
                }
            }
            Button("取消", role: .cancel) { categoryToDelete = nil }
        } message: {
            if let cat = categoryToDelete {
                Text("确定删除分类「\(cat.name)」？")
            }
        }
    }

    private func loadCategories() {
        categories = DatabaseManager.shared.fetchCategories()
    }
}
