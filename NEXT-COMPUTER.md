# 换电脑继续任务指南（使用 + 改进路线）

本文是**当前最新、最权威的接手入口**（截至 2026-12-22 整理）。`HANDOFF.md` 写于 2026-10-08～10-12，其中「只有 FilmCraft 移植了」「上游固定 commit 是 `8fcad73` 等」「音频未接」等描述**已经过时**，仅保留作历史踩坑参考。

- 仓库：**https://github.com/tzhazuma/artcraft-mobile-port**（PUBLIC，分支 `main`）
- 最新 APK 发布：GitHub **Releases → `android-v2`**（5 个应用的新版 APK 都在 Release 资产里，不塞进 git 历史）
- 早期验证版 APK：Release `android-v1`（2026-10-12，FilmCraft 0.2.1 等旧版本，含 10-bit 硬解/导出真机证据）
- 本仓库是**纯增量仓库**：不直接 fork 上游；上游代码不入库，入库的是 `patches/`、`scripts/`、文档和截图。

---

## 1. 本次换机核查时发现并已修复的隐患

如果你直接在**旧的** commit `89a7fc4` 上 clone 到新电脑，会遇到以下问题；本次提交已全部修掉：

1. **8 个 Java SAF 桥接文件从未入库**：`.gitignore` 写了未锚定的 `filmcraft/`、`lightcraft/` 等目录名，把 Java 包目录 `.../ai/storyteller/filmcraft/` 也忽略了。结果 FilmCraft / LightCraft / PhotoCraft / EffectCraft 的 `MainActivity.java`、`SafBridge.java` 不在 GitHub 上。现已锚定为 `/filmcraft/` 等根目录忽略，并补交全部 8 个文件（均已核对与真机构建副本一致、JNI 签名与 `src/saf.rs` 匹配）。
2. **FilmCraft 的 MediaCodec 平台补丁过期**：`patches/platform-mediacodec/` 下的 `src/lib.rs`、`Cargo.toml` 还是 10 月 8 日旧版，而上游同步到 `da691ce7` 时只改了本地克隆（新版合并了上游 Windows Media Foundation / Linux VA-API/NVDEC 支持）。旧补丁若覆盖回去会编译失败或丢平台分支。现已同步为真机构建通过的版本。
3. **新克隆不知道怎么打上游补丁**：`build-app.sh` 只镜像 `apps/<app>-android`，不会应用 PrintCraft 的 `ui-egui.patch`/`ocr.patch` 或 FilmCraft 的 `crates/platform` 补丁。现新增 `scripts/prepare-upstream.sh`，自动拉固定 commit、幂等打补丁、镜像入口 crate 和 Java 桥。
4. **脚本硬编码旧机器路径与旧版本号**：`build-app.sh` / `rebuild-all.sh` / `device-smoke.sh` 写死 `~/artcraft-mobile`、`/opt/homebrew/opt/openjdk@21`，`rebuild-all.sh` 写死 `0.2.1` 等旧版本名，且仓库没有一键打包脚本。现已全部改为按脚本位置推导仓库根目录、尊重环境变量、自动读 `versionName`，并新增 `scripts/android-env.sh` 与 `scripts/package-apk.sh`（自动找/下 Gradle 9.3.1、跑 `assembleRelease`、把 `dist` 产物拷入 `dist/`，并检查原生库零 `/Users/` 路径泄露）。
5. **APK 与源码版本错位**：git 里 `dist/` 还放着 10 月 12 日的旧 APK，而本地已经构建出同步上游后的 0.13.0 / 0.15.1 / 0.16.1 / 0.12.1 版本。现把 git 中追踪的旧 APK 移除（仍在 `android-v1` 与 git 历史里），当前 5 个新 APK 统一发布到 `android-v2`。

---

## 2. 当前上游固定版本与 APK 清单

`scripts/prepare-upstream.sh` 里的 commit 表就是权威值（与脚本内置一致）：

