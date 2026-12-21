# 自动夜灯（WhiteScreenTimer）

一个极简 iOS 夜间照明应用：打开后屏幕铺满设定的色调，1.5 秒渐变到最亮；到点后 5 秒渐变回原亮度并退出。另带两个紧急场景用的模式，以及一个滚动字幕模式。

- 启动：整屏纯色 + **1.5 秒**从当前亮度渐变到 100% + 关闭自动锁屏
- 退出：**5 秒**渐变回用户原来的亮度，然后关闭应用
- 设置项：
  - **模式**：夜灯（默认）/ 警灯 / 摩斯求救 / 滚动字幕；后三者**固定常亮、不自动退出**
  - **警灯模式**：**仅屏幕**红红-蓝蓝交替爆闪（1 秒一循环），模拟警车警示灯，不动用闪光灯
  - **摩斯求救模式**：循环播放 SOS（三短 — 三长 — 三短），可选**仅屏幕闪烁**或**屏幕 + 手机闪光灯同时闪**
  - **滚动字幕**：整屏循环滚动自定义文字，可设 **横屏 / 竖屏**、**滚动方向**（左右上下）、**速度**（20–400 点/秒）、**字号**（24–480 pt，400 以上一个字约占屏幕高度一半；横屏时按屏幕高度自动收敛，避免被裁切），内置 6 套样式模板（霓虹紫 / 极光 / 落日 / 赛博绿 / 鎏金 / 极简白）
  - **屏幕色调**：默认纯白，另有 7 个暖色预设（象牙白 / 奶油黄 / 浅杏 / 暖橙 / 琥珀 / 珊瑚粉 / 落日橙），并支持 RGB 自定义取色（仅夜灯模式）
  - **常亮**：夜灯模式有独立开关（持久化记忆），开启后不自动退出；警灯 / 摩斯求救 / 滚动字幕固定常亮，开关置灰，互不干扰
  - **退出时间**：可选 1–10 分钟（默认 3），仅在「常亮」关闭时生效
- **Siri / 快捷指令**：用语音打开任一模块、改亮屏时长、灌入字幕内容（见下节）
- 进入设置的方式：**长按屏幕 1.2 秒**（界面保持纯色、不放任何按钮）
- 切到后台（按 Home 键 / 上滑回桌面）：用 5 秒把亮度降回原值（借助后台任务执行，超时则立即兜底还原），回到前台若还没到点会重新渐变到最亮

## 目录结构

```
WhiteScreenTimer/
├── project.yml                       # XcodeGen 工程描述（用来生成 .xcodeproj）
├── build-ipa.sh                      # macOS 上一键出 ipa
├── .github/workflows/
│   └── build-unsigned-ipa.yml        # 无 Mac 方案：CI 编译出未签名 ipa
└── WhiteScreenTimer/
    ├── WhiteScreenTimerApp.swift     # App 入口 + 终止时还原亮度
    ├── ContentView.swift             # 整屏纯色 + 渐变 + 倒计时 + 到点退出
    ├── BrightnessController.swift    # 亮度渐变（1.5 秒升 / 5 秒降）
    ├── ColorTone.swift               # 颜色/Hex 互转 + 暖色预设
    ├── SettingsStore.swift           # 设置项（模式 + 色调 + 字幕 + 常亮 + 时长）持久化
    ├── SettingsView.swift            # 设置页（模式 + 字幕参数 + 色块 + ColorPicker + 常亮 + 时长）
    ├── EmergencyMode.swift           # 警灯 / 摩斯信号引擎 + 闪光灯控制
    ├── MarqueeMode.swift             # 滚动字幕：方向 / 模板 / 滚动引擎 / 屏幕旋转控制
    ├── VoiceControl.swift            # Siri / App Intents / 快捷指令 / URL Scheme 入口
    ├── VoiceHelpView.swift           # 语音控制自检页（可复制、可试运行的链接）
    ├── Assets.xcassets/              # App 图标（台灯，单尺寸 1024）
    └── Info.plist                    # 显示名「自动夜灯」、支持横竖屏、强制浅色
```

## 方案 A：有 Mac + Xcode（推荐，能直接得到可安装的 ipa）

1. 安装工具：`brew install xcodegen`（或直接在 Xcode 里手动新建工程，把 `WhiteScreenTimer/` 下所有源码和 `Assets.xcassets` 拖进去，Bundle ID 自定）
2. 在项目目录执行：

   ```bash
   chmod +x build-ipa.sh
   TEAM_ID=你的团队ID ./build-ipa.sh      # 不填 TEAM_ID 时 Xcode 会让你在弹窗里选
   ```

3. 产物：`build/ipa/WhiteScreenTimer.ipa`
4. 安装：Xcode → Window → Devices and Simulators 拖进去，或用 Apple Configurator。
   （免费 Apple ID 也可以，但签名只有 7 天有效期，到期需重签。）

## 方案 B：没有 Mac → 用 GitHub Actions 出未签名 ipa，再自签安装

