# 三平台校验与验收

`SKILL.md` 只保留 macOS 的最短校验链；本页给出完整命令与验收清单。

## macOS

```bash
file target/${TARGET}/release/<binary>
llvm-objdump --macho --dylibs-used target/${TARGET}/release/<binary>
llvm-objdump --macho --private-headers target/${TARGET}/release/<binary> | grep -A4 LC_BUILD_VERSION
llvm-objdump --macho --private-headers target/${TARGET}/release/<binary> | grep -A2 LC_CODE_SIGNATURE
codesign --verify --verbose=2 target/${TARGET}/release/<binary>
```

也可使用本技能脚本 `scripts/verify-macho.py <binary>`，一次性输出架构、最低系统、依赖库与是否 ad-hoc 签名。

依赖列表里不允许出现构建机绝对路径；随包分发的 dylib 应以 `@loader_path` 或 `@rpath` 引用。

## Linux

```bash
file <binary>
readelf -d <binary> | grep -E 'RPATH|RUNPATH'
objdump -T <binary> | grep -o 'GLIBC_[0-9.]*' | sort -Vu | tail -1
```

`GLIBC_` 的最高符号版本决定可运行的最低发行版。要在越老的发行版上构建，下界越低；宁可旧构建机，不要用 latest 镜像。不要保留指向构建机目录的 `RUNPATH`。

## Windows

```powershell
dumpbin /dependents <binary>.exe
dumpbin /headers <binary>.exe | findstr /i "subsystem"
```

确认没有依赖未随包分发的 VC 运行库；优先使用静态 CRT（`+crt-static`）。

### 静态 CRT

原生 MSVC 或 `cargo-xwin` 交叉构建时，给 Windows 目标单独设置：

```bash
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="-C target-feature=+crt-static"
```

或写进 `.cargo/config.toml`：

```toml
[target.x86_64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]
```

重新构建后检查导入表：

```bash
llvm-objdump -p app.exe | grep 'DLL Name' | sort -u
```

不应出现：

```text
MSVCP140.dll
VCRUNTIME140.dll
VCRUNTIME140_1.dll
```

`api-ms-win-crt-*` 属于 UCRT，Windows 10/11 自带，可以保留。

注意：

- `RUSTFLAGS` 只影响 Rust 侧；如果 C/C++ 依赖仍以 `/MD` 构建，需要 `CFLAGS_<target>` / `CXXFLAGS_<target>` 或依赖本身提供静态 CRT 选项，最终以导入表为准。
- 静态 CRT 不消除 WebView2、GTK/WebKit 等平台运行库依赖。
- 如果刻意使用动态 CRT，必须随包分发匹配的 VC++ Redistributable 或明确要求用户安装。

### 自签名（降低杀软误报）

未签名的 PE 很容易被杀软按启发式直接隔离。自签名不能获得 SmartScreen 信誉，但可以消除“完全无签名”的特征，并让测试机显式信任发布者。所有 `.exe`、`.dll` 都应签名，且必须在 **strip/构建之后、生成 SHA256/归档之前** 完成。

Linux 侧用 openssl + osslsigncode 生成“根 CA + 代码签名证书”并签名：

```bash
# 1) 根 CA（只生成一次，私钥不要提交）
openssl req -x509 -newkey rsa:3072 -sha256 -days 3650 -nodes \
  -keyout root.key -out root.crt \
  -subj "/CN=Example Development Root CA/O=Example" \
  -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"

# 2) 代码签名证书（由根 CA 签发，EKU=codeSigning）
openssl req -new -newkey rsa:3072 -sha256 -nodes -keyout code.key -out code.csr \
  -subj "/CN=Example Development/O=Example"
cat > code.ext <<'EXT'
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=codeSigning
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid,issuer
EXT
openssl x509 -req -in code.csr -CA root.crt -CAkey root.key -CAcreateserial \
  -days 3650 -sha256 -extfile code.ext -out code.crt

# 3) 签名（certs 传入 leaf+root 链）
cat code.crt root.crt > chain.pem
osslsigncode sign -certs chain.pem -key code.key -h sha256 \
  -n "Example App" -i "https://example.local" \
  -ts http://timestamp.digicert.com \
  -in app.exe -out app.signed.exe
mv app.signed.exe app.exe

# 4) 校验
osslsigncode verify -CAfile root.crt -in app.exe
openssl x509 -in root.crt -outform DER -out root.cer
```

Windows 侧也可用 `New-SelfSignedCertificate` 生成证书，再用 `signtool sign /fd SHA256 /f app.pfx` 签名；验证用 `signtool verify /pa` 或 `Get-AuthenticodeSignature`。

注意：

- 把**根证书** `root.cer` 随包分发；测试机需双击安装到“受信任的根证书颁发机构”（会弹一次确认，无头环境无法静默导入 Root）。
- 只导入“受信任的发布者”不足以让链验证通过，必须信任根证书。
- 自签名不会提升 SmartScreen/Defender 信誉；被误报仍需向厂商提交误报，正式分发建议 OV/EV 代码签名证书。
- 私钥只保存在构建机（权限 600），不要进入仓库或发布包。
- 时间戳可让签名在证书过期后继续有效；离线环境可去掉 `-ts`。

## 验收清单

- [ ] `file` 显示 `Mach-O 64-bit arm64`
- [ ] `LC_BUILD_VERSION` 的 `platform` 为 `macos`，`minos` 符合预期
- [ ] 依赖库均为系统路径或随包分发的 `@rpath`，无本机绝对路径
- [ ] 存在 `LC_CODE_SIGNATURE` 且为 ad-hoc
- [ ] Linux 产物最高 `GLIBC_` 符号不超过目标发行版，且无构建机 `RUNPATH`
- [ ] Windows 产物不依赖未分发的 VC 运行库（或已显式声明）
- [ ] Windows 全部 `.exe`/`.dll` 已签名，根证书随包分发，SHA256 在签名后生成
- [ ] `.app` 内可执行文件有执行权限
- [ ] `Info.plist` 可被解析，bundle id 与可执行名正确
- [ ] 归档格式保留执行权限（Unix 优先 `tar.gz`；`zip` 需确认权限位）
- [ ] 归档附 `.sha256`，且与发布版本号一致
- [ ] 在 Apple Silicon 机器上完成启动与核心功能验收