| 应用 | 上游仓库 | 固定 commit（完整 SHA 见脚本） | 上游 workspace 版本 | Android APK versionName | APK 大小（字节） | APK sha256 |
|---|---|---|---|---|---|---|
| FilmCraft | `storytold/filmcraft` | `da691ce78ab120149e14e89d9be75a0a8a2db9b2` | 0.12.0 | **0.12.1** | 50,753,060 | `f7a6d87755eedf6fec66e935a6d6b9dbdc12938bca1df2fd686d83fb7804b2fc` |
| LightCraft | `storytold/lightcraft` | `23f54803e617ef4aa45b6fec23fc467ef4c2449d` | 0.13.0 | **0.13.0** | 52,957,776 | `85bbdb6f951cb737fb84b4c5c521223e41c5b29b2e46df4ef2303cf9e4dc53d4` |
| PhotoCraft | `storytold/photocraft` | `1c3db2e5c35a4f8c544011e57c8026ccb9741926` | 0.15.1 | **0.15.1** | 66,310,920 | `5e69919e157297ba9046c5b988f0c837d44f64f72a7da44df2a44a0580b804a8` |
| EffectCraft | `storytold/effectcraft` | `eb5108786b90bf994a6abe4e6c0b2614c6aeaa29` | 0.16.0 | **0.16.1** | 74,379,541 | `73f611411a7c3b8656d032b54f7b3bd0d40476287076f027c3f4ccca96c6e7a3` |
| PrintCraft | `storytold/printcraft` | `c894928e6fdfd3861795e43b1446c6cfc23cc9ab` | 0.13.0（crate 名 `pdfcraft`） | **0.13.0** | 62,391,499 | `532741edc19f1b34a9d6b63fca051ee021efe86fa039fe13797b8718f01324a4` |

**验证状态（严格区分「真机验证过」与「只验证链接/打包」）：**

- 5 个 APK 本次均重新核对：`versionName` 正确、`minSdk 31`、arm64-v8a、`zipalign -c -P 16`（16 KB 页对齐）通过、内嵌 `lib/arm64-v8a/libmain.so` **0 处** `/Users/` 构建路径。AGP 打包时执行 `stripReleaseDebugSymbols`，因此 APK 内 `.so` 比 `jniLibs` 原始 `.so` 小约 20 MB，属正常现象。
- **FilmCraft 0.12.1 / EffectCraft 0.16.1**（2026-11-04 提交 `89a7fc4`）：把桌面版 cpal 音频输出模块复制进 Android 外壳（`src/audio.rs` 与 `src/audio_out.rs`），已确认链接 `DT_NEEDED libaaudio.so`、打包通过；**尚未在真机上验证扬声器实际出声**（当时手机不在同一网络）。
- 各自的前一版（FilmCraft 0.12.0、EffectCraft 0.16.0、LightCraft 0.13.0、PhotoCraft 0.15.1、PrintCraft 0.13.0 对应代码）在 vivo PA2573（Android 16）上有启动/界面/自检通过记录，见提交 `edfd8f7`、`ab1dbd5`、`44da5f8`、`715a656`、`1d301ca` 的提交说明。其中 `1d301ca` 记录了 PrintCraft 冷启动 153 ms、自检 OK、SAF host 安装成功；`44da5f8` 记录了 LightCraft `Displayed +154ms`。
- FilmCraft 早期 0.2.1 版本还验证过 MediaCodec H.264/HEVC 8-bit 与 Main10（P010）硬解逐像素对齐、纯 Rust H.264 导出（产物 sha 一致 + ffprobe 核对），证据见 `EXPERIMENT.md` §5.10。同步上游 `da691ce7` 后这些能力保留在代码里，但建议换机后顺带做一次回归。

---

## 3. 在新电脑上从零恢复环境（macOS）

### 3.1 安装系统与开发依赖

```bash
# 1. Xcode Command Line Tools（提供 git、clang、/usr/bin/python3）
xcode-select --install

# 2. Homebrew 安装 JDK 21（脚本自动探测 /opt/homebrew/opt/openjdk@21 或 /usr/local/opt/openjdk@21）
brew install openjdk@21

# 3. Rustup（不要用 Homebrew 的裸 rust 替代 rustup；脚本固定用 `cargo +stable`）
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
rustup toolchain install stable
# 各上游 MSRV 约 1.95+；旧 Mac 上曾用 stable 1.99.0 构建通过
cargo install cargo-ndk --locked

# 4. Android SDK：装 command-line tools 后执行（确保 PATH 包含 cmdline-tools/latest/bin）
export ANDROID_HOME="$HOME/Library/Android/sdk"
yes | sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-35" "build-tools;36.0.0" \
  "ndk;28.2.13676358" "emulator" "system-images;android-36;google_apis_playstore;arm64-v8a"

# 可选模拟器：创建 AVD
avdmanager create avd -n Medium_Phone_API_36.0 \
  -k "system-images;android-36;google_apis_playstore;arm64-v8a" -d medium_phone
```

