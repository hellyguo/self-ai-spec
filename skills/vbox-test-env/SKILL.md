---
name: vbox-test-env
description: "提供 VirtualBox 测试环境：三台 Debian 虚拟机（互信与 sudo）用于集群/分布式测试，以及一台 Windows Server 2019 构建虚拟机（VS2022 + Rust）用于 MSVC 编译；包含启动停止、guestcontrol、scp 文件传输与工具链路径。"
---

# VirtualBox 测试环境

本技能覆盖两类虚拟机：三台 Debian 组成的集群测试环境，以及一台 Windows Server 2019 的 MSVC 构建环境。两者共用宿主机的 VirtualBox 与 host-only 网络（`vboxnet0`，宿主 `172.22.133.1`）。

## 一、Linux 三机集群

提供三台已配置互信与 sudo 的 VirtualBox 虚拟机，用于集群、分布式、主备等需要多节点的测试场景。

### 机器清单

| 主机名    | 登录用户 | SSH 别名   |
| --------- | -------- | ---------- |
| debian001 | vboxuser | vboxdeb001 |
| debian002 | vboxuser | vboxdeb002 |
| debian003 | vboxuser | vboxdeb003 |

### 网络拓扑

每台虚拟机配置三种网络视图，使用时按通信方向选择地址：

#### 虚拟机到宿主机

三台机器均通过 NAT 访问宿主机，虚拟机侧看到的默认地址相同：

| 主机名    | 虚拟机侧地址 | 宿主机侧地址 |
| --------- | ------------ | ------------ |
| debian001 | 10.0.2.15    | 10.0.2.2     |
| debian002 | 10.0.2.15    | 10.0.2.2     |
| debian003 | 10.0.2.15    | 10.0.2.2     |

说明：`10.0.2.15` 是 VirtualBox NAT 为每台虚拟机分配的独立地址，互相不冲突；宿主机侧地址均为 `10.0.2.2`。

#### 宿主机到虚拟机

宿主机通过宿主网络访问各虚拟机：

| 主机名    | 虚拟机侧地址   | 宿主机侧地址 |
| --------- | -------------- | ------------ |
| debian001 | 172.22.133.251 | 172.22.133.1 |
| debian002 | 172.22.133.252 | 172.22.133.1 |
| debian003 | 172.22.133.253 | 172.22.133.1 |

#### 虚拟机之间

虚拟机之间通过内部网络通信：

| 主机名    | 内部网络地址   |
| --------- | -------------- |
| debian001 | 192.168.77.101 |
| debian002 | 192.168.77.102 |
| debian003 | 192.168.77.103 |

### 已安装环境

- 编译工具：gcc、g++、make、cmake
- 内核开发：libbpf、libxdp
- Java 8：位于 `~/lang`
- Node.js

### 启动

```bash
vboxmanage startvm --type=headless debian001
vboxmanage startvm --type=headless debian002
vboxmanage startvm --type=headless debian003
```

启动后等待约 30 秒，使用 `ssh vboxdeb001 true` 验证连通性。

### 停止

```bash
ssh vboxuser@vboxdeb001 sudo poweroff
ssh vboxuser@vboxdeb002 sudo poweroff
ssh vboxuser@vboxdeb003 sudo poweroff
```

## 二、Windows 构建虚拟机

### 机器与网络

| 项目 | 值 |
|------|-----|
| 虚拟机名 | `WinServer2019` |
| 系统 | Windows Server 2019（10.0.17763） |
| Guest Additions | 7.1.4 |
| 登录用户 | `vboxuser`（密码不入库，见“Guest 控制”） |
| Visual Studio | VS2022 Community，`C:\vs\VS22Comm`（主用）；VS2015 仍在但仅作遗留 |
| Rust | 1.100.0，`C:\Users\vboxuser\.cargo\bin`（rustc/cargo/rustup） |
| CPU / 磁盘 | 4 逻辑核；构建前约 13.5GB 可用（以实际为准） |
| host-only 地址 | 当前 `172.22.133.114`，以查询结果为准 |
| NAT 地址 | Guest `10.0.2.15`，宿主机侧 `10.0.2.2` |
| 宿主机服务访问 | Guest 内使用 `ws://10.0.2.2:<port>/...` |

查询当前 host-only 地址：

```bash
VBoxManage guestproperty get WinServer2019 "/VirtualBox/GuestInfo/Net/1/V4/IP"
```

### 启动与关闭

```bash
enable-vboxnet0
vboxmanage startvm --type=headless WinServer2019
```