1. 在 GitHub 建一个仓库，把本目录内容推上去（保持 `project.yml`、`WhiteScreenTimer/`、`.github/` 的目录结构）
2. push 到 `main` 后，Actions 会自动跑 `Build unsigned IPA`，几分钟后下载 artifact `WhiteScreenTimer-unsigned-ipa`
3. 在 Windows 上用 **Sideloadly**（或 AltStore / 爱思助手的新版 IPA 签名功能）：
   - 把 ipa 拖进去，填自己的 Apple ID，连接 iPhone，点 Start
   - 首次安装后，到 iPhone「设置 → 通用 → VPN 与设备管理」信任开发者证书
   - iOS 16 以上需要在「设置 → 隐私与安全性 → 开发者模式」里打开开发者模式并重启
4. 免费账号签名的应用 **7 天失效**，到期用同一个工具重签一次即可

> 说明：未签名 ipa 不能直接双击安装，必须经过上面第 3 步的"重签名"环节，这是 iOS 的机制，不是工程的问题。

## 使用

- 打开 App：屏幕立刻铺满设定色调，1.5 秒内亮度平滑升到最亮，开始倒计时
- 换色调：长按屏幕 1.2 秒 → 设置页 → 「屏幕色调」点选暖色色块，或在「自定义颜色（RGB）」的取色器里调色（「滑块」标签下可分别调 R / G / B），选中即时生效，不影响正在跑的倒计时
- 常亮模式：设置页打开「常亮」开关，App 不再自动退出，退出时间选项变灰；要关掉就按 Home 键或上滑回桌面，亮度 5 秒渐变回原值
- 改时长：同一页的「退出时间」可选 1–10 分钟，改完从当前时刻重新计时
- 滚动字幕：设置页把「模式」切到「滚动字幕」→ 填文字、选模板、选方向与速度字号，需要横屏就在「屏幕方向」里选「横屏」，手机自动转过去
- 到点：亮度 5 秒渐变还原 → 应用自动关闭，回到桌面

## Siri / 快捷指令控制

装好 App 后**先手动打开一次**（注册语音短语），之后可以直接对 Siri 说：

| 说法 | 效果 |
| --- | --- |
| 用自动夜灯打开夜灯 / 警灯 / 摩斯求救 / 滚动字幕 | 直接进入该模式并把 App 带到前台（只有夜灯会用到退出时间，其余固定常亮） |
| 用自动夜灯滚动显示 | Siri 追问“要滚动显示什么文字？”，说完即灌入字幕并进入滚动模式 |
| 修改自动夜灯的字幕内容 | Siri 追问文字，改完不打开 App |
| 设置自动夜灯的亮屏时长 | Siri 追问分钟数（1–10），只改退出时间，不打开 App |
| 关闭自动夜灯 | 5 秒渐变还原亮度后退出 |

在「快捷指令」App 里搜“自动夜灯”，可以把这些动作拼成自动化、桌面按钮，或改成自己顺口的说法。

**如果 Siri 提示“用 Siri 打开快捷指令时遇到问题”**：这是侧载免费签名 App 常见的 Siri 索引问题，不是 App 逻辑错误。设置页 →「Siri 语音控制」→「语音控制与自检」里有一条 30 秒自检，以及 5 条可复制的 `autonightlight://` 链接；用「快捷指令 → 打开 URL」建 5 条（各 5 秒），之后说“嘿 Siri，夜灯”即可。这条路走的是系统快捷指令 App，不依赖 App 被 Siri 索引。

也支持 URL Scheme（快捷指令的「打开 URL」、其它 App 唤起均可）：

```
autonightlight://start?mode=marquee&text=今晚有雨&template=neon&orientation=landscape&speed=140&font=200&minutes=5
autonightlight://stop
```

`mode` 取 `light / police / sos / marquee`；`minutes` 1–10；`template` 取 `neon / aurora / sunset / cyber / gold / paper`；`direction` 取 `left / right / up / down`；`orientation` 取 `portrait / landscape`。

> App Shortcuts 的语音短语里只能塞「模式 / 模板 / 屏幕方向」这类枚举参数，文字和分钟数不能直接说在句子里，所以这两项由 Siri 追问一句再回答。
>
> 用的是 iOS 16 起的 **App Intents**（不是老的 SiriKit），不需要额外申请 Siri 权限，侧载安装同样可用；但免费账号 7 天到期后要重签，Siri 里的动作也会随之失效。

## 已知限制（都是 iOS 平台本身的约束）

| 现象 | 原因 |
| --- | --- |
| 应用"自己退出"不是官方推荐做法 | 代码里用的是 `exit(0)`。侧载/自用完全可用；若要上架 App Store，需去掉自动退出改成"回到空白待机页" |
| 按 Home 键后的 5 秒渐变可能不完整 | iOS 允许应用在后台继续跑一小段时间（约 30 秒），渐变通常能跑完；万一被系统提前挂起，兜底逻辑会立即把亮度还原，不会停在高亮 |
| 从多任务里强行上滑杀掉 App，亮度可能留在最亮 | iOS 不会给被强杀的应用执行任何收尾代码。此时手动下拉控制中心调回即可；正常到点退出、切后台都已做了还原 |
| 免费 Apple ID 签名 7 天有效 | Apple 对免费开发者账号的限制，付费开发者账号为 1 年 |
| 亮度只能改"系统亮度" | iOS 没有给第三方应用单独调亮度的 API，渐变改的就是控制中心那条亮度条 |