环境变量优先级：`ANDROID_HOME`（或 `ANDROID_SDK_ROOT`）、`ANDROID_NDK_HOME`（默认优先 `28.2.13676358`，否则取 `ndk/` 下最新版本）、`JAVA_HOME` 均可预先 `export` 覆盖。不需要手动安装 Gradle：脚本会自动用 wrapper 缓存里的 Gradle 9.3.1，找不到则下载到 `<仓库>/tools/gradle-9.3.1`。

### 3.2 克隆移植仓库与 GitHub/网络配置

```bash
# gh auth login   # 若用 gh 发布 Release 需要先登录（仓库 push 权限属于 tzhazuma）
git clone https://github.com/tzhazuma/artcraft-mobile-port.git
cd artcraft-mobile-port
```

网络注意事项（原开发机踩过的坑）：

- 若本机代理写死在 `~/.gradle/gradle.properties`（例如 `127.0.0.1:7897`）而代理没开，Gradle 会连不上 Maven。`package-apk.sh` 已传 `-Dhttp.nonProxyHosts='*' -Dhttps.nonProxyHosts='*'` 绕过代理；若 Maven Central 直连慢，再开代理并去掉这两个参数手动跑。
- 若 SSH 22 端口被网络阻断，本仓库在原机器用 `ssh://git@ssh.github.com:443/tzhazuma/artcraft-mobile-port.git` 推送；HTTPS clone 的用户 `git push` 直接用 HTTPS 即可。
- **换电脑保留签名覆盖安装（重要）**：所有 APK 都是 debug 签名，而每台电脑的 `~/.android/debug.keystore` 都不同。旧电脑装的包在新电脑 `adb install -r` 会报 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`。两种解法：
  - 保留应用数据：在新电脑第一次构建前，把旧电脑 `~/.android/debug.keystore` 安全拷到新电脑同位置（用 AirDrop/U 盘，不要上传到 GitHub）。
  - 无所谓应用数据：`adb uninstall ai.storyteller.<app>` 后重新安装。

### 3.3 拉取上游 + 构建 + 打包（就三条命令）

```bash
# 1) 拉取 5 个（或指定几个）上游仓库的固定 commit 并打补丁、镜像入口 crate
./scripts/prepare-upstream.sh                # 全部 5 个；也可跟 app 名列表，如 filmcraft printcraft

# 2) 构建单个应用 Rust 库（自动选 release 或 dist profile、--platform 31、路径重映射、串行构建锁）
./scripts/build-app.sh filmcraft

# 3) 打包 release APK 到 dist/<Name>-<version>-android-arm64.apk
./scripts/package-apk.sh filmcraft

# 或者一键串行构建全部（加 --clean 会在每个 APK 拷入 dist/ 后删除该 app 的 target 与 app/build，省磁盘）
./scripts/rebuild-all.sh --clean
```

- **磁盘预算**：不清理时每个应用 Rust `target/` 约 2–5 GB + Gradle `build/` 约 0.5 GB；磁盘小于 50 GB 强烈建议用 `scripts/rebuild-all.sh --clean` 串行+即清。脚本内部的 `build-lock.sh` 用 `fcntl.flock`（macOS 无 `flock(1)`）保证多个 agent 同时构建时串行运行；锁文件在 `/tmp/artcraft-build.lock`，**不要手动删锁文件**。
- **镜像纪律**：源代码改动请改仓库根下的 `patches/`（以及 `patches/platform-mediacodec/`、`patches/printcraft-android/upstream/`），不要直接改 `filmcraft/apps/...`——`build-app.sh` 每次都会用 `patches/` 覆盖回去。
- **LightCraft 特殊 profile**：它的 `[profile.release]` 带 `debug = "line-tables-only"`，直接 `--release` 会产出约 234 MB 的 `.so`；`build-app.sh` 已自动检测并改用 `[profile.dist]`（`.so` 约 36–57 MB）。以后若发现新上游让其他 app 的 release 带 `debug`，同样的规则会自动生效。
- **PrintCraft 上游补丁**：`ui-egui.patch` 把所有 `rfd::` 对话框改路由到 `crates/ui-egui/src/fd.rs`（内部走 SAF JNI），`ocr.patch` 门控 Android 上不存在的源码路径查找；`prepare-upstream.sh` 会先检测「已应用（reverse --check）」再决定是否 apply，重复执行安全。FilmCraft 的 MediaCodec 直接整文件覆盖 `crates/platform` 的 3 个文件（固定 commit 下完全精确）。
- **`cargo xtask ci` 注意**：Android crate 未加进上游 `xtask` 的 `LAYERS`；跑完整 `cargo xtask ci` 可能需要在上游本地克隆给 `LAYERS` 临时加 `("android", 6)`。`build-app.sh` 不跑 xtask，不受影响。

---

## 4. 安装、真机调试与 App 使用指导

### 4.1 一键冒烟测试脚本

```bash
# 用法: scripts/device-smoke.sh <app-id> <activity> <log标签> <serial|auto> [截图名] [精确APK路径]
./scripts/device-smoke.sh ai.storyteller.filmcraft .MainActivity FilmCraft auto filmcraft-smoke \
  "$PWD/dist/FilmCraft-0.12.1-android-arm64.apk"
