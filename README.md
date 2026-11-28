# CleanTV USB

在 Windows 上通过 USB 数据线给 Android 电视或机顶盒安装 **CleanYourTV 桌面**和 **TVBox**。TVBox 预设在桌面 Dock 的第一位。两款应用独立安装，仍可通过应用商店或 ADB 添加其他兼容的安卓应用。

[设备要求](#设备要求) · [USB 安装](#usb-安装) · [恢复原桌面](#恢复原桌面) · [电视频道直播](#电视频道直播) · [源码和致谢](#源码和致谢)

## 设备要求

| 项目 | 最低要求 |
| --- | --- |
| 电视或机顶盒系统 | **Android 8.0（API 26）** |
| CPU 架构 | Android 系统报告 **`armeabi-v7a`** 或 **`arm64-v8a`** |
| USB 调试 | 有支持 Device／OTG 调试的 USB 接口，可以开启调试并在屏幕上授权电脑 |
| 安装权限 | 固件允许通过 ADB 安装第三方 APK。覆盖已有应用时，Android 会比较应用签名 |
| 遥控器 Home 键 | 固件须允许第三方应用设为默认 Home。能否由脚本切换由设备决定 |
| 电脑 | Windows、PowerShell 和 [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) |

如果使用机顶盒，Android、架构和 USB 条件适用于**机顶盒**，电视通过 HDMI 提供显示和声音。

## USB 安装

1. 下载 Windows 版 [Platform-Tools](https://developer.android.com/tools/releases/platform-tools)，将其中的 `platform-tools` 解压到本仓库根目录。Android SDK 的默认安装路径和 `PATH` 下的 `adb.exe` 也能使用。
2. 保持电视与盒子的 HDMI 连接。打开 Android 的开发者选项和 **USB 调试**。常见入口是在「设置 → 关于」连续点击「版本号」七次，菜单名称以设备为准。
3. 用**支持数据传输**的 USB 线连接电脑和设备的调试口，在设备屏幕上同意调试授权。仅供 U 盘使用的 USB Host 口无法建立 USB ADB。只在厂商明确指定时使用 USB-A 对 USB-A 的接法。
4. 在本目录打开 PowerShell。若按第 1 步解压了 Platform-Tools，可用下列第一条命令确认设备状态为 `device`。安装时只连接一台 USB 调试设备。

   ```powershell
   .\platform-tools\adb.exe -d get-state
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Install-USB.ps1" -SetHome
   ```

5. 在桌面 Dock 打开 **TVBox**，并按实体遥控器的 Home 键确认回到 CleanYourTV。省略 `-SetHome` 可先安装和预览。如果脚本无法切换，按需在 Android 的「默认应用 → 主屏幕应用」中手动选择。TVBox 的播放配置在应用内设置。

如果状态为 `unauthorized`，回到设备屏幕接受授权。如果设备没有出现在列表中，检查数据线、USB 调试端口、设备的 USB 模式和 Windows ADB 驱动。签名冲突时，先确认现有应用及其数据，再决定是否卸载旧版。

## 恢复原桌面

安装脚本会在安装前尝试记录当前 Home 组件，将备份保存在本机 `.device-backups/` 下。请保留该目录，并用同一台设备运行恢复脚本。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Restore-USB.ps1"
```

如果没有备份，例如设备此前通过旧脚本安装，可以列出可用的 Home 组件，再将其中原桌面的组件名传给恢复脚本。下面的组件名仅为示例。

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Restore-USB.ps1" -ListHome
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Restore-USB.ps1" -HomeActivity "com.example.launcher/.MainActivity"
```

恢复脚本只切换默认 Home，保留 TVBox、CleanYourTV 和应用数据。若要卸载本包应用，恢复后可在 Android 设置中按需卸载。如果固件拒绝 ADB 设置 Home，请从系统的默认主屏幕应用设置切回。曾使用上游 CleanYourTV 工具停用系统应用的，按[上游恢复说明](sources/cleanyourtv/docs/restore.md)逐项恢复。

## 电视频道直播

从 CleanYourTV 的 Dock 打开 **TVBox CleanTV → 直播** 就能加载 [vbskycn/iptv](https://github.com/vbskycn/iptv) 的频道列表。定制 APK 内置了 [直播配置](config/tvbox-live.json)，首次使用默认选择 IPv4。电视需要联网获取上游 M3U，IPv6 可以在直播设置中切换。

TVBox CleanTV 使用独立的 Android 包名，可与此前安装的 TVBox 共存。原版的点播配置和历史留在原版里。如需在定制版使用自己的配置，可以在应用设置中添加。定制版优先使用应用设置里的直播地址，清空该地址即可恢复内置配置。

## 固件线刷与开机广告

本仓库提供 **USB ADB 应用安装和桌面恢复**。完整固件线刷需要匹配设备芯片、主板和硬件版本的固件、驱动及刷机工具。刷机后，Android 仍满足上面的设备要求时，可以再运行本仓库的安装脚本。

进入桌面前的广告由设备固件处理。这个安装脚本只安装两个 APK 并可选设置 Home。上游的清理工具和机型资料在 [CleanYourTV 源码](sources/cleanyourtv/) 中，调用清理工具前应先核对设备的具体组件。

## 校验与重建

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Install-USB.ps1" -VerifyOnly
```

APK 校验值见 [sha256.json](apks/sha256.json)。定制 CleanYourTV 使用 JDK 17、Android SDK Platform 34 和 Build Tools 34.0.0 构建。在 `sources/cleanyourtv/launcher` 运行 `.\gradlew.bat assembleRelease`。APK 生成在 `app/build/outputs/apk/release/app-release.apk`。更换构建产物后，更新相应校验值。Gradle 使用本机调试密钥签名，换密钥后 Android 会拒绝原位更新。

### 重建 TVBox CleanTV

使用 JDK 17 和 Android SDK Platform 33。把 [上游源码归档](sources/TVBoxOSC/sourceCode-89ec1b7.tar.xz) 解压到独立的构建目录。在构建目录运行 `git apply --ignore-space-change` 并传入 [builtin-live.patch](sources/TVBoxOSC/builtin-live.patch) 的绝对路径。把 [tvbox-live.json](config/tvbox-live.json) 复制到构建目录的 `app/src/main/assets/`，在构建目录的 `local.properties` 设置 `sdk.dir`，再运行 `.\gradlew.bat :app:assembleJavaRelease`。产物是 `app/build/outputs/apk/java/release/TVBox_release-java.apk`。替换安装包里的 `apks/TVBox.apk` 后同步更新校验值。

## 源码和致谢

感谢以下项目的维护者和贡献者提供桌面、播放器源码及直播订阅。

| 上游项目 | 本项目如何使用 |
| --- | --- |
| [Gathin23/cleanyourtv](https://github.com/Gathin23/cleanyourtv) · `be608705` | 基于其桌面源码构建。本项目在 [config.xml](sources/cleanyourtv/launcher/app/src/main/res/values/config.xml) 中启用玻璃 Dock，并将 TVBox 设为首个收藏项。 |
| [j4Uq/TVBoxOSC](https://github.com/j4Uq/TVBoxOSC) · `4d3cbb3` | 提供构建流程及 `20261111-1518` 发布版的[应用源码归档](sources/TVBoxOSC/sourceCode-89ec1b7.tar.xz)。 |
| [q215613905/TVBoxOS](https://github.com/q215613905/TVBoxOS) 与 [CatVodTVOfficial/TVBoxOSC](https://github.com/CatVodTVOfficial/TVBoxOSC) | TVBox CleanTV 使用前者的 Java 通用 ARM 版本源码构建。后者是 TVBoxOSC 发布仓库列出的上游项目。 |
| [vbskycn/iptv](https://github.com/vbskycn/iptv) | 维护内置直播配置所引用的 IPv4 和 IPv6 M3U 订阅。TVBox 在使用时从上游获取频道列表。 |
| [techgenius1/tvOS-Launcher](https://github.com/techgenius1/tvOS-Launcher) · `b149429` | 参考其桌面布局。保留源码与官方 `v2.2.5` APK，可手动安装为备选 Home，安装脚本使用定制 CleanYourTV。 |

各上游组件适用其各自许可证与声明，见 [CleanYourTV MIT](sources/cleanyourtv/LICENSE)、[tvOS Launcher Apache-2.0](sources/tvOS-Launcher/LICENSE) 和 TVBox 源码归档内的 AGPL-3.0 许可。

定制 APK 已构建，安装和恢复脚本可在 Windows PowerShell 中运行。实际 USB 授权、遥控器 Home 键和开机广告行为有待在设备上验证。
