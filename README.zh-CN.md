# Git GUI Expand

<img src="assets/icons/app_icon.png" alt="Git GUI Expand 图标" width="96">

[English](README.md) | 简体中文 | [繁體中文](README.zh-TW.md)

[![Linux CI](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-ci.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-ci.yml)
[![Linux Release](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-release.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/linux-release.yml)
[![Windows CI](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-ci.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-ci.yml)
[![Windows Release](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-release.yml/badge.svg)](https://github.com/CY68GI/Git_Gui_Expand/actions/workflows/windows-release.yml)
![platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011%20%7C%20Linux%20amd64-0078D4)
![license](https://img.shields.io/badge/license-MIT-blue)

## 软件截图

| 主页面 | 操作计划 |
| --- | --- |
| <img src="docs/images/start-page.png" width="480" alt="主页面"> | <img src="docs/images/operation-plan.png" width="480" alt="操作计划"> |

| 远端管理 | 外观设置 |
| --- | --- |
| <img src="docs/images/remote-management.png" width="480" alt="远端管理"> | <img src="docs/images/appearance-settings.png" width="480" alt="外观设置"> |

Git GUI Expand 是一个通过左右双栏界面操作已有 Git 仓库的 Flutter 桌面应用。
Windows 10/11 和 Debian/Ubuntu AMD64 是发布运行目标；共享代码开发以 Linux
为主，各平台安装包均在原生主机构建和验收。所有文件和提交变更都通过本机
Git CLI 执行。

当前版本：`0.13.1`

远程仓库：<https://github.com/CY68GI/Git_Gui_Expand>
Gitee 镜像：<https://gitee.com/CY68EWZRY/Git_Gui_Expand>

## 当前支持

- Windows 10/11 和 Linux AMD64 DEB 为当前发布运行目标。
- 选择并打开已经初始化的 Git 仓库根目录。
- 可打开空白文件夹，并询问是否立即执行 `git init`。
- 可从 HTTPS、SSH 或本地 Git 地址克隆仓库。
- 对没有配置任何远端的仓库，可清除 `.git` 元数据；工作文件保留，
  软件会明确说明历史、分支和索引将永久丢失。
- Windows 使用标准“打开”对话框，Linux 使用系统文件夹选择器。
- 启动页显示最近打开的 Git 仓库，可快速重新打开或移除记录。
- 打开项目后可从顶部“项目目录”直接在 Windows 资源管理器中打开当前仓库。
- 左右两个资源面板独立浏览同一仓库，可分别进入不同目录。
- 文件夹和文件复选框选择，支持跨目录保留批量选择。
- 文件行右键菜单支持在资源管理器中定位文件，或使用系统默认应用打开。
- 剪切、复制、粘贴、重命名和左右面板间批量移动。
- 所有仓库修改先进入可检查、可移除的待执行操作计划，确认后才逐步运行 Git。
- 执行前重新检查仓库、路径和远端状态；状态变化时停止计划、显示漂移详情并提供恢复入口。
- 提交前检查有效 Git 作者和提交者身份，执行时再次复核，避免 Git 身份缺失导致部分执行。
- 带危险确认的批量删除，支持已跟踪、未跟踪和忽略内容。
- 当前活动面板决定粘贴目标文件夹。
- 支持推送当前分支，自动检查 upstream，并在需要时设置 `origin` 或首个远程。
- 可查看 upstream、ahead/behind，并通过执行计划获取当前 upstream 或全部远端。
- 安全 Pull 仅允许干净、未分叉的落后分支，通过 Fetch 后执行 `git merge --ff-only`。
- 支持同时管理 GitHub、Gitee、GitLab、Bitbucket 和通用 Git 远端。
- 可查看所有远端、添加/修改/删除远端，并可逐项推送或推送到全部远端。
- 可备份并清空选定远端历史，把目标分支替换为一个空根提交并删除其它分支和标签；
  本地文件不变，但本地分支与索引同步为空，文件随后显示为未跟踪；受保护分支会阻止操作。
- 实时显示 Git 状态，可把暂存、取消暂存和提交说明加入执行计划。
- 可创建、切换、重命名和删除本地分支，分支操作同样先进入执行计划。
- 可创建、查看、应用、弹出和删除 Git Stash，并支持包含未跟踪文件。
- 显示仓库名称、分支、仓库总大小、文件数量、待提交数量和每个文件大小。
- 大小单位支持 IEC 二进制、SI 十进制、Byte 和 bit。
- 支持跟随系统、浅色和深色三种显示模式，并提供经典绿、海洋蓝、星夜紫、
  琥珀金和玫瑰红五种配色方案。
- 设置提供语言页面，支持 English、简体中文和繁體中文；默认跟随操作系统语言。
- 系统字体通过一个可搜索选择窗口管理，默认使用内置 Noto Sans SC / 思源黑体；
  系统字体目录只在首次打开选择窗口时读取。
- 内置 Inter UI、Noto Sans SC、IBM Plex Sans 三款 OFL 开源 UI 字体。
- 字体大小仅提供 90%、100%、110% 三档，并在数据模型中限制安全范围。
- 所有窗口、任务栏、可执行文件、macOS 预留图标集和应用内品牌使用同一圆角矩形树形图标。
- 普通日志记录关键事件，详细日志记录导航、选择、设置、更新及每条 Git 命令和输出。
- 普通日志和详细日志使用当前界面语言生成；Git 原始命令及技术错误内容保持原样。
- 在“设置 → 关于”中可一键创建指向稳定 Launcher 的桌面快捷方式。
- 在“设置 → 关于”中显示 `git_gui_expand` 和 `GitGuiExpandLauncher` 的实际文件版本。
- 在“设置 → 关于”中可扫描旧版本与安装包，并一键清除。
- 全新解压目录缺少版本标记时，Launcher 可从唯一有效的 `versions/<版本>` 自动恢复，
  也支持直接运行根目录中平铺的 Release 文件。
- 新增应用内使用指南和 [完整使用指南](docs/USER_GUIDE.zh-CN.md)。
- 设置、日志、选择器临时文件等运行数据统一保存在软件目录的 `userdata` 文件夹。
- 通过 GitHub Releases API 检查并自动安装更新，完成后自动重启。
- 使用稳定 Launcher 与独立版本目录完成热更新和启动失败自动回滚。
- 新版本通过启动检查后只保留当前版本，自动清理其他版本、更新 ZIP 和临时解压目录。
- 项目使用 Git 标签版本控制，推送 `v*` 标签会触发 Windows 与 Linux Release 构建与上传。
- Linux 是当前主要开发和 Linux 构建验证环境，但尚未作为受支持的 Linux 发行版；macOS 暂缓开发。

## Git 功能覆盖

图例：`✅` 已在软件中实现，`❌` 当前未实现。

| Git 功能 | 状态 | 说明 |
| --- | --- | --- |
| 打开已初始化仓库 | ✅ | Windows 标准选择器和最近仓库记录 |
| `git init` 初始化仓库 | ✅ | 一次性预览、目标复核和明确确认 |
| `git clone` 克隆仓库 | ✅ | 预览窗口、目标复核和明确确认 |
| 清除 Git 元数据（`.git`） | ✅ | 作为独占计划步骤；仅在未配置远端时允许，工作文件保留 |
| `git status` 状态 | ✅ | 显示分支、暂存、未暂存和未跟踪状态 |
| 列出已跟踪和未跟踪文件 | ✅ | 遵循 `.gitignore` |
| 选择性暂存 / 按块暂存 | ❌ | 当前暂存全部或不暂存 |
| `git add -A` 暂存全部 | ✅ | 先进入执行计划并确认 |
| 取消暂存全部 | ✅ | 保留工作区文件内容 |
| `git commit` 提交全部更改 | ✅ | 必须填写说明并确认执行 |
| amend、sign-off、GPG 签名提交 | ❌ | 未实现 |
| Diff 查看器 | ✅ | 只读查看工作区、暂存区和 `HEAD` 变更 |
| 块编辑器 | ❌ | 尚未提供代码块选择和编辑 |
| `git mv` 重命名和移动 | ✅ | 支持文件和文件夹 |
| 通过 Git 对象与索引复制 | ✅ | Git 没有原生 `git cp` |
| `git rm` / `git clean` 删除 | ✅ | 需要危险操作确认 |
| 显示当前分支 | ✅ | 在提交工作区显示 |
| 创建、切换、重命名、删除分支 | ✅ | 本地操作先进入执行计划 |
| Merge、rebase、cherry-pick | ❌ | 未实现 |
| Reset、revert、restore 界面 | ❌ | 内部 reset 仅供清空远端历史使用 |
| `git stash` | ✅ | 支持创建、应用、弹出、删除和包含未跟踪文件 |
| 创建、删除、推送标签 | ❌ | Release 标签由外部工具管理 |
| Git 日志、分支图、blame、reflog | ❌ | 软件操作日志不是 Git 历史 |
| Git grep / bisect | ❌ | 未实现 |
| 冲突编辑器 | ❌ | 未实现 |
| 查看、添加、修改、删除远端 | ✅ | 支持多个平台远端 |
| 推送当前分支 | ✅ | 支持单个或全部远端，并可设置 upstream |
| Fetch | ✅ | 当前 upstream/全部远端 Fetch 先进入计划；部分失败时保留成功更新 |
| Pull | ✅ | 仅限干净且已跟踪的落后分支；Fetch 后 `git merge --ff-only`，分叉时拒绝 |
| 清空远端历史 | ✅ | 强确认后以空根提交原子替换 |
| SSH/HTTPS 认证 | ✅ | 由系统 Git 凭据机制处理 |
| 子模块、worktree、sparse checkout | ❌ | 未实现 |
| Git LFS | ❌ | 未实现 |
| Hooks 编辑器 | ❌ | 未实现 |
| Archive / bundle / fsck / gc 界面 | ❌ | 未实现 |

## 只读变更审查

在提交工作区点击“审查”，或直接点击变更文件，可以查看工作区、暂存区和
`HEAD` 三种范围的统一 Diff。审查界面显示“工作区 → 暂存区 → 本地分支 → 远端”
状态链、文件状态徽标、新旧行号，以及二进制或超大差异的明确提示。宽屏使用
可拖动高度的底部审查区，窗口受限时切换为全屏。

本次功能严格只读，不会暂存、取消暂存、丢弃或提交任何内容。按文件暂存、
按代码块暂存、提交选项、历史、恢复、分支和冲突处理仍分别通过后续独立变更实现。

## 环境要求

运行已发布软件：

- Windows 10/11 x64，或 Debian/Ubuntu AMD64 系统。
- Git `2.40+`；Linux DEB 会把 Git 声明为依赖，Windows PortableGit 包可内置 Git。

进行源码开发：

- Linux 开发使用 Ubuntu 26.04、ext4 工作区、Flutter 3.47.9、Dart 3.13.7、
  Linux Git、GTK3 和[开发环境](docs/DEVELOPMENT_ENVIRONMENTS.md)中的固定工具链。
- Windows 开发使用 Flutter 3.47.9、Dart 3.13.7、Git `2.40+` 和 Visual Studio
  的“使用 C++ 的桌面开发”工作负载。
- Linux 与 Windows 检出目录分别保存 `.dart_tool`、`build` 和包缓存。

Linux 通过 AMD64 Debian 安装包发布；macOS 仍暂缓。

确认基础环境：

```powershell
flutter --version
dart --version
git --version
```

## 下载选择

请从 [GitHub Releases](https://github.com/CY68GI/Git_Gui_Expand/releases)
或 [Gitee Releases](https://gitee.com/CY68EWZRY/Git_Gui_Expand/releases) 下载。

1. `Git_Gui_Expand-<tag>-windows-x64.zip`：推荐的标准包，需要自行从
   <https://git-scm.com/download/win> 安装 Git。软件始终优先使用系统中有效的 Git。
2. `Git_Gui_Expand-<tag>-windows-x64-PortableGit.zip`：包含固定版本
   PortableGit，适合无法单独安装 Git 的电脑。
3. `PortableGit-<版本>-64-bit-runtime.zip`：独立的 PortableGit 运行时更新包。
4. `git-gui-expand_<版本>-1_amd64.deb`：Debian/Ubuntu AMD64 安装包。

GitHub 会发布 Windows 包和 Linux DEB。为控制 Gitee 仓库的附件总配额，Gitee
只保留当前和上一版本的标准 Windows 包与 Linux DEB；PortableGit 包和运行时包
请从 GitHub 下载。

推荐标准包，因为系统 Git、SSH 和凭据管理器可以按照用户原有方式维护和更新。
PortableGit 包可在“设置 → Git”中选择把稳定的
`runtime/git/current/cmd` 加入当前用户或系统 `PATH`。每次修改前都会备份，
并且可以只移除软件管理的那一个条目。

## 运行与构建

每个原生目标都在自己的主机上构建，Flutter 无法从 Linux 交叉编译 Windows。

Linux 主导验证流程：

```bash
bash tool/bootstrap_linux_dev.sh
source "$HOME/.config/git_gui_expand/linux_env.sh"
bash tool/check_linux_dev_environment.sh
flutter doctor -v
flutter pub get
flutter gen-l10n
dart run tool/generate_l10n_registry.dart
dart run tool/validate_localizations.dart --arb-dir lib/l10n --report build/l10n_untranslated.json
dart run tool/validate_localization_scripts.dart lib/l10n
dart run tool/validate_localization_source.dart
flutter analyze
bash tool/test_linux.sh
flutter build linux --release
bash tool/package_linux_deb.sh --tag v0.13.1
```

Linux DEB 输出到 `dist/git-gui-expand_0.13.1-1_amd64.deb`，可通过
`sudo apt install ./git-gui-expand_0.13.1-1_amd64.deb` 安装。

Windows 原生验证流程：

```powershell
flutter pub get
flutter gen-l10n
dart run tool/generate_l10n_registry.dart
dart run tool/validate_localizations.dart --arb-dir lib/l10n --report build/l10n_untranslated.json
dart run tool/validate_localization_scripts.dart lib/l10n
dart run tool/validate_localization_source.dart
flutter analyze
pwsh -File tool/test_windows.ps1
flutter build windows --release
```

Release 输出目录：

```text
build\windows\x64\runner\Release\
```

普通推送和拉取请求会运行只读的 Linux 与 Windows 验证工作流，两者都是完成
发布证据前的必需检查。Windows 原生构建可由 Windows CI 或 Windows 虚拟机/实体机
完成；Linux 通过不能替代 Windows 验证或交互验收清单。不支持从 Linux 交叉编译
Windows、使用 Wine 作为发布构建环境，也不支持从 WSL 发布生产版本。

软件运行目标仓库必须已执行过 `git init`，并且选择的是仓库根目录，不是其子目录。

## 操作方式

1. 点击“打开 Git 仓库”，选择仓库根目录；也可以点击启动页的最近仓库卡片。
2. 在任一资源面板使用复选框勾选文件或文件夹。
3. 双击文件夹进入；点击面板即将其设为当前粘贴目标。
4. 右键单击文件，可选择“用文件资源打开”或“用默认打开方式打开”。
5. 使用工具栏或快捷键剪切/复制，再在目标面板执行粘贴。
6. 使用“重命名”或 `F2` 修改单个选中项。
7. 使用“删除”或 `Delete` 批量选择要删除的项目。
8. 在底部提交区填写说明，点击“加入提交计划”。
9. 点击“待执行 N”，检查所有路径、顺序和危险提示。
10. 确认后软件按顺序逐步执行 Git 操作。
11. 点击提交工作区的“远端”按钮管理、推送或清空选定远端。

打开项目后，顶部“项目目录”会直接打开当前仓库根目录。

| 快捷键 | 操作 |
| --- | --- |
| `Ctrl+O` | 打开仓库 |
| `Ctrl+X` | 将当前勾选项目放入剪切剪贴板 |
| `Ctrl+C` | 将当前勾选项目放入复制剪贴板 |
| `Ctrl+V` | 把粘贴到当前活动面板加入计划 |
| `F2` | 把重命名加入计划 |
| `Delete` | 把删除加入计划 |
| `Ctrl+A` | 全选当前面板可见项目 |
| `Ctrl+R` | 刷新仓库、状态与容量 |
| `Ctrl+Shift+U` | 把当前分支推送加入计划 |

资源快捷键由工作区焦点上的统一命令分发器处理。提交说明输入框、弹窗以及 Diff 等可选文本
区域会优先处理键盘输入，`Ctrl+C`、`Ctrl+A`、`Ctrl+V`、`Delete` 不会被文件命令抢占；
组合键必须完全匹配，详细日志会使用同一 `requestId` 记录快捷键的接收、拒绝、开始和完成状态。

## Git 行为

- 每项已支持 Git 能力都有可见入口、可理解预览、不可用原因、执行进度和结果；快捷键、
  按钮、命令面板及 AI 入口必须指向同一能力身份。
- Git 支持的仓库修改使用 Git 命令或 plumbing。直接文件系统行为仅限无原生 `git cp`
  时的索引复制、满足独立条件的 `.git` 删除、系统打开动作和便携软件数据维护。
- 重命名、移动使用 `git mv`。
- 未跟踪项目在移动或重命名前可能先通过 `git add --all -- <path>` 加入索引，
  否则 `git mv` 无法处理未跟踪项目。
- Git 不提供 `git cp`。复制通过 `git hash-object -w`、
  `git update-index --add --cacheinfo` 和 `git checkout-index -f` 完成；
  复制的文件会作为新增项进入索引。
- 提交前执行 `git add -A`，随后执行 `git commit -m <message>`。
- 删除已跟踪内容使用 `git rm -r -f`，未跟踪或忽略内容使用
  `git clean -f -d -x`。
- 推送已有 upstream 时执行 `git push`；否则使用 `origin` 或第一个远程并设置
  upstream。
- 远端管理通过 `git remote add/set-url/remove` 执行，平台根据 URL 自动识别。
- 清空远端通过 `git ls-remote` 查看分支/标签，先抓取到本地备份引用，再创建一个
  空根提交。执行前会重新读取全部引用与对象哈希；已知引用变化时立即拒绝。
  通过检查后使用 atomic push 和每个引用的 `--force-with-lease` 替换目标分支、
  删除其它分支和标签。确认时必须输入 `远端项目全称/目标分支`。
  受保护分支通常会导致整个操作被拒绝。
- 应用不会自动拉取或以普通操作改写本地提交历史；分支切换需在计划中确认，
  推送、删除和远端清空
  都需要在执行计划中明确确认。
- 冲突解决、分支图和自动拉取尚未实现；推送只处理当前分支，但支持多个远端。

## 设置与更新

字体、主题和大小设置保存在软件目录的 `userdata` 文件夹。字体默认值为
软件内置的 `Noto Sans SC / 思源黑体`，用户仍可切换为其他内置字体、系统字体
或“系统默认（自动适配）”。

字体页面保留三个内置字体入口，并把全部系统字体折叠为一个“系统自带”入口。
首次打开系统字体选择窗口时才会读取已安装字体，同一设置会话中后续打开会复用结果。
窗口顶部固定搜索框，列出自动系统默认、当前选择和匹配字体，并提供加载、无匹配及
清除搜索状态。点击字体后立即更新预览并返回；关闭或取消选择窗口不会改变草稿，
最终由“保存设置”持久化。软件内置字体来自 Google Fonts，使用 SIL Open Font
License，许可证位于 `assets/fonts`。字体大小限制为 90%–110%，避免过小或过大
导致界面布局损坏。字体页保留常驻滚动条，只有内容确实溢出时才显示紧凑的下方内容提示。

设置窗口分为五个页面：字体、语言、外观设置、单位设置和关于。保存后设置应用到
整个软件。语言页面使用 `English`、`简体中文` 和 `繁體中文` 自身文字显示选项，
默认跟随操作系统语言。关于页包含版本、项目仓库入口和人工智能协作致谢。

Windows 便携包的运行数据位于可执行文件旁的目录：

```text
<软件目录>/
  GitGuiExpandLauncher.exe
  current-version.txt
  pending-version.txt          # 仅更新准备完成后出现
  versions/
    0.13.1/                   # 当前唯一保留的版本
      maintenance/
        GitGuiExpandLauncher.exe
      git_gui_expand.exe
      data/
      version.json
  userdata/
    settings.json
    recent_repositories.json
    updates/
      launcher.log
    logs/
      normal-YYYY-MM-DD.log
      detailed-YYYY-MM-DD.log
```

因此 Windows 便携包目录必须可写。若安装到 `Program Files` 等受保护目录，
Windows 会阻止设置和日志写入；可将完整 Release 目录解压到用户可写的位置。
Linux DEB 安装版使用
`${XDG_DATA_HOME:-$HOME/.local/share}/git_gui_expand/userdata`。

请始终通过 `GitGuiExpandLauncher.exe` 启动软件。Launcher 会读取
`current-version.txt`，从 `versions/<版本>` 启动对应应用，并把共享数据目录设置为
根目录下的 `userdata`。

旧版本保存在 `%APPDATA%` 的设置会在首次启动时复制到新位置。日志查看器顶部提供
当前日志目录路径，并可直接打开该目录。

更新页面可以选择 GitHub 或 Gitee 公开 Releases API；中国大陆网络建议使用 Gitee。
新版 Release 不再上传单独的 `.sha256` 文件，更新器从 GitHub Release 资产元数据读取
SHA-256。使用 Gitee 镜像下载时，按相同标签和相同资产名匹配 GitHub 摘要。
无法取得可信摘要时会禁用自动安装，并继续提供“打开发布页”。
发现新版本后可以点击“立即更新并重启”：

1. 自动下载 Release 中的 Windows x64 ZIP；
2. 使用 GitHub 资产元数据中的 SHA-256 校验下载文件；
3. 解压并验证 `versions/<版本>` 内的 EXE、Flutter 数据和 `version.json`；
4. 将新版本目录移动到 `versions/<新版本>`；
5. 写入 `pending-version.txt`，应用退出；
6. 常驻 Launcher 原子切换 `current-version.txt` 并启动新版本；
7. 新版本 8 秒内异常退出时恢复上一版本，不清理版本目录；
8. 新版本通过启动检查后，只保留当前新版本，并清理其他版本和下载的更新包。

应用启动时也会主动执行上述清理。由于旧 Launcher 无法自行更新，发布包在版本
目录中携带维护用 Launcher；当前应用退出后，维护助手会重试覆盖根目录
`GitGuiExpandLauncher.exe`，确保后续启动使用新版 Launcher。

PortableGit 会独立存放在 `runtime/git/versions/PortableGit-<版本>-64-bit`，
`runtime/git/current.json` 记录当前和上一运行时。许可证、第三方声明和源码获取说明
见 [PortableGit 说明](docs/PORTABLEGIT.md)。

`v0.8.1` 起使用 Launcher 更新架构。`v0.8.0` 及更早版本的原 PowerShell 更新助手存在
进程未启动问题，必须先手动安装一次 Launcher 版本。`v0.8.1` 和 `v0.8.2` 的哈希校验还会
受 Windows PowerShell 文本编码影响，请手动安装一次 `v0.8.3`；安装后从 Launcher 启动，
后续版本可继续自动切换。
没有公开 Release、缺少 Windows x64 资产、缺少 SHA-256 或网络不可用时，会显示可重试
提示，不会执行不完整更新。

自动更新之外始终提供“打开发布页”按钮。网络较慢、自动更新材料不完整或用户希望
手动选择安装包时，可以直接打开当前所选平台的 Release 页面。

Release 页面中 Assets 上方的更新说明由 `tool/generate_release_notes.ps1` 自动生成，
只包含上一个 Git 标签到当前标签之间的 CHANGELOG 内容和提交记录，不再附加全部历史日志。

## 目录结构

```text
lib/
  app.dart
  core/
    constants/       # 应用信息与内置更新日志
    models/          # Git、文件项与设置模型
    localization/    # English、简体中文、繁體中文文案与系统语言解析
    services/        # Git、历史、字体、存储、日志、设置、更新和文件夹选择器
    theme/           # 浅色/深色主题
    utils/           # 路径和容量单位格式化
  features/
    commit/          # 提交工作区
    dialogs/         # 设置、远端管理、操作日志与更新日志
    explorer/        # 左右资源面板
    project/         # 应用框架与主工作区
    repository/      # 状态控制器
    start/           # 仓库打开页
windows/             # Windows Runner 与原生多版本 Launcher
linux/               # Linux 主导开发与构建验证 Runner
macos/               # 预留，未开发验证
docs/                # 架构、交互与平台路线
test/                # Git、远端、历史、字体、设置与启动页测试
assets/icons/        # 圆角矩形应用图标
assets/fonts/        # 软件内置 UI 字体与 OFL 许可证
tool/                # 图标、发布说明等构建辅助脚本
.github/workflows/   # Linux/Windows 只读验证与标签触发的 Linux/Windows Release
```

更多说明见 [开发环境](docs/DEVELOPMENT_ENVIRONMENTS.md)、
[架构文档](docs/ARCHITECTURE.md)、[交互说明](docs/UX.md)、
[贡献与安全约束](docs/CONTRIBUTING.md)、[平台指南](docs/platforms/README.md)、
[Windows 验收清单](docs/WINDOWS_ACCEPTANCE_CHECKLIST.md)、
[Linux DEB 验收清单](docs/LINUX_DEB_ACCEPTANCE_CHECKLIST.md) 和
[发布清单](docs/RELEASE_CHECKLIST.md)。

## 已知边界

- Linux 已用于主导开发和构建验证，但 Linux 桌面发行与系统集成尚未支持。
- 不支持从 Linux 交叉编译 Windows、使用 Wine 构建发布包或从 WSL 发布生产版本。
- Windows 文件名规则会主动拒绝尾随点/空格及 `<>:"|?*` 等非法字符。
- 空目录不会被 Git 跟踪，因此资源面板只显示包含 Git 文件的项目。
- 复制目录会复制其中 tracked/untracked 且未被 `.gitignore` 排除的文件。
- 最近仓库最多保存 10 条；不存在的路径和缺失 `.git` 的记录会自动移除。
- 当前没有内置冲突编辑器、分支图、自动拉取或撤销栈。
- 待执行计划保存在当前运行会话；关闭软件前应确认执行或清空计划。
- 清空远端依赖服务器支持 atomic push；受保护分支通常需要在托管平台临时解除保护。
- 软件数据固定在程序目录，运行用户必须对软件目录拥有写权限。

## 致谢

感谢 DeepSeek 与 ChatGPT Codex 在项目构思、代码实现、测试验证、文档编写与持续迭代中的协作。感谢 OpenSpec 为需求探索、变更规划、规范同步、任务审查与归档提供的结构化支持。

## 许可证

本项目使用 [MIT License](LICENSE)。
