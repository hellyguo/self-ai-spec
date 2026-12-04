---
name: gui-auto-test
description: "GUI 与界面的 AI 自动化测试：用 adb 联动 Android 模拟器、Chromium/Edge headless 测 Web、Xvfb 虚拟桌面跑 Linux 桌面 GUI、VirtualBox 覆盖 Windows/macOS 环境，统一按“启动→截图→交互→断言→留证”闭环执行。适用于界面回归、无人值守 UI 冒烟、多平台截图比对与发布前验收。"
---

# GUI 自动化测试

四种通道共享一套反馈闭环：启动、等就绪、截图、交互、再截图、断言、留证。本技能给出每类目标平台的可执行命令与本机实测路径，虚拟机细节不在此重复。

> 本文件中的 `templates/...` 相对本技能目录；跨技能引用统一用 `${AI_SPEC_ROOT}/skills/<skill>/...`。

## 适用场景

| 被测对象 | 通道 | 前置 |
| :--- | :--- | :--- |
| Android App（含 Flutter/RN） | adb + Android 模拟器 | SDK 与 AVD 就绪 |
| Web 前端、Electron 渲染层 | Chromium/Edge headless | 浏览器二进制与目标 URL |
| Linux 桌面 GUI（GTK/Qt/egui/Tauri） | Xvfb + xdotool + 截图 | 可执行文件与 X 工具链 |
| Windows/macOS GUI | VirtualBox + guestcontrol | 见 `vbox-test-env` |

## 通用原则：界面靠反馈闭环验证

1. 每轮测试固定七步：启动 → 等就绪 → 截图 → 交互 → 再截图 → 断言 → 留证，任何一步缺失都视为未验证。
2. 断言优先结构化信号（UI 树、DOM、窗口列表、日志、退出码），截图用于佐证与回归比对，不单独作为唯一判据。
3. 等待用条件轮询（就绪标记、元素出现、窗口出现），不用固定 `sleep` 撞运气。
4. 失败必须能回答三件事：截图路径、关键日志行、触发命令。
5. 不复用真实用户 profile、真实账号与生产数据。

## 一、Android：adb 联动模拟器

本机实测：SDK 在 `~/Android/Sdk`，`emulator` 与 `adb` 用绝对路径（`emulator` 不在 PATH），系统 `adb` 为 34.0.5，AVD 为 `Medium_Phone_API_36.1`。

启动无窗口模拟器并等待就绪：

```bash
SDK=$HOME/Android/Sdk
$SDK/emulator/emulator -avd Medium_Phone_API_36.1 -no-window -no-audio -gpu swiftshader_indirect &
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do sleep 2; done
```

安装、启动与定位：

```bash
adb install -r app-debug.apk
adb shell am start -n <pkg>/<.Activity>
adb shell uiautomator dump /sdcard/ui.xml && adb pull /sdcard/ui.xml /tmp/ui.xml
```

坐标从 UI 树里按 `text` 或 `resource-id` 取 `bounds` 再换算，禁止把坐标写死；输入与截图：

```bash
adb shell input tap <x> <y>
adb shell input text 'hello'
adb shell input keyevent 4
adb exec-out screencap -p > /tmp/android.png
adb logcat -d -s <TAG> > /tmp/android.log
```

宿主机联调后端时用 `adb reverse tcp:8080 tcp:8080`，让 App 里的 `127.0.0.1:8080` 直达宿主机。多设备或多模拟器时每条命令都要带 `-s <serial>`。

## 二、Web：Chromium / Edge headless

本机实测：`chromium` 156、`microsoft-edge` 144，`~/bin/chromedriver` 可用于 WebDriver。新版用 `--headless=new`，旧 `--headless` 在部分版本渲染行为不同。

```bash
chromium --headless=new --disable-gpu --no-sandbox \
  --user-data-dir=$(mktemp -d) --window-size=1600,1000 \
  --virtual-time-budget=5000 --screenshot=/tmp/page.png <URL>

chromium --headless=new --disable-gpu --no-sandbox --dump-dom <URL> > /tmp/dom.html
```

- 断言用 `--dump-dom` 的 HTML（配合 `rg` 查关键节点与文案）比像素比对稳定。
- 需要登录、多步交互或等待异步渲染时，用项目内已有的 Playwright（`npx playwright`）或 `chromedriver` 走 WebDriver；本机未全局安装 Playwright。
- `--user-data-dir` 指向临时目录，避免污染真实浏览器配置。
- 生成 PDF 用 `--print-to-pdf=/tmp/page.pdf`。

## 三、Linux 桌面：Xvfb 虚拟桌面

本机实测：`Xvfb`、`xvfb-run`、`xdotool`、`import`（ImageMagick）、`scrot`、`ffmpeg`、`xrandr` 可用；`x11vnc`、`wmctrl` 未安装。

```bash
# 方式一：一条命令包住被测程序（自动挑空闲显示号）
xvfb-run -a -s "-screen 0 1600x1000x24" ./app > /tmp/app.log 2>&1 &

# 方式二：自建显示，便于后续多步操作
Xvfb :99 -screen 0 1600x1000x24 &
export DISPLAY=:99
```

等待窗口与交互：

```bash
xdotool search --sync --name "<窗口标题片段>"
xdotool key Return
xdotool mousemove <x> <y> click 1
xdotool type "hello"
```

