# PKU Learner

**北大课程学习助手 · 永久免费**　支持 Windows、macOS、Linux，以及 Android、iOS 与鸿蒙（HarmonyOS）。

期末复习，只记得老师讲过「奇异值分解」，却想不起在哪个 PDF、哪篇笔记或哪段回放里？在 PKU Learner 里输入关键词，直接跨课程检索本学期的**笔记正文、语音转写与已提取课件**；点开结果进入**双栏对照阅读器**，边看讲义边改笔记，还可以直接向**整门课**发起 AI 复习问答。手机配对电脑后，还可在 Android、iOS 和鸿蒙设备上随时浏览课程、PDF、成绩与笔记。

[下载全平台安装包](https://oceanlby.github.io/pku-learner/#download) · [查看 1.0.0 更新](https://github.com/oceanlby/pku-learner/releases/tag/v1.0.0)

**软件永久免费。** 同步课程、下载资料、跨课全文检索、双栏阅读和笔记编辑都可以直接使用。需要 AI 转写、整理笔记或复习问答时，填写自己的 API Key，用量和费用按相应服务商的规则计算。

## 一个词，直接搜到正文与原话

选择学期，输入文件名、课程名或任意知识点关键词。除了按名称查找，0.8.0 还会跨课程检索本学期的 **Markdown 笔记、语音转写与已提取 PDF/PPTX 课件正文**。结果展示命中片段与页码/章节，点击「定位查看」即可直接跳到对应页码或段落并高亮关键词。

[![跨课程全文检索，展示笔记、语音转写与课件正文的命中片段](screenshots/teaching-search-080.webp)](screenshots/teaching-search-080.webp)

## 双栏对照阅读 + 应用内编辑笔记

选一份 PDF、PPTX 或一节课堂回放，生成独立 Markdown 笔记并融合进课程总笔记。阅读器支持**双栏对照**（讲义与笔记、笔记与语音转写同屏查看）、**应用内直接编辑保存 Markdown**（`Ctrl/Cmd+S`），手改产生冲突时还可直接对比并一键合并待确认草稿。

[![双栏对照阅读笔记与语音转写，支持关键词高亮和内联编辑](screenshots/teaching-split-080.webp)](screenshots/teaching-split-080.webp)

## 整门课 AI 复习问答与考前截止提醒

| 课程资料库与 14 天截止提醒 | 整门课 AI 复习问答 |
| --- | --- |
| 侧边栏默认把「教学网」置于顶部，14 天内的考试与作业倒计时醒目提醒并支持一键加入日历。课件按原目录折叠分组，支持 PPTX 生成笔记，行内直达已有笔记与转写。 | 跨整门课的笔记、转写与课件提问，内置「核心概念与公式汇总」「易混淆知识点对比」「出 5 道考前自测题」快捷模板，每条回答均附带可点击跳转的原文引用。 |
| [![本学期课程资料库、目录分组、近期截止与快捷入口](screenshots/teaching-library-080.webp)](screenshots/teaching-library-080.webp) | [![整门课 AI 复习问答面板与快捷复习模板](screenshots/teaching-review-080.webp)](screenshots/teaching-review-080.webp) |

资料保存在你选择的文件夹。每门课下分 `课件`、`作业`、`笔记`、`视频`，转写稿和整理后的笔记都能用任意 Markdown 编辑器打开。

## 第一次使用

1. 从官网下载页选择安装包。Windows 选 x64 EXE。Mac 按芯片选择 Apple 芯片或 Intel 版 DMG。Linux x64 选 AppImage。[官网下载](https://oceanlby.github.io/pku-learner/#download)
2. 打开「设置 → 教学网」，用自己的校园卡账号登录。
3. 选择资料保存文件夹，在「教学网」点击「立即同步」。
4. 如需 AI 功能，在「设置 → AI 模型」填写对应服务的 Key。回放语音转写用硅基流动中国站，教学网的笔记整理、复习问答和公告摘要用 DeepSeek 官方 API。

## 手机与鸿蒙使用方式

- **Android**：下载 Release 中的 `pku-learner-1.0.0-android.apk` 直接安装，在「设置 → 同步与设备」配对电脑后即可在底部「教学网」浏览资料、阅读 PDF、离线缓存笔记、闪卡自测、全文检索与编辑笔记。
- **iOS**：下载 `pku-learner-1.0.0-ios-unsigned.ipa`（可使用 AltStore / SideStore / Sideloadly 或个人证书签名安装），或直接在 Safari 打开电脑同步地址并「添加到主屏幕」。
- **鸿蒙（HarmonyOS / HarmonyOS NEXT）**：在华为浏览器打开电脑局域网同步地址 → 菜单「添加到桌面」，即可免安装全屏作为独立应用使用。

## 资料与隐私

教学网登录信息经系统安全存储加密保存，Linux 需要启用并解锁系统密钥环。PDF / PPTX 文字、扫描页和回放关键画面在本机提取。使用语音转写时，音频分段发送给硅基流动。使用 AI 整理或问答时，相关文本发送给所配置的模型服务。

Windows 安装包未经代码签名，macOS 安装包未经 Apple 公证，首次打开时系统可能显示提示。安装后可在应用内检查更新，下载的更新包会经过 SHA-256 校验。

<details>
<summary>查看日历、邮件和其他学习工具</summary>

用日历安排课表和截止时间，从收件箱整理邮件待办，或用论文库阅读 PDF、翻译段落和检索文献。应用还提供日常笔记、项目管理，以及终端、Git 和 Codex 会话入口。

| 今天 | 日历 | 邮件 |
| --- | --- | --- |
| [![今天页面中的日程和任务](screenshots/today.png)](screenshots/today.png) | [![按周查看课表和个人日程](screenshots/calendar.png)](screenshots/calendar.png) | [![邮件收件箱的分类与简报](screenshots/inbox.png)](screenshots/inbox.png) |

</details>
