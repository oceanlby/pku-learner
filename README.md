<div align="center">
  <img src="icon.png" width="76" height="76" alt="PKU Learner" />
  <h1>PKU Learner</h1>
  <p>面向北大学生的免费教学网本地客户端，把课件、回放、作业成绩和笔记按课程收好。</p>
  <p>
    <a href="https://oceanlby.github.io/pku-learner/#download"><strong>官网下载</strong></a>
    &nbsp;·&nbsp;
    <a href="https://github.com/oceanlby/pku-learner/releases/latest">最新发布</a>
    &nbsp;·&nbsp;
    <a href="https://oceanlby.github.io/pku-learner/#faq">常见问题</a>
  </p>
</div>

<p align="center">
  <a href="screenshots/showcase-hero.webp">
    <img src="screenshots/showcase-hero.webp" alt="PKU Learner 桌面端与手机端预览" width="100%" />
  </a>
</p>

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
| **macOS** | 已确认 v1.1.1 的 Apple 芯片版和 Intel 版均未通过 macOS 默认安全检查。请等待已签名并完成公证的版本。[Mac 安装说明](https://oceanlby.github.io/pku-learner/#mac-install) |
| **Linux** | 下载 `linux-x86_64.AppImage`（需解锁系统密钥环保存登录状态） |
| **Android** | 下载 `android.apk` 直接安装，在「设置 → 同步与设备」配对电脑 |
| **iOS** | 下载 `ios-unsigned.ipa`（用 AltStore / SideStore / Sideloadly 安装），或用 Safari 打开电脑同步地址添加到主屏幕 |
| **鸿蒙 HarmonyOS** | 华为浏览器打开电脑局域网同步地址 → 菜单「添加到桌面」即可作为全屏应用使用 |

## 上手步骤

1. 安装桌面版，在「设置 → 教学网」用校园卡账号登录并选一个本地资料目录。
2. 回到「教学网」点击「立即同步」。所有文件会按课程拆分为 `课件`、`作业`、`笔记`、`视频` 四个普通文件夹。
3. 如需把课堂回放转写为文字或用 AI 整理笔记，可在「设置 → AI 模型」填入自己的硅基流动中国站（语音转写）或 DeepSeek 官方 API Key；不配 Key 也不影响同步、阅读、检索、闪卡和手机同步。

## 隐私与说明

- **软件免费**：无订阅、无内购。仅在主动使用 AI 功能时按你填写的 API Key 由对应服务商计费。
- **数据在本地**：教学网登录凭据经操作系统安全存储加密保存在本机，不会上传第三方服务器，也不会发送给手机端。
- **Mac 安装说明**　v1.1.1 的两个 Mac 安装包均缺少 Apple 认可的开发者签名，也未经 Apple 公证。如果提示「已损坏，无法打开」，请取消打开。可用同一版本的 `SHA256SUMS.txt` 检查下载是否完整。即使文件一致，系统仍会检查签名和公证。反馈时请附上安装包文件名和 macOS 版本。[Apple 对这类提示的说明](https://support.apple.com/zh-cn/102445)
- **Windows 安装说明**　安装包尚无商业代码签名，首次运行时可能出现 SmartScreen 提示。请从官网下载并使用同一版本的 `SHA256SUMS.txt` 核对文件。
