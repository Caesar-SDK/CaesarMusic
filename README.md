<div align="center">

# CaesarMusic

**轻量级 Windows 原生液态玻璃音乐播放器**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform: Windows x64](https://img.shields.io/badge/Platform-Windows%20x64-0078D6.svg)
![C++20](https://img.shields.io/badge/C%2B%2B-20-00599C.svg)

基于 C++20 · Direct3D 11 · ImGui / CaesarUI · Windows Media Foundation 打造  
超小体积 · 原生高性能 · GPU 实时玻璃折射质感

> ⚠️ **声明**：本项目仅为个人桌面图形渲染与客户端架构**学习研究项目**，非官方客户端、无任何商业用途。如腾讯公司对本项目存在任何争议，收到邮件通知后将**立即删库**。详见文末[免责声明](#免责声明与版权说明)。

</div>

---

## 核心亮点

- **超小体积，零重型运行时**：纯 C++20 原生编写，不打包 Electron、Chromium、WebView2 或 Node.js。Release 单文件可执行程序仅约 **2.4 MB**，NSIS x64 安装包仅约 **1.2 MB**，开箱即用。
- **原生性能与低资源占用**：
  - Direct3D 11 硬件加速渲染 + Windows Media Foundation 原生解码与音频播放。
  - **分级封面缓存与显存治理**：列表按需加载 192px 缩略图，播放页按需拉取 800×800 高清封面，快速滚动不堆积无效请求（最多 3 路并发）；显存占用常态控制在 **20 MiB** 以内（上限 40 MiB），最小化或收起到托盘后自动回落至 **~8 MiB**；内置本地磁盘 LRU 缓存（默认 128 MiB / 1024 张），断网也可继续显示已缓存封面。
  - **按需动态字形图集**：仅将界面与当前曲目/歌词涉及的字符按需烘焙进纹理图集，不常驻完整 CJK 字体显存。
- **出众的液态玻璃视觉体验**：
  - 基于 GPU 实时采样与折射管线，提供 **液态玻璃 / 磨砂 / 亚克力 / 纯色** 四种材质，支持透明度、折射强度与高光光泽实时微调。
  - 统一贯穿主界面、播放队列浮层、歌单/歌曲右键菜单、歌词高亮卡片与系统托盘快捷面板。
  - 内置风景壁纸与本地图片背景（支持 PNG/JPEG/BMP），并配备背景亮度自适应对比度保护与**跟随专辑封面动态取色**。

---

## 界面预览

### 主界面与液态玻璃效果
![主界面与液态玻璃](docs/screenshots/home.png)

### 沉浸式播放页（动态背景 · 实时折射歌词卡 · 波浪进度条）
![沉浸式播放页](docs/screenshots/player.png)

### 播放队列玻璃浮层 & 主题材质面板
| 播放队列浮层 | 主题、材质与壁纸 |
| :---: | :---: |
| ![播放队列浮层](docs/screenshots/queue.png) | ![主题与材质](docs/screenshots/appearance.png) |

### 系统设置页 & 托盘右键快捷控制面板
| 播放、字体与缓存设置 | 播放队列风格托盘浮窗 |
| :---: | :---: |
| ![系统设置页](docs/screenshots/settings.png) | ![托盘快捷控制面板](docs/screenshots/tray-panel.png) |

---

## 已完成功能

- [x] QQ 扫码登录与自动续期
- [x] 首页每日推荐、精选歌单与排行榜
- [x] 单曲 / 歌手 / 专辑搜索与详情页
- [x] 我的喜欢、私人电台、已购音乐
- [x] 自建歌单管理与歌单收藏
- [x] 优先音质选择、音量平衡与淡入淡出
- [x] 播放队列管理、自动续播与断点续播
- [x] 沉浸式播放页、全屏播放与歌曲评论
- [x] 双语同步歌词、间奏热评与独立桌面歌词
- [x] 液态玻璃材质、跟随封面取色与自定义壁纸
- [x] 托盘快捷控制面板与任务栏媒体按键
- [x] 系统字体选择与分级封面本地缓存

---

## 本地构建与离线体验

### 环境要求
- Windows 10 / 11 (x64)
- Visual Studio 2022（C++ 桌面开发工具链，支持 C++20）
- CMake 3.22+、Ninja
- 相邻目录的 [CaesarUI](https://github.com/Caesar-SDK/CaesarUI) 源码（或通过 `-DCAESARUI_SOURCE_DIR=<path>` 指定路径）

### 构建与测试
在 Visual Studio x64 开发者命令行下执行：

```powershell
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build
ctest --test-dir build --output-on-failure
```

### 离线演示模式
无需登录账号或启动任何外部服务，直接体验完整 UI 与玻璃渲染效果：

```powershell
.\build\CaesarMusic.exe --demo
```

---

## 致谢

本项目的界面设计、交互体验与协议研究受益于以下优秀开源项目，特此致谢：

- **[Lilt](https://github.com/Amamiya23/Lilt)** — 极其优雅的原生第三方音乐客户端，为本项目的整体布局、交互细节、播放体验以及登录会话续期机制提供了核心参考。
- **[qq-music-api](https://github.com/Rain120/qq-music-api)** — 为本项目提供了宝贵的 QQ 音乐接口数据结构与协议字段参考。
- **[Dear ImGui](https://github.com/ocornut/imgui)** — 轻量高效的即时模式 C++ GUI 框架。

---

## 开源协议

本项目采用 **[MIT License](LICENSE)** 开源。

---

## 免责声明与版权说明

1. **仅供学习研究**：本项目仅作为个人学习 C++20、Direct3D 11 图形渲染、玻璃折射着色器及 Windows 原生桌面应用开发的技术演示与练手项目，**严禁用于任何商业用途或非法用途**。
2. **尊重版权与服务端权限**：本项目本身不存储、不分发、不缓存任何音频文件，亦不提供任何破解会员、绕过版权限制或付费曲目下载的功能；所有在线播放与音质能力均完全依赖用户自有账号在官方服务端的合法授权。
3. **无官方关联**：本项目与深圳市腾讯计算机系统有限公司（Tencent）及 QQ 音乐不存在任何从属、合作、授权或背书关系。涉及的商标、名称、歌曲、歌词、封面及相关内容版权均归原权利人所有。
4. **争议处理与删库承诺**：如腾讯公司或任何相关权利人认为本项目存在侵权或其他任何争议，请直接发送邮件至仓库维护者联系邮箱（或在仓库联系渠道告知），**本人在收到邮件通知后将第一时间无条件配合下架并删除整个代码仓库**。