证据与判据：

```bash
import -window root /tmp/x11.png          # 或 scrot /tmp/x11.png
ffmpeg -f x11grab -video_size 1600x1000 -i :99 -t 10 /tmp/x11.mp4
convert /tmp/x11.png -format "%[fx:mean]" info:   # 全黑截图的 mean 为 0
```

- 断言顺序：进程存活 → 日志无 panic/error → 窗口存在 → 截图非全黑 → 控件状态符合预期。
- 像素比对只做回归辅助；先固定分辨率、字体与缩放，否则同一版本也会差出噪声。

## 四、Windows/macOS：VirtualBox

机器清单、密码文件、`guestcontrol` 封装、ConEmu 提权与工具链路径全部见 `${AI_SPEC_ROOT}/skills/vbox-test-env/SKILL.md`，本技能只补 GUI 测试动作。

```bash
vboxmanage startvm --type=headless <vm>
VBoxManage controlvm <vm> screenshotpng /tmp/vm.png
VBoxManage controlvm <vm> poweroff
```

- `screenshotpng` 是 VM 级截图，不依赖 guest 内截图工具；实测 headless 且 VRDE 关闭时可能返回 `NS_ERROR_FAILURE`，此时改用 guest 内 PowerShell 截屏或临时开启 VRDE。
- 在 guest 内启动被测程序用 `guestcontrol run --exe`（见 `vbox-test-env` 的 `wincmd`/`winpsh`）。
- 日志与截图由 guest 主动 `scp` 回宿主机 `10.0.2.2`，免密已配置。
- 宿主机无法可靠注入鼠标键盘：优先让被测程序提供自动化开关（`--self-test`、脚本接口、命令行参数），其次在 guest 内用 PowerShell `SendKeys` 或 AutoHotkey。任何此类开关都必须按下一节的门控要求处理。
- 需要管理员权限的一次性操作（WACK、装证书）走 `vbox-test-env` 的 ConEmu 提权流程。

## 证据与失败判据

| 阶段 | 证据 | 失败判据 |
| :--- | :--- | :--- |
| 启动 | 进程/模拟器 `sys.boot_completed`/窗口 | 超时仍未就绪 |
| 首屏 | 截图 + DOM 或 UI 树 | 白屏、空白树、截图全黑 |
| 交互 | 操作前后截图 + 日志 | 目标元素未出现或状态未变化 |
| 收尾 | 退出码 + 日志末尾 | 非零退出，或日志含 panic/exception |

## 测试口子的安全约束

为自动化加的 `--self-test`、`--exec`、隐藏菜单、脚本接口等口子，只允许存在于调试构建，且必须**编译期剔除**，不能靠运行期判断，否则正式版本一旦被参数命中就是后门。

| 语言/平台 | 门控方式 |
| :--- | :--- |
| Rust | `#[cfg(debug_assertions)]` 或私有 feature（如 `dev-hooks`），release 构建不启用 |
| C/C++ | `#ifdef DEBUG` 或构建系统宏，Release 配置不定义 |
| Java/Kotlin | 口子放在独立调试源码集；`BuildConfig.DEBUG` 只用于日志，不能作为口子的开关 |
| Android | 口子放 `src/debug` source set，不放 `src/main` |
| Web/Electron | `import.meta.env.DEV` 或 `NODE_ENV`，并确认打包工具能摇树移除 |
| Shell/Python | 用独立调试入口（如 `tool-dev`），不给正式命令加隐藏参数 |

硬性要求：

1. 编译期剔除优先于运行期开关：正式产物的二进制或安装包内不应出现该参数名与代码路径。
2. 口子只暴露固定动作集合，禁止透传任意 shell 命令（`--exec "<任意命令>"` 属于后门）。
3. 口子不得绕过鉴权、权限与审计；调试构建也不要使用生产凭据与生产数据。
4. 交付前校验：对 release 产物运行该参数应返回未知选项；用 `strings`、`nm`、`jar tf` 或解包检查关键标识不存在；CI 增加一条“发布产物不含调试口子”的断言。
5. 在发布检查单中列出全部测试口子及其门控方式，供后续改动核对。

## 反模式

1. 只断言退出码：GUI 程序常见“启动成功但白屏”。
2. 硬编码坐标：Android 换分辨率、桌面换字体即失效，应从 UI 树/DOM 推导。
3. 固定 `sleep` 代替条件等待，在慢机器上必现竞态。
4. 全量像素比对作为唯一断言，版本升级即红。
5. 复用真实浏览器 profile、真实账号或生产数据。
6. 把密码写进脚本或 shell 历史（虚拟机走密码文件并限权）。
7. 把 `--self-test` 之类调试口子留在正式构建里，或只靠运行期开关隐藏。

## 完成标准

1. 按目标平台择一通道执行，七步闭环完整，每步有落盘证据。
2. 失败时给出截图路径、关键日志行与触发命令，可直接复现。
3. 交互坐标来自 UI 树或 DOM，不是手写常量。
4. 回归场景有基线截图或结构化快照，且说明比对方式与容差。
5. 已确认 release 产物中不存在测试口子（参数返回未知选项，`strings`/`nm`/解包检查无残留），且口子清单已写入发布检查单。
