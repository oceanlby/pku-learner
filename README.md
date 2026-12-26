<div align="center">
  <img src="icon.png" width="76" height="76" alt="PKU Learner" />
  <h1>PKU Learner</h1>
  <p>面向北大学生的永久免费教学网本地客户端，把课件、回放、作业成绩和笔记按课程收好。</p>
  <p>
    <a href="https://oceanlby.github.io/pku-learner/#download"><strong>官网下载</strong></a>
    &nbsp;·&nbsp;
    <a href="https://github.com/oceanlby/pku-learner/releases/latest">最新发布</a>
    &nbsp;·&nbsp;
    <a href="https://oceanlby.github.io/pku-learner/#faq">常见问题</a>
  </p>
</div>

<p align="center">
  <a href="screenshots/review-210.png">
    <img src="screenshots/review-210.png" alt="PKU Learner 复习中心" width="100%" />
  </a>
</p>

## v2.1.0 考前 10 分钟

复习中心统一了当前场次，手机首屏可以直接续读。点「考前 10 分钟」练习错页、重点和闪卡，随时查看备忘与公式。倒计时可暂停，结束后可以只重刷不会的内容。已下载的离线副本也可进行只读速练。

进入概览或只复习 PDF 时无需加载整门课的笔记，跨课练习会复用未改动的卡片。已包含 v2.0.1 的六项修复。

> Android v2.1.0 沿用 v2.0.1 的独立应用 ID 和固定签名，可从 v2.0.1 覆盖升级。v2.0.0 及更早版本无法直接覆盖安装，新旧应用可并存。请保留旧应用，在新版重新配对电脑并下载离线包。手机独有内容不会自动迁移，请先另行保存。

从「教学网 → 复习中心」进入，或在「成绩与进度」点击某场考试的「开始复习」。核对考场与座位，勾选课件、复习页段和笔记，继续上次阅读。可随时标记不会页、练往年卷，或在冲刺队列集中重做错页和闪卡。

- **A4 速查纸** 可选择笔记重点、闪卡和页码摘录。先看实际 PDF 页数，再决定是否删减或调整排版。
- **离线检查** 在电脑上准备本课程的手机离线包，手机与电脑配对后进入同一课程的「手机离线」下载。离线副本只读，考前请核对准备时间、可读数和失败项。
- **学习记录备份** 在「备份与恢复」导出本机记录。A4 草稿需要单独勾选，只能在原资料库恢复。课程文件夹仍需另行备份。

## 主要功能

- **教学网资料本地归档**：登录校园卡账号后按学期同步教学内容、教学大纲、参考资料、作业附件与个人成绩；支持 PDF、PPTX、DOCX 与常见压缩包，按课程原目录保存到本机文件夹。
- **跨课程全文检索**：一个关键词同时查本学期的 Markdown 笔记、课堂语音转写、已提取课件正文和课程说明，点开结果直接跳到对应页或段落。
- **双栏对照与内联编辑**：支持讲义配笔记、笔记配带时间段的课堂转写左右对照；正文可直接编辑保存 Markdown、导出 PDF，手改冲突可对比合并。
- **闪卡自测与成绩总览**：按课程笔记章节自动提取复习闪卡（支持 LaTeX 公式、掌握度记录，无需 AI 费用）；独立总览页汇总本学期各科分数、已交/待交作业和 14 天截止（支持导出 `.ics` 导入系统日历）。
- **手机与鸿蒙离线看**：桌面版内置局域网同步服务，配对手机后可查课、流式看 PDF、下载全格式附件、编辑笔记；提前点击「离线缓存笔记」，电脑休眠或没网时也能照常看笔记、刷闪卡。

## 界面预览

| 双栏对照与公式笔记 | 跨课程全文检索 |
| :---: | :---: |
| [![双栏对照阅读器](screenshots/showcase-split.webp)](screenshots/showcase-split.webp) | [![跨课全文搜索](screenshots/showcase-search.webp)](screenshots/showcase-search.webp) |
| **本地闪卡自测** | **本学期成绩与进度** |
| [![闪卡自测](screenshots/showcase-flashcards.webp)](screenshots/showcase-flashcards.webp) | [![成绩与进度总览](screenshots/showcase-overview.webp)](screenshots/showcase-overview.webp) |