关闭：

```bash
vboxmanage controlvm WinServer2019 poweroff
```

`poweroff` 为强制断电；正常关机无法在 Guest 内提权执行 `shutdown /s /t 0`。`enable-vboxnet0` 通常位于 `~/LinuxEnv/bin/`，确认已加入 `PATH`。

虚拟机以 GUI 运行时，前端会持有写锁，`VBoxManage sharedfolder add` 会失败；需要共享目录时先关机配置，或使用 `guestcontrol` 与 `scp`(首选)。

### Guest 控制

密码不要写入仓库、公开 dotfiles 或本技能。推荐放在权限为 `600` 的密码文件中：

```bash
printf '%s' '<password>' > "$HOME/.vbox-win.pass"
chmod 600 "$HOME/.vbox-win.pass"
```

以下函数放入私有 shell 配置（不要提交）：

```bash
WIN19S_VM=WinServer2019
WIN19S_USER=vboxuser
WIN10_VM=Win10Eng
WIN10_USER=vbox
WIN_PASSFILE=$HOME/.vbox-win.pass

wincmd() {
    VBoxManage guestcontrol "$WIN19S_VM" run --exe 'C:\Windows\System32\cmd.exe' \
        --username "$WIN19S_USER" --passwordfile "$WIN_PASSFILE" \
        --wait-stdout --wait-stderr -- /c "$1"
}

winpsh() {
    VBoxManage guestcontrol "$WIN19S_VM" run --exe 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' \
        --username "$WIN19S_USER" --passwordfile "$WIN_PASSFILE" \
        --wait-stdout --wait-stderr -- -Command "$1"
}

winpsex() {
    VBoxManage guestcontrol "$WIN19S_VM" run --exe 'C:\App\SysinternalsSuite\psexec.exe' \
        --username "$WIN19S_USER" --passwordfile "$WIN_PASSFILE" \
        --wait-stdout --wait-stderr -- "$@"
}
```

用法：

```bash
wincmd "ver"
wincmd "dir C:\work"
winpsh "Get-ChildItem C:\work"
winpsex "whoami"
```

`wincmd`/`winpsh`/`winpsex` 都无法通过 `guestcontrol` 自身提权。但若 Guest 安装了 ConEmu，可用它的 `-new_console:a` 启动高完整性会话；这是在 Guest 内提权，不是 VirtualBox 的提权能力。若宿主机上没有 `--passwordfile` 支持，可临时使用 `--password`，但不要写入脚本或历史记录。

### ConEmu 提权（Windows Guest）

WinServer2019 的 ConEmu 位于：

```text
C:\App\ConEmuPack.230724\ConEmu64.exe
```

前置条件：ConEmu 已配置为以管理员身份启动（默认任务、快捷方式或 `Settings → Startup/Tasks` 中的管理员选项）。**不要求事先存在一个高权实例**。配置正确时，第一次 `-new_console:a` 就会创建高权 ConEmu 进程；之后的命令再通过单实例转发到该进程。之前观察到的高权进程就是第一次调用创建的，不是外部预先启动的。

推荐提前配置：

1. 在 ConEmu 的 `Settings → Startup/Tasks` 中为默认任务勾选“Run as administrator”（管理员/盾牌），保存配置。
2. 或把 ConEmu 快捷方式设置为“以管理员身份运行”。
3. 确认 ConEmu 单实例转发开启；若关闭，`-run` 可能启动新的普通权限实例。
4. 用 `whoami /groups` 验证 `Mandatory Label\High Mandatory Level`，再执行 WACK 或安装操作。

如果配置缺失，`-new_console:a` 才需要 UAC 同意；headless `guestcontrol` 无法点击 UAC，会卡住或失败。

用 `-new_console:a` 可以请求管理员会话，适合 WACK、导入证书、`Add-AppxPackage` 等一次性管理操作。先把命令写成 helper `.bat`，避免 ConEmu 与 `guestcontrol` 的二次转义。

`C:\Temp\launch-groups.bat`：

```bat
@echo off
del C:\Temp\groups.txt 2>NUL
start "" "C:\App\ConEmuPack.230724\ConEmu64.exe" -run cmd.exe /c C:\Temp\groups-helper.bat -new_console:a
```

`C:\Temp\groups-helper.bat`：

```bat
@echo off
whoami /groups > C:\Temp\groups.txt
```

从宿主机执行时，外层加 `timeout`，不要无限等待 ConEmu 子进程：

