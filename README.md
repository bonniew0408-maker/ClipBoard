# ClipBoard

一个 macOS 菜单栏剪贴板管理工具，自动记录文本和图片的复制历史，支持快速搜索和回贴。

## 功能亮点

| 功能 | 说明 |
|------|------|
| 🔍 搜索历史 | 按关键词搜索过往复制记录 |
| 📌 固定置顶 | Pin 住重要内容，防止被自动清理 |
| 🖼️ 图片支持 | 文本 + 图片剪贴板一并记录 |
| ⌨️ 全局热键 | `Cmd+Shift+V` 快速弹出面板 |
| 🕐 自动清理 | 可设置 1/3/5 天过期自动清理 |
| 🚀 开机启动 | 自动注册为登录项，开机即用 |

## 系统要求

- macOS 13.0+
- Intel 或 Apple Silicon（Universal Binary）

## 安装

### 方式一：下载 App（推荐）

从 [Releases](../../releases) 页面下载最新的 `ClipBoard.zip`，解压后将 `ClipBoard.app` 拖入 `/Applications/` 即可。

首次打开时如果提示「无法验证开发者」，在 **系统设置 → 隐私与安全性** 中点击「仍要打开」。

### 方式二：从源码构建

```bash
git clone https://github.com/bonniew0408-maker/ClipBoard.git
cd ClipBoard
open ClipBoard.xcodeproj
```

在 Xcode 中选择 `Product > Archive`，导出为 `.app`。

## 使用

1. 启动后菜单栏会出现剪贴板图标 🟣
2. 点击图标或按 `Cmd+Shift+V` 呼出面板
3. 点击任意记录即可复制到剪贴板
4. 点击 📌 可固定记录，📌 表示已固定
5. 点击齿轮设置历史保留时长

## 技术栈

- SwiftUI
- AppKit (status bar / popover)
- Carbon (全局热键)
- UserDefaults + JSON 本地持久化

## 许可

MIT
