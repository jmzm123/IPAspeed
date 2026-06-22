# IPAspeed

IPAspeed 是一个 macOS 上的 IPA 处理工具，用来快速查看、解压、检查和重新打包 iOS 应用包。它支持直接导入 `.ipa`，也支持选择已经解压好的 `Payload` 目录继续操作。

## 功能

- 拖拽或选择 `.ipa` 文件
- 选择已解压的 `Payload` 目录，并自动识别其中的 `.app`
- 预览应用名称、Bundle ID、版本、最低 iOS 版本和文件大小
- 解压 IPA 到独立输出目录，避免旧 `Payload` 内容残留
- 删除 `.app` 内所有 `embedded.mobileprovision`
- 重新打包为 `app.ipa`
- 在访达或 VSCode 中打开 `.app`
- 导出 `Info.plist`
- 检查 OMSDK 和 3387 SDK 的 `Info.plist` 配置
- 记住最近使用的输出目录和打包目录

## 系统要求

- macOS 13.0 或更高版本
- Xcode 15 或更高版本
- CocoaPods

## 下载

发布版本会放在 GitHub Releases 中。上传后可以把下载链接放在这里：

```text
https://github.com/你的用户名/IPAspeed/releases/latest
```

## 安装依赖

首次拉取项目后运行：

```bash
pod install
```

之后请使用 `IPAspeed.xcworkspace` 打开项目，不要直接打开 `IPAspeed.xcodeproj`。

## 使用方式

### 导入 IPA

1. 打开 IPAspeed。
2. 将 `.ipa` 拖入窗口，或点击 `选择 IPA 文件`。
3. 确认输出目录。
4. 点击 `解压 IPA`。
5. 解压成功后，可以继续执行删除 embedded、重新打包、导出 plist、SDK 检查等操作。

### 导入已解压 Payload

1. 点击 `选择 Payload`，或直接拖入名为 `Payload` 的文件夹。
2. 工具会自动查找 `Payload/*.app`。
3. 识别成功后，可以直接执行检查、删除 embedded、重新打包等操作，无需再次解压。

## 开发构建

Debug 构建：

```bash
xcodebuild \
  -workspace IPAspeed.xcworkspace \
  -scheme IPAspeed \
  -configuration Debug \
  -derivedDataPath build/DerivedData \
  build
```

Release 构建：

```bash
xcodebuild \
  -workspace IPAspeed.xcworkspace \
  -scheme IPAspeed \
  -configuration Release \
  -derivedDataPath build/DerivedData \
  build
```

Release 产物位置：

```text
build/DerivedData/Build/Products/Release/IPAspeed.app
```

## 项目结构

```text
IPAspeed/
  Models/             数据模型
  Services/           IPA 解压、打包、plist 检查等核心逻辑
  Views/              拖拽区、纸张背景、便签卡片、状态条、检查结果列表
  MainWindowController.m
Podfile
IPAspeed.xcworkspace
```

## 说明

- 项目最低支持 macOS 13.0。
- Masonry 通过 CocoaPods 管理。
- `build/` 和 `dist/` 是本地构建/分发产物，不是源码必需内容。
