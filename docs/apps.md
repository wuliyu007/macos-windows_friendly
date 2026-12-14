# 软件清单与配置

这套配置保留 Finder 可编辑地址栏、剪贴板历史和截图贴图。只想改键时，先配置 Hammerspoon 即可。下表的“登录启动”描述完整方案，不要求每台 Mac 都安装所有应用。

| 软件 | 用途 | 启动方式 | 安装来源 |
| --- | --- | --- | --- |
| [Hammerspoon](https://github.com/Hammerspoon/hammerspoon) | Ctrl 快捷键、锁屏、按窗口切换、可选的外接屏恢复 | 登录启动 | [brew install --cask hammerspoon](https://formulae.brew.sh/cask/hammerspoon) |
| [BetterTouchTool](https://folivora.ai/)（BTT） | 外接鼠标滚轮反转、拖动窗口贴边 | 登录启动 | [brew install --cask bettertouchtool](https://formulae.brew.sh/cask/bettertouchtool)，商业软件 |
| [Pathsta](https://github.com/elwan-l1/pathsta) | 在 Finder 路径栏直接输入路径，支持 Tab 补全 | 登录启动 | [官方发行包](https://github.com/elwan-l1/pathsta/releases)，检查系统与芯片要求 |
| [Maccy](https://github.com/p0deje/Maccy) | 查找、复用和固定剪贴板历史 | 登录启动 | [brew install --cask maccy](https://formulae.brew.sh/cask/maccy) |
| [Snipaste](https://www.snipaste.com/) | 截图、标注、将图片贴在桌面供对照 | 登录启动 | [brew install --cask snipaste](https://formulae.brew.sh/cask/snipaste) |
| [Caffeinated](https://apps.apple.com/app/id1362171212) | 演示或长任务期间临时防休眠 | 按需打开 | Mac App Store，注意与 Caffeine 区分 |
| [displayplacer](https://github.com/jakehilborn/displayplacer) | 读取、恢复当前 Mac 的显示布局 | 由 Hammerspoon 按事件调用 | [brew install displayplacer](https://formulae.brew.sh/formula/displayplacer)，见[双屏配置](displays.md) |

## 先检查，再安装

1. 用 `sw_vers -productVersion`、`uname -m` 检查兼容性。查看“应用程序”和“系统设置 → 通用 → 登录项与扩展”。已有 App Store 或官网版本时，优先沿用现有安装，避免重复安装或覆盖用户的授权。
2. 已安装 Homebrew 时，可用 `brew list --cask` 和 `brew info --cask 软件名` 核对来源、版本、系统要求和安装情况。按上表逐个安装缺少且用户需要的项目。未经同意不购买、不激活试用、不卸载原工具。
3. 先按[主说明](../README.md)配置和测试 Hammerspoon，再分项启用其他功能。Hammerspoon 1.x [上游已停止维护](https://github.com/Hammerspoon/hammerspoon/issues/3916)，本方案按 1.1.1 的接口编写。换主版本后先做兼容性测试。
4. 按需在系统设置中由用户授予权限。Hammerspoon 改键需要辅助功能，窗口切换只显示图标和标题。不要为此授予屏幕录制。启用所需的登录启动项后，再隐藏图标。

## Finder 和程序坞

- 在 Finder 窗口按 `⌘2` 切到列表视图。在「显示」菜单打开路径栏和状态栏。对应的 [Apple 快捷键](https://support.apple.com/zh-cn/102650) 为 `⌥⌘P` 和 `⌘/`，均为切换开关。已经显示时不要再按。不同文件夹能保留各自的视图，无需批量重置。
- 在「Finder → 设置 → 高级」开启「显示所有文件扩展名」。在「Finder → 设置 → 通用」把新窗口设为个人主文件夹。
- 在「系统设置 → 外观」将滚动条设为始终显示。在「桌面与程序坞」关闭自动隐藏，可将程序坞图标大小调到约 40 点。
- 完整方案保留 Pathsta。上游说明要求 macOS 27 或更高版本，早期发行包支持 Apple 芯片。安装后启动，在系统提示时允许自动化控制 Finder。打开普通文件夹，单击路径栏，输入一个已存在的目录，例如 `/Applications`，按回车，再检查切换 Finder 窗口后路径是否同步。
- 若系统不兼容，可用 `⇧⌘G` 打开「前往文件夹」。[FinderCue](https://findercue.app/) 是另一种可编辑地址栏。不要同时启用两套覆盖层。停用 Pathsta 时退出应用并关闭其登录启动即可，Finder 路径栏可继续保留。

## 鼠标、绿色按钮和窗口贴边

**目标是普通滚轮向下时查看页面下方，触控板保持原手势。** 先确认触控板滚动符合习惯。用同一长网页分别试鼠标和触控板。如果两者都正确，就不加反转规则。

- **BTT 旧版**（以 5.632 为例）在设置的「普通鼠标」中开启「仅对普通鼠标逆向滚动」。此开关没有单独的横向选项。触控板和 Magic Mouse 仍跟随系统。
- **BTT 5.780 起**也可用[滚动修饰器](https://docs.folivora.ai/docs/normal-mouse/scroll-modifiers/)。在 All Apps 下进入 Normal Mouse，点 +，选择 Scroll Behavior Modifiers → Reverse Scroll Direction。仅勾选 Reverse Vertical 和 Only Apply To Regular Mice。此方案与旧开关二选一。
- **按设备调速**时可改用 [LinearMouse](https://github.com/linearmouse/linearmouse)。先停掉 BTT 的滚动反转，再启用 LinearMouse 对应的鼠标规则。不要叠加两次反转。换工具不会自动迁移指针速度和加速度。
- **绿色按钮缩放**可在 BTT 的 All Apps → Automations, Named & Other Triggers 下配置。新增 `Leftclick Green Window Button`，不要求按住修饰键，绑定 `Opt + Left Click`。先检查是否已有同名规则。用 Finder 或文本编辑窗口测试，单击绿色按钮应执行应用的缩放动作，再点可尝试还原。缩放尺寸由应用决定，未必铺满桌面。需要原生全屏按钮时停用这条规则。[BTT 社区配置示例](https://community.folivora.ai/t/preventing-green-window-button-from-hiding-menu-bar/46772)
- **窗口吸附**在 BTT 的 [Window Snapping](https://docs.folivora.ai/docs/window-snapping/basic-setup/) 中启用边缘吸附，拖动普通窗口的标题栏到左右边缘分别验证半屏布局。若出现两个预览或窗口跳动，在 BTT 与 [macOS 窗口平铺](https://support.apple.com/zh-cn/guide/mac-help/mchl118087b0/27/mac/27) 中选一套处理同一手势。只用系统贴边也可以。

回退时撤销本次新增的开关或修饰器，恢复原有滚动工具和系统平铺设置。分别验证触控板、每只外接鼠标和横向滚动，勿只检查设置值。

## 剪贴板、截图和防休眠

- **Maccy** 在偏好设置中选一个不冲突的快捷键，检查历史保留量和忽略规则。保留默认的敏感内容过滤，按需排除密码管理器等应用。用两段无敏感信息的测试文字验证搜索和粘贴。不要导出用户的剪贴板历史。若只想保留一个管理器，可试用 [BTT 的剪贴板管理器](https://docs.folivora.ai/docs/actions/clipboard-manager/)，先关闭另一套的历史采集。不要默认清除已有记录。
- **Snipaste** 在应用中核对「截屏」「贴图」快捷键，仅在实际需要时授权屏幕录制。用空白测试窗口截一小块、标注、贴到桌面，验证可以关闭贴图。只需基础截图时可用系统的 `⇧⌘4` 或 `⇧⌘5`。
- **Caffeinated** 演示时开启限时会话，结束后确认防休眠已关闭。临时保持显示器点亮也可在终端运行系统自带的 `caffeinate -d -t 1800`，30 分钟后自动结束，按 `Ctrl+C` 可提前停止。不要修改系统的长期锁屏策略。

## 避免重复接管

| 已有软件 | 与本方案的关系 |
| --- | --- |
| [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements) | 保留设备级或特殊物理键规则。停用重复的 Ctrl 映射和 Tab 转发。若试停整个工具，用它的退出选项，保留配置与驱动。 |
| [DockView 2](https://noteifyapp.com/dockview/documentation/)、[AltTab](https://github.com/lwouis/alt-tab-macos) | 只需按窗口切换时由 Hammerspoon 负责。需要程序坞悬停缩略图可保留 DockView，只关掉冲突的切换快捷键。 |
| [Thaw](https://github.com/thaw-app/Thaw) | 仅需隐藏几个固定应用图标时，优先用下方系统设置。需要动态展开时再考虑额外工具。 |

### 隐藏图标，保留后台功能

在支持逐应用控制的系统上，打开[系统设置 → 菜单栏 → 允许在菜单栏显示](https://support.apple.com/zh-cn/guide/mac-help/mchlad96d366/27/mac/27)。完整方案只关闭 Hammerspoon、BetterTouchTool、Pathsta 三项的显示。不要关闭它们的登录启动或后台权限。检查菜单栏图标已消失，再分别测试快捷键、鼠标滚动和路径跳转。若图标尚未刷新，先保存工作，等下次重新登录再核对。需要访问某个应用的菜单时，重新打开对应开关即可。

### 清理和回退原则

记录本次改动前的开关状态，逐项退出冲突工具、测试替代功能，确认后再移除不需要的登录项。保留已有配置，遇到异常只撤销本次改动。迁移时不能按软件名批量移除后台项目。对疑似残留，核查目标程序路径、是否仍在使用以及是否与其他组件共享。拿不准时保留并报告。不要把个人预设、授权文件、日志、屏幕标识或截图上传到仓库。
