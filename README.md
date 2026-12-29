# Oasis-Next

Oasis-Next 是基于 Flutter 重构的生活用水管理应用，提供设备管理、用水统计、钱包与积分、桌面小部件和接水提醒等功能。界面采用 Material Design 3，支持深色模式与 Material You 动态取色。

本项目面向 Android 7.0 及以上设备，当前版本为 **v2.3.0（2.3.0+230）**。

## 下载安装

前往 [Releases](https://github.com/xiaoxinproject/Oasis-Next/releases) 下载最新安装包：

- [下载 Oasis-Next v2.3.0（arm64-v8a）](https://github.com/xiaoxinproject/Oasis-Next/releases/download/v2.3.0/app-arm64-v8a-release.apk)
- **应用包名**：`xiaoxin.oasis.next`
- **版本号**：`2.3.0+230`
- **支持架构**：`arm64-v8a`
- **系统要求**：Android 7.0+（minSdk 24，targetSdk 36）
- **安装包大小**：42,032,848 字节（约 42.0 MB）
- **SHA-256**：`6a0b474876f3e35675ea765c2340c9c2ec81fb988ceca8ec25f03c47884b9970`

> 当前安装包使用 debug 签名，仅用于测试与侧载安装。首次安装需允许「安装未知应用」。由于包名已改为 `xiaoxin.oasis.next`，可与旧版 `uno.skkk.oasis` 共存安装。

## 主要功能

- **设备管理**：设备列表、设备详情、实时状态与常用操作
- **用水统计**：按时间查看用水数据与估算水量
- **钱包与订单**：余额明细、充值、订单记录与钱包排序
- **积分任务**：每日签到、积分任务、积分明细与积分兑换
- **桌面小部件**：在桌面查看并控制默认设备
- **快捷设置磁贴**：从系统快捷设置快速启动默认设备
- **后台接水监测**：监测出水状态并在本次用水结束后发送通知
- **接水提醒设置**：自定义提醒与通知行为
- **多账号管理**：保存多个账号并快速切换
- **本地备份**：备份与恢复应用数据
- **外观设置**：浅色 / 深色 / 跟随系统，支持 Material You 动态取色
- **二维码扫描**：扫码添加或识别设备
- **应用内更新**：从 GitHub Releases 检查并下载新版本

## v2.3.0 更新亮点

- 新增多账号管理与账号切换
- 新增本地数据备份与恢复
- 新增用水统计页面
- 新增接水提醒设置
- 新增关于应用页面与更新日志展示
- 优化客户端版本检查与更新流程
- 适配 Flutter 3.50+、Android 16（API 36）构建环境
- 修复 Dart 空安全兼容问题

## 技术栈

- **框架**：Flutter 3.50+
- **语言**：Dart
- **状态管理**：Provider
- **路由**：go_router
- **网络**：Dio / http
- **本地存储**：SharedPreferences / sqflite
- **扫码与相机**：mobile_scanner / camera
- **权限**：permission_handler
- **构建**：Gradle 9.5 / AGP 9.3 / Kotlin 2.4 / JDK 21

## 项目结构

```text
Oasis-Next/
├── oasis_flutter/          # Flutter 主版本（Android）
│   ├── lib/
│   │   ├── config/         # 应用配置
│   │   ├── models/         # 数据模型
│   │   ├── providers/      # 状态管理
│   │   ├── screens/        # 页面
│   │   ├── services/       # 业务服务
│   │   ├── theme/          # 主题
│   │   ├── utils/          # 工具类
│   │   └── widgets/        # 通用组件
│   ├── android/            # Android 工程
│   ├── assets/             # 图片资源
│   └── test/               # 单元测试
├── Oasis-Android/          # 旧版 Kotlin 实现（已暂停维护）
├── LICENSES/               # 许可证文件
└── README.md
```

## 本地运行与构建

### 环境要求

- Flutter 3.50+ / Dart 3.14+
- JDK 21
- Android SDK Platform 36、Build-Tools 36.0.0

### 运行

```bash
cd oasis_flutter
flutter pub get
flutter run
```

### 测试

```bash
cd oasis_flutter
flutter analyze --no-fatal-infos
flutter test
```

### 构建 Release APK（arm64-v8a）

```bash
cd oasis_flutter
flutter build apk --release --target-platform android-arm64
```

产物位于：

```text
oasis_flutter/build/app/outputs/flutter-apk/app-release.apk
```

> 发布前请确认签名配置。仓库默认在缺少 `android/key.properties` 时回退到 debug 签名；正式分发请配置自己的 release keystore。

## 免责声明

本项目仅供学习、研究与个人测试使用，请勿用于商业用途。使用本项目产生的任何后果由使用者自行承担，与项目作者无关。请遵守所在地法律法规以及相关服务的使用条款。

## 致谢

感谢 [anti-ad-ilife-798](https://github.com/KynixInHK/anti-ad-ilife-798) 提供的项目灵感，以及 [life-798 (WaterWidget)](https://github.com/nocookies111/life-798) 在积分任务、签到与桌面小部件实现上的参考（均为 MIT 许可证）。

更多第三方组件与许可证信息请查看 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) 和 [LICENSES](LICENSES/) 目录。

## 许可证

本项目遵循根目录 [LICENSE](LICENSE) 中的许可证条款。