```bash
VBoxManage guestcontrol WinServer2019 copyto --username vboxuser --passwordfile "$HOME/.vbox-win.pass" /tmp/groups.bat 'C:\Temp\groups-helper.bat'
timeout 20s VBoxManage guestcontrol WinServer2019 run --exe 'C:\Windows\System32\cmd.exe' \
  --username vboxuser --passwordfile "$HOME/.vbox-win.pass" \
  --wait-stdout --wait-stderr -- /c 'C:\Temp\launch-groups.bat'
```

检查结果：

```bat
type C:\Temp\groups.txt | findstr /i "Mandatory Label"
```

应看到：

```text
Mandatory Label\High Mandatory Level Label S-1-16-12288
```

注意事项：

- `-new_console:a` 要放在命令末尾；顺序错误时可能不触发提权。
- 复杂命令必须写进 `.bat`；不要把引号、花括号、`&` 直接塞进 `/c`。
- ConEmu 启动的是独立窗口/进程，`guestcontrol` 的返回码不代表命令成功；以结果文件或日志为准。
- `guestcontrol` 可能在 ConEmu 子进程未结束时继续等待，外层用 `timeout` 或轮询结果文件。
- 提权会话只用于测试；不要长期运行，不要在里面存放凭据。
- 该办法依赖 Guest 已安装 ConEmu 并允许 `-new_console:a`；不是所有 Windows VM 都具备。
- `Get-Process ConEmu64` 只能说明实例存在，不能说明已提权；始终以 `whoami /groups` 的 High 标记为准。
- 若 ConEmu 未配置为管理员启动，`-new_console:a` 会触发 UAC；headless `guestcontrol` 无法点击 UAC，必须先补好配置，或改用已配置好的提权任务/凭据缓存。

2026-12-02 实测：通过该方式启动的 `whoami /groups` 为 High；未提权的 `guestcontrol` 直接启动 WACK 的 `appcert.exe` 会报 `VERR_PROC_ELEVATION_REQUIRED`，而通过 ConEmu 提权后可以执行 `C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe`。

WACK 预检示例：

```bat
"C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe" test ^
  -appxpackagepath C:\Temp\PDFBlur.msix ^
  -reportoutputpath C:\Temp\wack\PDFBlur.xml
```

注意：通过 `guestcontrol ... /c "<command>"` 传含引号、花括号或 `&` 的复杂命令时，容易发生二次转义，导致参数被截断。复杂命令建议写成 `.bat` 文件上传到 `C:\Temp` 后执行，例如：

```bat
@echo off
cd /d C:\work\project
cargo build --release
```

```bash
VBoxManage guestcontrol WinServer2019 copyto --username vboxuser --passwordfile "$HOME/.vbox-win.pass" /tmp/build.bat 'C:\Temp\build.bat'
wincmd "C:\Temp\build.bat"
```

### 工具链位置

以下为 2026-11-25 实测值：