## 下载与平台支持

所有安装包均由 GitHub Actions 自动构建并附带 `SHA256SUMS.txt` 校验文件，前往 [官网下载页](https://oceanlby.github.io/pku-learner/#download) 或 [Releases](https://github.com/oceanlby/pku-learner/releases/latest) 获取。

| 平台 | 安装方式 |
| --- | --- |
| **Windows** | 下载 `Setup-*-win-x64.exe` 直接安装 |
| **macOS** | 在「关于本机」查看芯片，选择 Apple 芯片或 Intel 的 DMG 安装。[Mac 安装步骤与下载](https://oceanlby.github.io/pku-learner/#mac-install) |
| **Linux** | 下载 `linux-x86_64.AppImage`（需解锁系统密钥环保存登录状态） |
| **Android** | 首次使用可安装 `android.apk`，在「设置 → 同步与设备」配对电脑 |
| **iOS** | 下载 `ios-unsigned.ipa`（用 AltStore / SideStore / Sideloadly 安装），或用 Safari 打开电脑同步地址添加到主屏幕 |
| **鸿蒙 HarmonyOS** | 华为浏览器打开电脑局域网同步地址 → 菜单「添加到桌面」即可作为全屏应用使用 |

### macOS v2.1.0 手动安装

Mac 版采用本地临时签名，未经 Apple 公证。升级时请手动下载 DMG 并替换应用，保留原有课程资料目录。

1. 在「关于本机」查看芯片。Apple M 系列选 `pku-learner-2.1.0-mac-arm64.dmg`，Intel 选 `pku-learner-2.1.0-mac-x64.dmg`。同时下载最新的 `SHA256SUMS.txt`。[v2.1.0 发布附件](https://github.com/oceanlby/pku-learner/releases/tag/v2.1.0)
2. 在「终端」输入 `shasum -a 256` 加一个空格，将 DMG 拖入终端后按回车。输出的校验值须与清单中同名文件逐字一致。
3. 双击 DMG，在访达中把 PKU Learner 拖入「应用程序」。若已有旧版，请先退出旧应用，按提示替换，再从「应用程序」里双击打开。
4. 若系统提示无法验证开发者，请关闭提示，在「系统设置 → 隐私与安全性」找到明确写着 PKU Learner 的「仍要打开」。如果愿意信任此文件，请点按、确认，并按系统提示输入本机管理员密码。
5. 进入「教学网」，按 `⌘Q` 完全退出，再从「应用程序」双击打开一次。

如果校验不一致、出现「已损坏」或「将损坏你的电脑」，或设备策略阻止允许该应用，请停止安装该文件。[Apple 对这类提示的说明](https://support.apple.com/zh-cn/102445)

## 上手步骤

1. 安装桌面版，在「设置 → 教学网」用校园卡账号登录并选一个本地资料目录。
2. 回到「教学网」点击「立即同步」。所有文件会按课程拆分为 `课件`、`作业`、`笔记`、`视频` 四个普通文件夹。
3. 如需把课堂回放转写为文字或用 AI 整理笔记，可在「设置 → AI 模型」填入自己的硅基流动中国站（语音转写）或 DeepSeek 官方 API Key；不配 Key 也不影响同步、阅读、检索、闪卡和手机同步。

## 隐私与说明

- **软件永久免费**，无订阅、无内购。仅在主动使用 AI 功能时按你填写的 API Key 由对应服务商计费。
- **数据在本地**：教学网登录凭据经操作系统安全存储加密保存在本机，不会上传第三方服务器，也不会发送给手机端。
- **Windows 安装说明**　安装包尚无商业代码签名，首次运行时可能出现 SmartScreen 提示。请从官网下载并使用同一版本的 `SHA256SUMS.txt` 核对文件。