```

脚本会安装、启动、抓 12 秒 logcat（检查 panic/FATAL 与 tag 日志）、保存截图到 `shots/`。注意：冒烟截图文件名默认写入仓库 `shots/`，不想污染工作区就换个新名字。

### 4.2 无线 ADB 连接（手机端口经常变）

手机开「开发者选项 → 无线调试」后：

- 「使用配对码配对设备」弹窗里的端口是**配对端口**，用一次；主界面的 `IP:端口` 是**连接端口**，两者不同。
- 重开无线调试或换网络后端口都会变；以 `adb devices -l` 实际看到的为准。带空格/括号的 mDNS 序列号必须加引号。

```bash
adb pair 10.20.163.64:<配对端口>     # 输入弹窗里的配对码
adb connect 10.20.163.64:<连接端口>
adb devices -l
ADB="$HOME/Library/Android/sdk/platform-tools/adb"
"$ADB" -s <序列号> install -r dist/FilmCraft-0.12.1-android-arm64.apk
"$ADB" -s <序列号> shell am start -n ai.storyteller.filmcraft/.MainActivity
```

5 个 app id / Activity 均为 `ai.storyteller.<filmcraft|lightcraft|photocraft|effectcraft|printcraft>` / `.MainActivity`。

### 4.3 在手机上怎么用这些应用

共同设计原则：**复用桌面版自己的 engine、egui UI、菜单和命令系统**，不自造一套「导入媒体/打开工程」按钮。文件对话框通过各 app 的 `HostHooks`/`Services`/`fd.rs` 桥接到 Android 系统文件选择器（SAF）。

- **导入/打开**：走应用自带菜单或命令面板里的 `Open` / `Import`（FilmCraft 是 File ▸ Import）。SAF 选择器选中文件后，Java 层先复制到应用私有 `filesDir/import/`，再把路径交回应用自己的 `file.import` / open 命令——走的是桌面同一命令路径，Project 面板会出现缩略图。
- **保存/另存为/导出**：走应用自己的 `Save` / `Save As` / `Export`。外壳会先在 `…/Android/data/<app-id>/files/exports/` 生成临时文件，然后弹出系统 `ACTION_CREATE_DOCUMENT` 让你选保存位置（如 Download）；选完后自动拷贝到目标 URI。取消选择时文件仍留在该 `exports/` 目录不丢失。
- **打开命令面板（5 个应用都有）**：手指按住屏幕顶部约 500 ms 不动，弹出全宽命令面板，条目就是应用自己的命令 id（经 `engine.execute` 执行）：
  - FilmCraft / LightCraft / EffectCraft：屏幕顶部 `8%` 高度的菜单条区域（避开顶栏已有按钮，尽量按空白处，否则松手可能顺带点到按钮）。
  - PrintCraft：顶部 `9%` 高度区域。
  - PhotoCraft：左上角品牌标记空白区（逻辑像素 `x < 40`、`y < 48` 的角落矩形），刻意避开旁边的菜单按钮。
- **触摸适配现状**：触控命中目标放大到约 40 pt、tooltip 延迟、内置系统 CJK 字体（NotoSansCJK 等，避免中文方块/缺字 panic）；FilmCraft、EffectCraft 等通过应用自己的 `set_workspaces` 安装了 Phone 布局。**整体 UI 缩放保持 1.0 是刻意决定**（手机上放大缩放反而塞不下桌面布局）。
- **常见弹窗坑**：异常退出后重启可能弹「Recover Unsaved Changes」模态框，它会拦截所有触摸；先点 Discard / Not Now 再操作。
- **看自检与解码日志**：

```bash
adb -s <序列号> logcat | grep -Ei '自检|selftest|MediaCodec|filmcraft|lightcraft|photocraft|effectcraft|PrintCraft|SafBridge|panick|FATAL'
```

  - FilmCraft 启动自检跑 H.264、HEVC、HEVC Main10 三段内嵌素材：真机上应看到 `MediaCodec` 解码、`回退 0`；无 P010 的解码器会 `回退 1` 自动软解且逐像素一致。
  - PrintCraft 自检看 PDF 光栅化与文字提取（`SELFTEST`）。
  - 音频播放：FilmCraft 0.12.1 / EffectCraft 0.16.1 起接入了 cpal/AAudio 扬声器输出（播放预览时验证，无需任何录音权限）。

### 4.4 桌面 macOS 对照版本安装

`./scripts/download-dmgs.sh` 和 `./scripts/install-macos-apps.sh` 用于下载/校验并安装上游桌面版到 `/Applications`（脚本已去掉 `$HOME/artcraft-mobile` 硬编码）。注意这两个脚本里的桌面 DMG tag 还是早期版本（0.2.1 / 0.3.0 / 0.4.0），仅作行为对照，与 Android APK 当前版本号不同。

---

## 5. 改进路线图（优先级 + 具体落点 + 验收标准）

### P0 — 换机后最先做（半天～1 天）

1. **在新电脑上跑一次真干净构建闭环**：不要拷旧 `target/`，直接 `./scripts/prepare-upstream.sh filmcraft lightcraft` → `build-app.sh` → `package-apk.sh`，确认真机能装能启动。这能验证新机器上 JDK/NDK/cargo-ndk 版本没有被旧缓存掩盖。
2. **真机验证 FilmCraft 0.12.1 与 EffectCraft 0.16.1 的音频输出**（本次 APK 唯一的未验证增量）：
   - 落点：`patches/filmcraft-android/src/audio.rs`、`patches/effectcraft-android/src/audio_out.rs` 及两者 `src/lib.rs` 中的接线。
   - 做法：真机播放预览（FilmCraft 可导入 `assets/saf-test.mp4` 或原 2 秒素材，EffectCraft 播放带音频的合成预览），观察 logcat 中 `cpal` / `AAudio` 相关错误与卡顿；插拔耳机、连蓝牙耳机检查路由切换。
   - 验收：扬声器清晰出声、无持续 underrun 杂音；若有爆音，优先检查 feed 采样率/声道转换和回调缓冲大小，而不是改权限（播放不需要权限）。
3. **版本号与签名规范化**：目前 5 个 `build.gradle` 里 `versionCode` 全是 `1`，正式做版本迭代或 CI 时必须递增（否则 `adb install -r` 之外的覆盖/升级路径会被系统拦）。若考虑长期发布或给团队测试，生成独立 release keystore（放 GitHub Secrets 或离线保管），不要继续用每台机器不同的 debug key。

### P1 — 核心体验与性能（1～2 周）

4. **FilmCraft MediaCodec 硬件编码（最值的性能改进）**：
   - 现状：导出用的是应用内置纯 Rust H.264 编码器（0.2.1 时 2 s 1080p 导出实测约 3.03 s；4K/长片更慢）。上游 `da691ce7` 的 `crates/platform/src/lib.rs` 已有 `filmcraft_export::register_encoder` 接口和 macOS `hardware_encode` / Windows / Linux `nvenc` 的现成范式。
   - 做法：在 `crates/platform` 新增 Android encoder factory（复用 `ndk` 的安全 MediaCodec 绑定，H.264 bytebuffer 模式起步；输出 annex-b 转 avcC 格式与 SPS/PPS extradata），在 `register()` 的 Android 分支注册，保持默认软编回退（与 `HybridDecoder` 同思路）。`unsafe` 只留在平台层、遵守上游 `AGENTS.md`（禁业务 `unwrap/expect/panic`）。
   - 验收：同一片段导出时间显著下降、ffprobe（仅测试 oracle）流参数正确、连续三次导出结果稳定。
5. **真触摸手势与时间线/画布适配**：
   - 现状：外壳只做了长按命令面板和放大命中目标；探针阶段已验证 egui 的 `dragged()` 平移、`zoom_delta()` 双指缩放、`double_clicked()` 复位、`long_touched()` 可用（`EXPERIMENT.md` §5.2）。
   - 落点：各 `patches/<app>-android/src/lib.rs` 的 `TouchShell`/`gestures`，或上游画布面板的手势分支（尽量先走外壳 `raw_input` 转换，少改上游面板）。
   - 目标：FilmCraft 时间线捏合缩放 + 拖动滚动 + 播放头拖拽；PhotoCraft 画布捏合缩放/双指平移/双击 100%；EffectCraft 时间线捏合；LightCraft 图片查看器双指缩放。另需处理 `WindowInsets`（刘海/手势导航条遮挡底部时间线）。
6. **SAF 持久授权与目录树导出、减少拷贝**：
   - 落点：5 套 `MainActivity.java` / `SafBridge.java` 和对应 `src/saf.rs`。
   - 改进：`ACTION_OPEN_DOCUMENT_TREE` 接 `pick_folder`（调 `takePersistableUriPermission` 持久授权）；`Save` 完成后不再依赖「文件大小稳定 ≥1.5 s」猜测（改用 Rust 侧明确的写完成回调/通知，或按 job 状态触发 `safPublish`）；导入从「整文件复制进 `filesDir/import`」改为 `ParcelFileDescriptor` 流式或按 fd 解码，避免大视频双倍占空间。
7. **自检与解码看门狗**：模拟器 `c2.goldfish.hevc.decoder` 曾在 configure P010 后一帧不发导致自检卡死（`HANDOFF.md` §5.14）。给 `selftest.rs` 整段解码加总时长预算（如 15 s），并在 `mediacodec.rs` 的 dequeue 循环加超时后主动 stop/release codec、走 `HybridDecoder` 回退。
8. **剪贴板、IME 与外接键盘**：PrintCraft 的 `fd.rs` / `ui-egui.patch` 里剪贴板目前只做门控跳过，可用 JNI `ClipboardManager` 补文本剪贴板；验证中文输入法 `TextInput` 组合态（GameActivity IME 已通，但复杂中文候选需实测）与外接键盘快捷键映射到 `engine.execute`。

### P2 — 工程化、瘦身与跨平台

9. **GitHub Actions CI 自动构建与发布**：
   - 新建 `.github/workflows/android.yml`：`runs-on: macos-latest`，装 JDK 21、NDK `28.2.13676358`、`cargo-ndk` 并缓存 Cargo/Gradle 目录。
   - 步骤直接调 `./scripts/prepare-upstream.sh` → `./scripts/rebuild-all.sh --clean`，再加 `zipalign -c -P 16` 检查和 `unzip -p ... libmain.so | strings | grep -c /Users/` 零泄露检查。push tag 时自动建 Release 并上传 `dist/*.apk`（`softprops/action-gh-release` 或 `gh release upload`）。
   - 这样换电脑后日常「改代码→验证」可在本机做，「出可分发包」交给 CI，彻底摆脱某台机器的环境依赖。
10. **APK 瘦身（目前 50–74 MB）**：检查 strip 后是否仍带 `.debug_*` 段（`llvm-readelf -S`）、裁剪未用的重模型功能（如本地 Whisper/speech 依赖若未被移动端使用，可在上游 feature 或 Cargo 依赖层裁剪）、`resConfigs` 限制语言密度资源。注意任何裁剪都要跑启动自检确认没砍掉运行时功能。
11. **上游跟进 SOP（上游迭代非常快，一个月几千个 commit）**：
    1. 在一个 app 本地克隆里 `git fetch origin main`，挑一个上游稳定 commit（CI 绿、tag 或 main HEAD）。
    2. 用干净 worktree 试合并：`git checkout <新sha>`，再跑 `./scripts/prepare-upstream.sh <app>`（把脚本里该 app 的 pinned sha 临时改成新 sha 测试）。
    3. FilmCraft 若 `crates/platform` 上游又改了：手动把 Android 分支合进新 `lib.rs`/`Cargo.toml`，构建通过后更新 `patches/platform-mediacodec/` 三个文件。
    4. PrintCraft 若 `ui-egui.patch` apply 失败：在干净克隆上按 `1d301ca` 的方法把上游 `rfd::`/`arboard` 改动人工重路由到 `crate::fd::`，重新 `git diff` 生成两个 `.patch` 覆盖 `patches/printcraft-android/upstream/`（确保 patch 内不含个人绝对路径）。
    5. 其余 app 主要适配 `HostHooks`/`Services` 结构体新增字段（LightCraft 用 `..Services::default()` 吸收新字段；PhotoCraft 用 `FileDialogRequest` 异步回复）和命令参数变化。
    6. 更新 `android/app/build.gradle` 的 `versionName`（与上游 workspace 对齐，本次 FilmCraft/EffectCraft 的 `+0.0.1` 表示「同上游但修了 Android 音频」）、同步 commit 表、真机验证后再更新 `android-v2`/新 Release。

### 6. 其他平台（iOS / iPadOS / 鸿蒙）怎么继续

Android 管线已跑通，其他平台代码尚未落地，详细论证与缝点表都在 **`PORTING.md`**（§5 iOS、§6 鸿蒙）：

- **iOS / iPadOS 第一步（先做 spike，不要直接搬全部功能）**：
  1. 新建 `apps/<app>-ios` crate，产物 `staticlib`（不再用 `cdylib`），eframe 需 `default-features = false, features = ["default_fonts", "wgpu"]`。
  2. 用 Xcode 建最小 Swift/Obj-C 宿主工程 + `UIApplicationSceneManifest`（winit 在 iOS 27 的 UIScene 阻断点，上游 winit issue #4224，开工前先用 WebSearch 复查该 issue 最新状态——现在已过去一年，上游可能已修）。
  3. 文件对话框用 `UIDocumentPickerViewController` 桥替换 `rfd`（`rfd` 无 iOS 后端）；硬解走 VideoToolbox（上游 macOS `videotoolbox` 与 iOS 接近，单独验证条件编译）；Xcode 签名与真机部署测试。
- **鸿蒙（HarmonyOS NEXT 手机 / PC）**：
  1. 先查当前 `winit` / `android-activity` 同类生态对 OpenHarmony 的支持成熟度（原调研结论是 `winit-ohos` 需 pin 特定 git rev，wgpu 只能走 GLES，`cfg(target_env = "ohos")`）。
  2. 稳妥路线是 ArkTS 原生壳 + NAPI 调 Rust engine（UI 或 ArkWeb 包 web 版，或自绘 egl/GLES  surface 接 Rust 渲染）；编解码器从 MediaCodec 换成鸿蒙 AVCodec（NDK C API），文件选择换鸿蒙 Picker。
  3. 建议先在 PC（鸿蒙 PC 屏幕大、键鼠为主，最接近桌面版）做引擎无头验证，再上手机触摸 UI。一次只做一个平台的一个 spike。

---

## 7. 直接交给下一台电脑上的 Agent 的启动提示词（可复制）

> 请继续 `tzhazuma/artcraft-mobile-port` 仓库的 ArtCraft Android 移植任务。先完整阅读根目录 `NEXT-COMPUTER.md`（当前权威交接/使用/改进指南），`PORTING.md` 和 `HANDOFF.md`（注意 HANDOFF 里 10 月 12 日前的 commit 固定值和「只移植了 FilmCraft」的说法已过时）。仓库是 public，运行 `git pull` 保持最新，按 `NEXT-COMPUTER.md` §3 跑 `./scripts/prepare-upstream.sh` 拉上游固定 commit。改代码只改 `patches/`（以及 platform-mediacodec、printcraft upstream patch），不要直接改克隆里的 `apps/`，构建前用 `./scripts/build-app.sh` 镜像。所有 5 个应用都用 GameActivity、debug 签名、arm64-v8a、minSdk 31；文件选择走应用自己的菜单与 `engine.execute`/SAF 桥，不要新加独立的「导入媒体」按钮。遵守上游 `AGENTS.md`：永不崩溃、测试外禁 unwrap/expect/panic、unsafe 仅在平台层并带 SAFETY 注释、ffmpeg/ffprobe 只能用于测试。如果本机有新真机无线 ADB 连接信息，优先完成 P0：真机验证 FilmCraft 0.12.1 和 EffectCraft 0.16.1 的 cpal/AAudio 扬声器播放（目前只确认了链接 `libaaudio.so`，未确认出声）。
