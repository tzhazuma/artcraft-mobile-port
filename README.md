# ArtCraft Mobile Port

把 [ArtCraft / Crafting Apps](https://github.com/storytold)（纯 Rust 重写的 Adobe 全家桶）移植到移动端的**增量仓库**：包含 5 个 Android 入口 crate 补丁、MediaCodec 硬解后端、SAF 文件桥、构建脚本、移植方案与验证证据。

- **FilmCraft**（对标 Premiere）、**LightCraft**（Lightroom）、**PhotoCraft**（Photoshop）、**EffectCraft**（After Effects）、**PrintCraft**（Acrobat）**五个均已移植到 Android**（GameActivity + eframe/wgpu，复用桌面 engine 与 egui UI）。
- 所有 APK：**arm64-v8a、minSdk 31（Android 12+）、16 KB 页对齐、debug 签名**。现成安装包请到 GitHub **Releases → `android-v2`** 下载（源码仓库内不追踪 APK 二进制）。
- **换电脑接手 / 构建 / 使用 / 改进路线**：先读 **[NEXT-COMPUTER.md](NEXT-COMPUTER.md)**（当前最权威入口）。

## 快速上手（新机器三条命令）

```bash
./scripts/prepare-upstream.sh   # 克隆 5 个上游仓库的固定 commit、打补丁、镜像入口 crate 与 Java 桥
./scripts/build-app.sh filmcraft
./scripts/package-apk.sh filmcraft   # 输出 dist/FilmCraft-<版本>-android-arm64.apk
# 全部串行构建并按需清理：./scripts/rebuild-all.sh --clean
```

## 目录说明

| 路径 | 内容 | 入库？ |
|---|---|---|
| `NEXT-COMPUTER.md` | **最新交接指南**：环境搭建、构建、无线 ADB、各 App 使用说明、P0–P2 改进路线 | 是 |
| `PORTING.md` | 移植总方案：iOS / Android / 鸿蒙（手机 + PC）的路线、缝点表与风险 | 是 |
| `HANDOFF.md` | 早期 FilmCraft 试点交接（2026-10-08 快照，踩坑清单仍有价值；版本固定值以 `prepare-upstream.sh` 为准） | 是 |
| `EXPERIMENT.md` | FilmCraft → Android 逐阶段实验记录、logcat 证据（§5.10 = 10-bit 硬解与导出验证） | 是 |
| `STATUS-2026-10-08.md` | 10 月 8 日各应用首次移植过程记录（历史快照） | 是 |
| `BUILD-SERIALIZATION.md` | 多 agent 并行开发时的构建串行锁说明 | 是 |
| `STORAGE.md` | 磁盘清理与构建目录预算 | 是 |
| `patches/<app>-android/` | 5 个 Android 入口 crate（Rust `src/`、`Cargo.toml`、完整 Gradle 工程、Java `MainActivity`/`SafBridge`） | 是 |
| `patches/platform-mediacodec/` | FilmCraft `crates/platform` 的 MediaCodec 硬解后端（H.264/HEVC、8/10-bit P010、HybridDecoder 回退） | 是 |
| `patches/printcraft-android/upstream/` | PrintCraft 专用上游补丁（`ui-egui` 的 `rfd`/`arboard` 改道 SAF 的 `fd.rs`、OCR 门控） | 是 |
| `scripts/` | `prepare-upstream.sh`、`build-app.sh`、`package-apk.sh`、`rebuild-all.sh`、`build-lock.sh`、`device-smoke.sh` 等 | 是 |
| `shots/` | 真机与模拟器验证截图 | 是 |
| `dist/` | 本地新构建 APK 的落地目录（APK 本身 gitignore，通过 Releases 分发） | 仅 README |
| `<app>/`（如 `filmcraft/`） | `gitignore` 的上游克隆工作目录，由 `prepare-upstream.sh` 生成，可随时重建 | 否 |

**修改纪律**：改代码改 `patches/` 下的文件，不要直接改上游克隆 `apps/<app>-android/`——构建脚本每次都会用 `patches/` 覆盖克隆目录。

## 上游与许可

上游仓库（`storytold/*`）为 `MIT OR Apache-2.0` 双许可。本仓库移植代码遵循同样的宽松许可；引用上游代码/文档时请保留署名（见各上游仓库 `NOTICE` / `ATTRIBUTION.md`）。FFmpeg/ffprobe 只在上游测试中作对照 oracle，不被链接或打进 APK。

## 历史环境参考（原构建机）

- macOS / Apple Silicon；Rustup stable（1.99.0）+ cargo-ndk + NDK `28.2.13676358` + JDK 21 + Gradle 9.3.1 / AGP 9.1.0。
- 网络受限时脚本支持代理环境变量，`package-apk.sh` 默认给 Gradle 加 `nonProxyHosts` 防止本地未开代理时构建卡死。

## 2026-12-22 上游版本快照与仓库分工更新

截至 2026-12-22，`storytold` 上游最新 release 与本仓库早期移植基线相比已大幅前进：

| 应用 | 上游仓库 | 当前最新 release | 本仓库早期实验基线（约） |
|---|---|---|---|
| PhotoCraft | `storytold/photocraft` | `v0.24.6` | 早期 0.3.x/0.15.x 系列实验基线 |
| FilmCraft | `storytold/filmcraft` | `v0.21.1` | 早期 0.2.x 实验基线 |
| LightCraft | `storytold/lightcraft` | `v0.23.0` | 早期 0.2.x/0.13.x 实验基线 |
| EffectCraft | `storytold/effectcraft` | `v0.27.0` | 早期 0.4.x 实验基线 |
| PrintCraft（上游仓库名 `pdfcraft`） | `storytold/pdfcraft` | `v0.23.2` | 早期 `pdfcraft` 实验基线 |
| ArtCraft Launcher | `storytold/craft-launcher` | `v0.21.0`（main Cargo workspace `0.21.1`） | 0.4.1 实验基线 |

说明与分工：

- 本仓库保留移植路线文档、macOS 安装脚本与早期 5 个媒体应用的实验 crate / 补丁；`ports/` 的批量 16 应用移植产物主要在 `tzhazuma/artcraft-android` 维护与发布。
- 官方在线目录 `https://getartcraft.com/launcher-catalog.toml` 现已收录 **22 个**应用（含新增官方应用 `anicraft`、`texturecraft`、`materialcraft`、`craft-anything`、`stencilcraft`、`loopcraft`，社区应用新增 `notecraft`（`AlienTechSoftware/notecraft`），且社区 `mailcraft` 上游仓库已迁至 `UCSLabs/mailcraft`）。完整动态清单与每日增量核对见 `tzhazuma/android-ports` 的 `upstream-report.md` 和 Issue `upstream-tracking`。
- 上述所有上游均已纳入 `tzhazuma/android-ports` 的每日 GitHub Actions 上游跟踪（`.github/workflows/upstream-track.yml`）。
- 本轮未声称重新交叉编译上述 5 个媒体应用的新版 APK；`patches/` 下的实验 crate 需按目标版本重新适配 API 后再构建。
