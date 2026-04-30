# BookKP - iOS 记账软件

## 项目概述

面向 iPhone 13 的个人记账 App，Swift + SwiftUI + SwiftData，最低支持 iOS 17。

## 技术栈

- 语言：Swift 5
- UI：SwiftUI
- 持久化：SwiftData（`@Model`，底层 Core Data）
- 认证：LocalAuthentication（Face ID / Touch ID）
- 最低 iOS：17.0
- Bundle ID：com.lee.bookkp
- Git 远程：https://git.richo-life.com/lee/bookkp.git

## 目录结构

```
bookkp/
├── BookKPApp.swift              # App 入口，设置 modelContainer
├── Models/
│   ├── Bill.swift               # @Model class，字段：amount/date/category/note
│   └── Category.swift           # @Model class，字段：name/order
├── Views/
│   ├── AuthView.swift           # 生物识别认证，模拟器直接跳过
│   ├── MainView.swift           # 主界面，含分类首次启动 seed
│   ├── BillFormView.swift       # 录入账单表单 + BillConfirmView 确认组件
│   ├── BillListView.swift       # 消费记录列表（按月/分页）+ BillRowView
│   ├── BillEditView.swift       # 修改账单（与录入风格一致）
│   ├── SettingsView.swift       # 软件设置入口
│   └── CategoryListView.swift   # 分类管理 + CategoryRowView + BillCountLabel + CategoryDeleteButton
└── Database/
    └── DatabaseManager.swift    # 已废弃，仅保留注释（迁移至 SwiftData）
```

## 已完成功能

### 认证
- 启动时触发 Face ID / Touch ID
- 认证通过进入主界面，失败降级为设备密码
- 模拟器环境（`#if targetEnvironment(simulator)`）直接跳过认证

### 主界面
- 三个入口按钮：录入账单、消费记录、软件设置
- App 首次启动自动 seed 6 个默认分类：食物、住房、出行、基础设施、服装、购物

### 录入账单（BillFormView）
- 表单字段：金额（正整数）、日期（compact DatePicker，默认今天）、分类（menu Picker）、备注（选填）
- 左上角返回按钮，点击弹出放弃确认 Alert
- 提交前显示确认 Sheet（BillConfirmView），备注为空时不显示备注行
- 写入 SwiftData

### 消费记录（BillListView）
- 顶部 `< yyyy年M月 >` 切换月份
- 使用 `FetchDescriptor` 按月过滤 + `fetchLimit` 分页，每页 10 条
- 超出显示「更多消费（还有 N 条）」按钮，追加 10 条
- 每行显示：分类、日期、金额、备注（有备注才显示）
- 左滑出现「修改」（橙色）和「删除」（红色）按钮
- 删除需确认 Alert，删除后刷新列表
- 修改打开 BillEditView（fullScreenCover）

### 修改账单（BillEditView）
- 与录入界面风格一致
- 直接修改 SwiftData `@Model` 对象属性，`try? modelContext.save()` 保存

### 软件设置（SettingsView）
- 目前含「消费类型管理」一个入口

### 消费类型管理（CategoryListView）
- `@Query(sort: \Category.order)` 获取分类列表
- 每行用独立 `BillCountLabel`（内含 `@Query`）实时显示关联账单数
- 右侧「修改」按钮：Alert 输入新名称，确认后级联更新所有关联账单的 category 字段
- 右上角「+」：Alert 添加新分类
- 左滑删除：`CategoryDeleteButton` 内含 `@Query`，关联数=0 显示红色可点击删除，>0 显示灰色不可点击
- 删除需确认 Alert

### App 图标
- 深蓝渐变背景 + 白色「账」字 + 金色内描边 + 底部金线装饰
- 文件：`bookkp/Assets.xcassets/AppIcon.appiconset/AppIcon_1024.png`

## 下一步（待开发）

- 月度统计报表（按分类汇总，图表展示）
