# NIGHT

一款 iOS 原生音乐播放器。不是这个时代的样子：没有 tab bar、没有卡片墙、没有封面网格。
全局只有一颗会呼吸的声场球，和一枚液态玻璃胶囊。

- 原生 SwiftUI（`SwiftUI` + `AVFoundation`），**不是 WKWebView 套壳**
- 最低 iOS 17，仅 iPhone，竖屏
- 音源与播放内核复用「洛雪 / 随身听」工程里已验证的直连音源实现（酷我 / 网易 / QQ / 酷狗 / 咪咕 / 聚合兜底）
- 六套主题：暮蓝、夜紫、琥珀、极地、血月、月白

## 设计语言

1. **深度代替平面**：层级用景深、厚度、光衰减表达，不堆卡片。
2. **手势与意图代替按钮**：底部只有一枚胶囊，上滑进播放页，再上滑进队列；播放页横滑切歌、下拉关闭；曲库左右拨动唱片。
3. **玻璃只做浮层**：背景永远是一层会呼吸的暗光（星尘 + 雾 + 暗角），玻璃只出现在浮起来的控件上。

## 页面

| 路由 | 内容 |
| --- | --- |
| 首启 | 星尘汇聚成球，标题 N I G H T / sound, given shape |
| 今日 | 问候语 · 今日声场光球 · 深夜/雨天/通勤三颗情绪球 · 最近听过 |
| 搜索 | 液态横线（无输入框）· 意图气泡 · 流式结果（最佳匹配 + 频谱指纹行） |
| 曲库 | 3D 环形唱片光轨，近大远小，带倒影与惯性 |
| 歌单 | 无边界发光雾封面 · 极细曲目行 · 播放全部 |
| 播放 | 粒子声场球（取封面主色）· 超大细宋体曲名 · 液态进度 · 收藏 / 音质 / 队列 |
| 歌词 | 整屏文字，只亮当前行，有逐字时间轴时按字擦亮 |
| 队列 | 三片浮起来的玻璃薄片 + 当前队列 |
| 我的 | 超大标题 · 光带串三个数字 · 主题 · 音质 · 音源 · 离线音乐 |

## 目录

```
Sources/
  App/      本次重建的全部界面（SFApp / SFTheme / SFDesign / SFScene / SFScenePro / 各页面）
  Core/     模型、网络、日志、封面（沿用）
  Direct/   音源：搜索、取链、歌词、榜单（沿用，仅此部分）
  Player/   播放内核 MusicEngine、离线缓存 AudioCache、实时活动
  Shared/   实时活动属性
Resources/  Assets（含 NIGHT 图标）
project.yml XcodeGen 工程描述
```

## 出包

本地（macOS）：

```bash
./build.sh          # 需要 xcodegen + Xcode
```

云端（无需 Mac）：推到 GitHub 后由 `.github/workflows/ios.yml` 在 `macos-26-intel` 上编译，
产物是未签名 `Night-<版本>-unsigned.ipa`，用 SideStore / AltStore / Sideloadly 自签安装。

Bundle ID：`app.night.music`，显示名：`Night`（桌面名必须纯 ASCII，否则自签工具注册 App ID 会失败）。
