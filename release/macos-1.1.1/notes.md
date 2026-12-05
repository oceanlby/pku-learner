## macOS 安装与启动修复

**PKU Learner 永久免费。** v1.1.1 的 Mac 安装包已在原下载地址重新打包，修正了可能导致 Electron 框架在主窗口出现前被系统拒绝加载的签名配置。已经下载过 v1.1.1 且打开时闪退的用户，请重新下载并替换「应用程序」里的 PKU Learner，保留课程资料目录。

| 「关于本机」显示 | 正式安装包 | 新包 SHA-256 前 12 位 |
| --- | --- | --- |
| Apple M 系列芯片 | [下载 Apple 芯片版](https://github.com/oceanlby/pku-learner/releases/download/v1.1.1/pku-learner-1.1.1-mac-arm64.dmg) | `{{arm64_short}}` |
| Intel 处理器 | [下载 Intel 版](https://github.com/oceanlby/pku-learner/releases/download/v1.1.1/pku-learner-1.1.1-mac-x64.dmg) | `{{x64_short}}` |

1. 在「终端」输入 `shasum -a 256` 并加一个空格，把 DMG 拖入终端后按回车。请将完整的 64 位结果与清单中同名文件逐字核对。[完整 SHA-256 清单](https://github.com/oceanlby/pku-learner/releases/download/v1.1.1/SHA256SUMS.txt)
2. 双击 DMG，把 PKU Learner 拖到访达的「应用程序」。如果已安装旧包，请先退出旧应用，再按访达提示替换。
3. 从「应用程序」双击 PKU Learner。此包采用本地临时签名，未经 Apple 公证。如果 macOS 提示无法验证开发者，请先关闭提示。确认信任这份下载后，在「系统设置 → 隐私与安全性」找到明确写着 PKU Learner 的「仍要打开」，按提示在本机完成认证。[Apple 首次打开说明](https://support.apple.com/zh-cn/102445)
4. 打开「教学网」，用 `⌘Q` 完全退出，再从「应用程序」打开一次。

带 `manual-r1` 的旧链接也已换成对应芯片的新版 DMG。使用这些文件名时请下载更新后的[手动包校验清单](https://github.com/oceanlby/pku-learner/releases/download/v1.1.1/SHA256SUMS-mac-manual-r1.txt)。若校验不一致，或系统提示「已损坏」「将损坏你的电脑」，请停止安装该文件。

Apple 芯片（macOS {{arm64_os}}）和 Intel（macOS {{x64_os}}）构建机都已从「应用程序」两次打开教学网页面，并运行随包的 PDF、OCR 和音频工具。反馈中 macOS 26.6.2 的浏览器下载及首次管理员授权流程仍待用户环境复验。
