# BookKP - iOS 记账软件

## 项目概述

面向 iPhone 13 的个人记账 App，Swift + SwiftUI + SwiftData，最低支持 iOS 17。

## 技术栈

- 语言：Swift 5
- UI：SwiftUI + Swift Charts（环形图）
- 持久化：SwiftData（`@Model`，底层 Core Data）
- 认证：LocalAuthentication（Face ID / Touch ID）
- 最低 iOS：17.0
- Bundle ID：com.lee.bookkp
- Git 远程：https://git.richo-life.com/lee/bookkp.git

## 目录结构

```
bookkp/
├── BookKPApp.swift              # App 入口，设置 modelContainer([Bill, Category])
├── Models/
│   ├── Bill.swift               # @Model class：amount/date/category/note
│   └── Category.swift           # @Model class：name/order
├── Views/
│   ├── AuthView.swift           # 生物识别认证，模拟器用 #if targetEnvironment(simulator) 直接跳过
│   ├── MainView.swift           # 主界面，含分类首次启动 seed，四个入口按钮
│   ├── BillFormView.swift       # 录入账单表单 + BillConfirmView 确认组件（共用于录入和修改）
│   ├── BillListView.swift       # 消费记录列表（按月/分页）+ BillRowView
│   ├── BillEditView.swift       # 修改账单（与录入界面风格一致）
│   ├── SettingsView.swift       # 软件设置入口
│   ├── CategoryListView.swift   # 分类管理 + CategoryRowView + BillCountLabel + CategoryDeleteButton
│   ├── StatisticsView.swift     # 消费统计入口（月度/年度按钮）
│   └── MonthlyStatsView.swift   # 月度统计：总额 + 分类列表 + 环形图 + Legend
└── Database/
    └── DatabaseManager.swift    # 已废弃，仅保留注释（已迁移至 SwiftData）
```

## 已完成功能

### 认证（AuthView）
- 启动触发 Face ID / Touch ID，失败降级为设备密码
- 模拟器：`#if targetEnvironment(simulator) ... #else ... #endif` 直接跳过

### 主界面（MainView）
- 四个按钮：录入账单、消费记录、消费统计、软件设置
- 首次启动 `seedCategoriesIfNeeded()` 写入 6 个默认分类

### 录入账单（BillFormView）
- 字段：金额（正整数）、日期（compact DatePicker）、分类（menu Picker，动态从 SwiftData 加载）、备注（选填）
- 左上角返回按钮 → 放弃确认 Alert
- 提交 → BillConfirmView 半屏确认（备注空时不显示备注行）
- `modelContext.insert(Bill(...))` 写入

### 消费记录（BillListView）
- 顶部 `< yyyy年M月 >` 切换月份
- `FetchDescriptor` 按月过滤 + `fetchLimit` 分页，每页 10 条
- 超出显示「更多消费（还有 N 条）」追加 10 条
- 每行：分类、日期、金额、备注（有才显示）
- 左滑：修改（橙色）/ 删除（红色，需确认）

### 修改账单（BillEditView）
- 直接修改 `@Model` 对象属性，`try? modelContext.save()` 保存
- 与录入界面风格一致，含确认 Sheet

### 软件设置（SettingsView）
- 目前仅「消费类型管理」一个入口

### 消费类型管理（CategoryListView）
- `@Query(sort: \Category.order)` 获取分类列表
- `BillCountLabel`：独立 `@Query` 实时显示关联账单数
- 修改：Alert 输入新名称，级联更新所有关联账单 category 字段
- 添加：右上角「+」，Alert 输入名称
- 删除：`CategoryDeleteButton` 含 `@Query`，关联数=0 红色可删，>0 灰色不可点

### 消费统计（StatisticsView + MonthlyStatsView）
- 入口：主界面「消费统计」→「月度统计」（年度统计预留，显示开发中）
- 顶部：导航栏内嵌月份切换 `< yyyy年M月 >`
- 本月总消费大字显示
- 分类统计列表：彩色圆点 + 分类名 + 金额 + 百分比，按金额降序
- 环形图：`SectorMark(innerRadius: .ratio(0.58))`，10 色循环
- Legend：两列网格，彩色方块 + 分类名

### App 图标
- 深蓝渐变背景 + 白色「账」字 + 金色内描边 + 底部金线装饰
- `bookkp/Assets.xcassets/AppIcon.appiconset/AppIcon_1024.png`

## 下一步（待开发）

- 年度统计
