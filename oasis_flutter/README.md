# Oasis Flutter - 生活用水管理应用

## 项目概述

Oasis 是一个基于 Flutter 构建的生活用水管理应用，从原有的 Kotlin 项目迁移而来。

## 技术特性

### 平台支持
- **Android 7.0 - Android 15** (API Level 24-34)
- 兼容 Android 7.0 (Nougat) 及以上版本

### 设计特性
- ✨ **Material 3 设计** - 采用 Google 最新的 Material Design 3 设计语言
- 🌓 **深色模式** - 完整支持深色模式，可自动跟随系统设置
- 🎨 **莫奈取色** (Material You) - 支持动态主题颜色，与系统壁纸主题联动
- 📱 **响应式设计** - 适配不同屏幕尺寸

### 核心功能
- 用水数据管理
- 设备管理
- 数据统计和分析
- 个人中心

## 应用信息

- **包名**: `xiaoxin.oasis.next`
- **版本号**: 2.0.0
- **最低支持版本**: Android 7.0 (API 24)
- **目标版本**: Android 15 (API 34)

## 技术栈

### Flutter SDK
- Flutter 3.x
- Dart 3.x

### 主要依赖
- **状态管理**: Provider
- **路由导航**: GoRouter
- **本地存储**: SharedPreferences, SQLite
- **网络请求**: Dio, HTTP
- **相机功能**: Camera, ImagePicker
- **设备信息**: DeviceInfoPlus
- **权限管理**: PermissionHandler
- **字体**: GoogleFonts
- **动画**: Animations

## 开发指南

### 环境要求
- Flutter SDK 3.9.2 或更高版本
- Dart SDK 3.9.2 或更高版本
- Android SDK (API Level 24-34)

### 安装依赖
```bash
flutter pub get
```

### 运行应用
```bash
# 开发模式
flutter run

# 发布模式
flutter run --release
```

### 构建 APK
```bash
# 构建 Release APK
flutter build apk --release

# 构建分平台 APK
flutter build apk --split-per-abi
```

### 构建 App Bundle (Google Play)
```bash
flutter build appbundle --release
```

## 项目结构

```
lib/
├── main.dart                 # 应用入口
├── theme/                    # 主题配置
│   └── theme_provider.dart   # 主题状态管理
└── screens/                  # 页面目录
    └── home_screen.dart      # 主页面
```

## 主题配置

应用支持三种主题模式：
- **浅色模式**: 使用浅色主题
- **深色模式**: 使用深色主题
- **系统**: 跟随系统设置

主题颜色基于绿色 (`#4CAF50`)，象征生命和水源。

## 莫奈取色说明

在支持 Material You 的设备上（Android 12+），应用可以自动从系统壁纸提取主题色，实现更好的视觉一致性。用户可以在设置中选择是否启用此功能。

## 迁移说明

本项目从原 Kotlin (Android) 项目迁移到 Flutter，主要改进包括：
- 统一的跨平台代码库
- 更现代的 UI 设计（Material 3）
- 更好的性能和流畅度
- 更简洁的代码结构

## 许可证

请参考项目根目录的 LICENSE 文件。

## 联系方式

如有问题或建议，请通过 GitHub Issues 联系。

