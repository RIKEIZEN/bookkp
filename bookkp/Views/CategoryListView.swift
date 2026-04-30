import SwiftUI
import SwiftData

struct CategoryListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.order) private var categories: [Category]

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
                    CategoryRowView(category: cat) {
                        categoryToEdit = cat
                        editName = cat.name
                        showEditAlert = true
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        CategoryDeleteButton(categoryName: cat.name) {
                            categoryToDelete = cat
                        }
                    }
                }
            }
            .navigationTitle("消费类型管理")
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { newCategoryName = ""; showAddAlert = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .alert("修改分类名称", isPresented: $showEditAlert) {
            TextField("分类名称", text: $editName)
            Button("确认") {
                guard let cat = categoryToEdit else { return }
                let trimmed = editName.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return }
                renameCategory(cat, to: trimmed)
            }
            Button("取消", role: .cancel) {}
        }
        .alert("添加消费类型", isPresented: $showAddAlert) {
            TextField("类型名称", text: $newCategoryName)
            Button("添加") {
                let name = newCategoryName.trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty else { return }
                let maxOrder = categories.map(\.order).max() ?? -1
                modelContext.insert(Category(name: name, order: maxOrder + 1))
            }
            Button("取消", role: .cancel) {}
        }
        .alert("确认删除？", isPresented: Binding(
            get: { categoryToDelete != nil },
            set: { if !$0 { categoryToDelete = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let cat = categoryToDelete {
                    modelContext.delete(cat)
                    try? modelContext.save()
                    categoryToDelete = nil
                }
            }
            Button("取消", role: .cancel) { categoryToDelete = nil }
        } message: {
            if let cat = categoryToDelete { Text("确定删除分类「\(cat.name)」？") }
        }
    }

    private func renameCategory(_ category: Category, to newName: String) {
        let oldName = category.name
        let desc = FetchDescriptor<Bill>(predicate: #Predicate { $0.category == oldName })
        let bills = (try? modelContext.fetch(desc)) ?? []
        bills.forEach { $0.category = newName }
        category.name = newName
        try? modelContext.save()
    }
}

// MARK: - Category Row (自带 @Query 计算账单数)

struct CategoryRowView: View {
    let category: Category
    let onEdit: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(category.name).font(.headline)
                BillCountLabel(categoryName: category.name)
            }
            Spacer()
            Button(action: onEdit) {
                Text("修改").font(.subheadline).foregroundColor(.blue)
            }
            .buttonStyle(.borderless)
        }
    }
}

struct BillCountLabel: View {
    let categoryName: String
    @Query private var bills: [Bill]

    init(categoryName: String) {
        self.categoryName = categoryName
        _bills = Query(filter: #Predicate<Bill> { $0.category == categoryName })
    }

    var body: some View {
        Text("共 \(bills.count) 条消费记录")
            .font(.caption).foregroundColor(.secondary)
    }
}

// MARK: - Category Delete Button (根据账单数决定是否可删)

struct CategoryDeleteButton: View {
    let categoryName: String
    let onDelete: () -> Void
    @Query private var bills: [Bill]

    init(categoryName: String, onDelete: @escaping () -> Void) {
        self.categoryName = categoryName
        self.onDelete = onDelete
        _bills = Query(filter: #Predicate<Bill> { $0.category == categoryName })
    }

    var body: some View {
        if bills.isEmpty {
            Button(role: .destructive, action: onDelete) {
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