| 工具 | 路径/版本 |
|------|-----------|
| Visual Studio（主用） | VS2022 Community，`C:\vs\VS22Comm` |
| vcvars（主用） | `C:\vs\VS22Comm\VC\Auxiliary\Build\vcvars64.bat` |
| cl.exe（x64） | `C:\vs\VS22Comm\VC\Tools\MSVC\14.43.34808\bin\Hostx64\x64\cl.exe` |
| MSVC 版本 | 19.43.34810（C++20/23） |
| Visual Studio 2015（遗留） | `C:\Program Files (x86)\Microsoft Visual Studio 14.0`，仅 C++14，不用于新项目 |
| Rust | 1.100.0（`rustc`/`cargo`/`rustup` 位于 `C:\Users\vboxuser\.cargo\bin`） |
| CMake / Ninja | `C:\App\strawberryperl\c\bin\`（CMake 3.29.2 / Ninja 1.12.0） |
| OpenSSL | `C:\OpenSSL-Win64`（4.0.0，库在 `lib\VC\x64\{MD,MDd,MT,MTd}`） |
| Git | `C:\git4win\bin\git.exe` |
| 7-Zip | `C:\Program Files\7-Zip\7z.exe`（已在 PATH） |
| OpenSSH scp | `C:\Windows\System32\OpenSSH\scp.exe` |
| 源码工作目录示例 | `C:\work\<project>` |

VS2022 已支持 C++20/23；优先使用 `vcvars64.bat`。VS2015 的 MSBuild/VS 生成器不完整，`cmake -G "Visual Studio 14 2015"` 会报 `VCTargetsPath` 错误，新项目不要走 VS2015。

### 文件传输

Guest 已安装 OpenSSH 客户端与 7-Zip，并已配置到宿主机当前用户的免密登录。Guest 访问宿主机使用 NAT 地址 `10.0.2.2`。

Linux 侧打包优先使用 `git archive`，参数可以是任意 git 引用（分支、tag、commit、`HEAD~N`），只包含已提交内容：

```bash
cd <repo>
REF=HEAD
git archive --format=zip -o /tmp/"$REF".zip "$REF"
```

需要包含未提交改动时打包工作区：

```bash
7z a -t7z -mx=3 /tmp/worktree.7z . -x'!build/*' -x'!.git/*' -x'!dist/*'
```

Windows 侧取包（在 Guest 内主动 `scp` 拉取，免密已配置）：

```bash
wincmd "scp -o StrictHostKeyChecking=no <host-user>@10.0.2.2:/tmp/HEAD.zip C:\Temp\src.zip"
wincmd "7z x C:\Temp\src.zip -aoa -oC:\work\<project>"
```

上传产物回宿主（同样由 Guest 侧 `scp` 推送）：

```bash
wincmd "scp -o StrictHostKeyChecking=no C:\work\<project>\target\release\app.exe <host-user>@10.0.2.2:/tmp/app.exe"
```

说明：

- `scp` 方向是 Guest 主动连接宿主机 `10.0.2.2`，宿主无需运行 SSH 服务端；已实测可双向传输。
- `<host-user>` 为宿主机当前登录用户；免密登录已配置，host key 变化时检查宿主机 `sshd` 或清理 Guest 的 `known_hosts`。
- `scp -r` 可传目录，但大量小文件建议先打包。
- 备用方式：`guestcontrol copyto/copyfrom`。`copyto` 的 `--target-directory` 需以反斜杠结尾；直接复制宿主机 `/disk2/...` 可能报 `NS_ERROR_FAILURE`，先放 `/tmp` 再传。`copyfrom` 必须带 VM 名，目标是宿主机文件路径。

### Windows 构建要点

- 优先使用 VS2022：`call C:\vs\VS22Comm\VC\Auxiliary\Build\vcvars64.bat`；`vcvarsall amd64` 也可用。
- VS2022 支持 C++20/23；需要 C++20 的项目（如 qpdf 12 vendored）可直接构建。VS2015 仅 C++14，只用于遗留项目。
- Rust 项目的 MSRV 需注意：flpdf 0.10 要求 rustc ≥1.89；若 cargo 报 MSRV 错误，先 `rustup update stable`（当前为 1.100.0）。
- 需要免 VC++ Redistributable 的 Rust 产物，设置静态 CRT：

```bat
set RUSTFLAGS=-C target-feature=+crt-static
cargo build --release
```

  构建后用 `dumpbin /dependents` 检查，理想情况下只剩 `kernel32.dll`、`ADVAPI32.dll`、`ntdll.dll` 等系统 DLL，不应出现 `MSVCP140.dll` / `VCRUNTIME140.dll`。
- 某些 `-sys` crate 的 vendored C/C++ 构建使用 `cc` crate 而不是 CMake（例如 `qpdf-sys` 直接以 `/std:c++20` 编译），不要假设必须提供 CMake。
- 使用 CMake 的项目，在 vcvars 环境后统一用 `cmake -G Ninja`；不要用 VS2015 生成器。
- Windows 构建默认关闭 zlib 与 permessage-deflate 时，产物不支持 gzip；需要压缩时准备与 MSVC 匹配的 zlib，并打开 `LWS_WITH_ZLIB` 与扩展。
- 32 位最小包可用静态 CRT（`CMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded`）并关闭 SSL，运行依赖只剩 `WS2_32.dll`、`KERNEL32.dll`，但不支持 wss。
- 导出符号验证需在 vcvars 环境运行 `dumpbin`；建议在 Guest 内写一个 `.bat` 调用 `vcvars64.bat` 后再执行 `dumpbin`。

## 使用约束

- 仅用于测试，不得存放生产数据。
- 三台 Debian 虚拟机共享同一宿主资源，压测时注意宿主机 CPU、内存与磁盘上限。
- 修改网络配置前先确认虚拟机间与宿主机到虚拟机的连通性，避免失联。
- Windows 虚拟机密码、宿主机账号等敏感信息不得写入仓库或本技能；使用密码文件并限制权限。
- 远程传输前先确认 Guest 地址（host-only 或 NAT），避免使用过期 IP。
