# macOS Windows Friendly

在 Mac 上沿用 Windows 的编辑快捷键和按窗口切换习惯，同时保留终端里的 Ctrl、触控板手势和 macOS 的原生 Command 快捷键。默认会接管 Command + Tab，可以单独关闭。

**[交给 Agent 部署](AGENTS.md) · [软件清单与配置](docs/apps.md) · [外接屏自动恢复](docs/displays.md) · [测试与回退](#测试与回退)**

## 直接发给你的 Agent

```text
请参考 https://github.com/wuliyu007/macos-windows_friendly
先读 README.md 和 AGENTS.md，检查这台 Mac 上已有的配置和快捷键冲突。
我要完整方案，保留 Pathsta、Maccy 和 Snipaste 的功能。优先复用已有软件。
备份后合并快捷键和窗口切换，按软件清单设置 Finder、鼠标和窗口。
只有在我确认当前外接屏就是固定工位且布局正确时，才采集这台电脑的双屏配置。
不要购买软件、卸载旧工具、清空历史或上传本机数据。权限验证由我在本机完成。
完成后按验收表逐项测试，告诉我实际改动、未验证项、备份位置和恢复方法。
```

只想试改键和窗口切换时，将“我要完整方案”及后续功能选择改为“只安装 Hammerspoon 核心，其他软件、显示器和系统设置都不动”。

## 每天怎么用

| 按键 | 行为 |
| --- | --- |
| Ctrl + Z / X / C / V | 撤销、剪切、复制、粘贴 |
| Ctrl + F / A / S | 查找、全选、保存 |
| Ctrl + H | 发送 ⌘H，通常隐藏当前应用。浏览器历史记录等原快捷键会被覆盖 |
| Option + L | 锁屏 |
| Option + Tab 或 Command + Tab | 按最近使用顺序切换窗口。同一应用的多个窗口可分别选择 |
| 上述切换键再加 Shift | 逆序选择。按住修饰键继续按 Tab，松开所有修饰键确认 |
| **Ctrl + Shift + P** | **全局暂停或恢复**。暂停时放行其他键，Command + Tab 恢复系统行为，自动调屏也暂停 |
| Ctrl + Option + Command + R | 仅配好双屏模块后生效，手动恢复工位布局 |

只重映射表中的单独 Ctrl 组合。原生 Command 编辑键照常使用。窗口列表使用图标和标题，包含最小化窗口，不采集窗口画面。暂停状态在重载配置后重置。

**终端和 SSH** 使用前台应用判断。Terminal、iTerm2、Warp、Ghostty、electerm、Netcatty、Termius 等默认排除编辑映射和锁屏键。暂停键和窗口切换仍然全局生效。浏览器 SSH、VS Code 内置终端、虚拟机和远程桌面跟随宿主应用，使用时可以先暂停，或把整个宿主加入排除列表。安全输入可能临时阻止[键盘监听](https://www.hammerspoon.org/docs/hs.eventtap.html#isSecureInputEnabled)，不要为此关闭安全输入。

## 快速安装

基于 macOS 27、Hammerspoon 1.1.1 和 displayplacer 1.4.0 整理。[Hammerspoon v1 维护状态](https://github.com/Hammerspoon/hammerspoon/issues/3916)已变化，其他主版本请先测试。**安装脚本只写当前用户的 Hammerspoon 配置**，不会安装额外应用、修改系统偏好、创建开机任务或申请管理员权限。

1. 下载仓库并检查脚本。在已有 Hammerspoon 时跳过安装软件这一步。

   ```bash
   git clone https://github.com/wuliyu007/macos-windows_friendly.git
   cd macos-windows_friendly
   ./scripts/install.sh --dry-run
   # 缺少 Hammerspoon 且已安装 Homebrew 时执行
   brew install --cask hammerspoon
   ```

2. 新配置运行 `./scripts/install.sh`。脚本将文件放入 `~/.hammerspoon/windows_friendly/`，并在 `~/.hammerspoon/init.lua` 加入加载入口。已有非空配置时会先停止，按下方合并说明处理。重复安装会更新受管模块，保留本地选项和显示器配置。
3. 打开 Hammerspoon，在「系统设置 → 隐私与安全性 → 辅助功能」中允许它控制电脑。按 [Hammerspoon 入门说明](https://www.hammerspoon.org/go/) 重新加载配置，检查控制台没有报错。需要开机生效时在偏好设置中打开 **Launch Hammerspoon at login**。
4. 先在文本编辑器测试 Ctrl+A、Ctrl+C，再按 Ctrl+Shift+P 检查暂停和恢复。若按一次切两次，检查是否另有 Karabiner、AltTab、DockView 或其他脚本处理同一组合键。

### 已有配置怎么合并

先读原入口和它加载的模块，确认自定义目录、软链接、快捷键和已有窗口切换器。普通文件且末尾能追加 Lua 语句时，运行 `./scripts/install.sh --merge`。脚本先在 `~/.hammerspoon/windows_friendly_backups/` 备份原入口及原受管目录，再追加两行。后续升级也会生成备份。

如果使用软链接、顶层 `return`、自定义配置目录或已有同类脚本，请手动合并。将 `hammerspoon/` 下的三个模块复制到实际配置目录的 `windows_friendly/`，把 `options.example.lua` 复制为同目录的 `options.lua`。在原配置正常执行且位于顶层返回之前的位置加入以下一行，保持只有一个入口。

```lua
dofile(hs.configdir .. "/windows_friendly/start.lua")
```

手动安装时不要混用自动安装与卸载。双屏采集脚本只支持默认目录下由脚本管理的安装。

### 调整使用习惯

编辑本机 `~/.hammerspoon/windows_friendly/options.lua` 并 Reload Config。可参考[选项模板](hammerspoon/options.example.lua)。

| 选项 | 设置方法 |
| --- | --- |
| 保留系统 Command + Tab，仅接管 Option + Tab | `commandTab = false` |
| 完全使用其他切窗工具 | `switcher = false` |
| 在 VS Code 全局保留 Ctrl 键 | `extraExcludedIDs = {"com.microsoft.VSCode"}` |
| 排除其他终端 | 在 `extraExcludedNames` 中加入应用名称，或在 `extraExcludedIDs` 中加入应用标识符 |
| 暂停显示器模块，保留快捷键 | `displays = false` |

## 完整桌面搭配

| 需求 | 完整方案 | 取舍 |
| --- | --- | --- |
| 鼠标滚轮、窗口贴边、绿色按钮缩放 | BetterTouchTool | 商业软件。只需反转滚轮可选 LinearMouse |
| Finder 地址栏 | **Pathsta** | 可点击、粘贴、Tab 补全。核对系统和芯片要求 |
| 剪贴板历史、固定常用条目 | **Maccy** | 不同时开启两套历史采集 |
| 截图、标注、贴图置顶 | **Snipaste** | 单纯截图也可使用系统快捷键 |
| 临时防休眠 | Caffeinated | 按需打开，或使用系统的 caffeinate |
| 重新接回固定显示器 | Hammerspoon + displayplacer | 自行采集工位布局，未采集时不启用 |

[软件配置指南](docs/apps.md)包括 Finder 路径栏、扩展名、滚动条、程序坞、鼠标与触控板分离、隐藏菜单栏图标，以及旧工具如何避免冲突。保留这些功能不需要上传原软件预设。

[双屏配置指南](docs/displays.md)介绍如何记住外屏为主、笔记本为副的布局。按物理显示器识别，重新接入时恢复一次，唤醒时参考睡前状态。平时手动切换镜像不会被定时脚本反复改回。换扩展坞导致屏幕标识变化时需要重新采集。

## 测试与回退

在仓库根目录运行以下离线测试。后两项需要独立的 Lua 5.4 解释器。测试使用临时目录、合成按键和虚拟显示器数据，不会给正在使用的窗口发按键或切换屏幕。

```bash
./tests/install.sh
lua tests/shortcuts.lua
lua tests/desk.lua
```

实机检查见 [Agent 验收表](AGENTS.md#验收表)。遇到冲突先按 **Ctrl + Shift + P**。若该键本身不工作，退出 Hammerspoon 可立即停止本项目的监听。退出也会停下其他 Hammerspoon 功能。

脚本安装的版本执行 `./scripts/install.sh --uninstall`，再 Reload Config。脚本会备份后移走受管目录，并移除能精确匹配的末尾入口。若入口后又加了其他内容，先手动删除本项目的两行，再重新运行卸载。手动安装的版本只移除自己的加载行和模块。回退不会自动还原外部软件开关或重排当前桌面。

请勿提交 `desk_profile.lua`、本机 `options.lua`、备份、屏幕输出、日志、授权文件、剪贴板历史或真实业务截图。反馈问题时只给复现步骤、系统和软件版本，以及脱敏后的错误信息。
