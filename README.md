# MeiloX Flutter

[MeiloX](https://github.com/MeiloX/MeiloX) 的 Flutter 复刻版：**iOS 27 液态玻璃**风格的多音源音乐客户端。

- 原版是 Jetpack Compose + Glasmio（534 个 Kotlin 文件、约 12 万行业务代码）
- 本仓库用 Flutter 重写界面层，液态玻璃用 [`liquid_glass_renderer`](https://pub.dev/packages/liquid_glass_renderer)
- 数据层对接网易云音乐公开接口（web 通道，可选扫码登录 Cookie）
- 播放直链接入「聆澜音源」服务（与 LX Music 音源脚本同款接口），没配置密钥时回退到官方通道

## 界面（对齐原版）

| 页面 | 对齐要点 |
| --- | --- |
| 首页 | 右上角药丸（列表 + 音符 + 头像）、34pt 大标题「首页」、问候语横向大卡（每日推荐 / 心动模式 / 排行榜）、推荐歌单横滑、三首歌曲区块 |
| 发现 | 胶囊搜索框、22 个彩色「浏览类别」色块（渐变 + 半透明大图标） |
| 媒体库 | 大标题 + 搜索框 + 胶囊分段（歌曲/歌单/专辑/下载/云盘/历史）+ 「播放全部 / 心动模式」白卡 + 歌曲列表（星标 + ……） |
| 播放器 | 封面模糊背景、顶部把手 + 64pt 封面 + 标题/艺人 + 星标/更多、逐字/逐行歌词（焦点行放大、翻译、罗马音）、进度条 + 音质徽标、播放控制、底部「歌词 / 随机 / 循环 / 队列」工具栏、上滑「继续播放」队列 |
| 歌单/专辑/歌手 | 封面 → 标题 → 作者 → N 首歌曲 → 随机 / 播放 / 添加 → 曲目列表 |
| 搜索 | 搜索胶囊 + 清除 + 取消，单曲 / 歌手 / 专辑 / 歌单四段 |
| 设置 | 分组白卡（应用 / 扩展 / 信息），外观、通用、播放、歌词、下载、存储、音源管理、关于子页 |
| 全局 | 悬浮胶囊 tab 栏（4 项 + 独立圆形搜索按钮）、悬浮迷你播放器（44dp 胶囊，封面 + 标题 + 播放/下一首） |

## 构建

仓库只放 `lib/` + `pubspec.yaml` + `scripts/`，`android/`、`ios/` 在 CI 里由 `flutter create` 生成后打补丁。

本地：

```sh
flutter create --org com.neoruaa --project-name meilox --platforms=android,ios scaffold
cp -R scaffold/android scaffold/ios .
python3 scripts/patch_native.py
flutter pub get
flutter run --dart-define=LXD_API_KEY=<你的音源密钥>
```

## 音源密钥

播放直链来自音源服务，密钥通过 `--dart-define=LXD_API_KEY=...` 注入，**不要**写进仓库。
CI 里在 GitHub 仓库 Settings → Secrets and variables → Actions 添加 `LXD_API_KEY` 即可。

不配置时：只能播放官方允许免费收听的歌曲（多数热门曲会被版权拦截）。

## 版权

界面与交互参考 [MeiloX](https://github.com/MeiloX/MeiloX)（GPLv3）。本项目仅用于学习与个人使用，不提供任何音源内容，音乐版权归各自权利人所有。
