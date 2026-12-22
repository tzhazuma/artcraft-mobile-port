# dist/ —— 本地新构建 APK 的落地目录

**APK 二进制不再提交进 git**（避免仓库体积无限膨胀），统一通过 GitHub Releases 分发：

- **`android-v2`**（当前最新）：5 个应用同步 2026-10-24 上游后的版本，FilmCraft / EffectCraft 另含 2026-11-04 接入的 cpal/AAudio 扬声器播放代码。
- **`android-v1`**（历史版）：2026-10-12 首批 5 个验证版 APK（FilmCraft 0.2.1、LightCraft 0.2.1、PhotoCraft 0.3.0、EffectCraft 0.4.0、PrintCraft 0.2.1），其中 EguiProbe 探针已因包含构建机路径撤回。

## android-v2 文件清单与校验

| 文件名 | applicationId | versionName | 大小（B） | sha256 |
|---|---|---|---|---|
| `FilmCraft-0.12.1-android-arm64.apk` | `ai.storyteller.filmcraft` | 0.12.1 | 50,753,060 | `f7a6d87755eedf6fec66e935a6d6b9dbdc12938bca1df2fd686d83fb7804b2fc` |
| `LightCraft-0.13.0-android-arm64.apk` | `ai.storyteller.lightcraft` | 0.13.0 | 52,957,776 | `85bbdb6f951cb737fb84b4c5c521223e41c5b29b2e46df4ef2303cf9e4dc53d4` |
| `PhotoCraft-0.15.1-android-arm64.apk` | `ai.storyteller.photocraft` | 0.15.1 | 66,310,920 | `5e69919e157297ba9046c5b988f0c837d44f64f72a7da44df2a44a0580b804a8` |
| `EffectCraft-0.16.1-android-arm64.apk` | `ai.storyteller.effectcraft` | 0.16.1 | 74,379,541 | `73f611411a7c3b8656d032b54f7b3bd0d40476287076f027c3f4ccca96c6e7a3` |
| `PrintCraft-0.13.0-android-arm64.apk` | `ai.storyteller.printcraft` | 0.13.0 | 62,391,499 | `532741edc19f1b34a9d6b63fca051ee021efe86fa039fe13797b8718f01324a4` |

全部均为 **arm64-v8a、minSdk 31、16 KB 页对齐、debug 签名**，原生库不含 `/Users/` 构建路径。
**注意**：debug 签名密钥每台电脑不同；换机覆盖安装需先拷旧机 `~/.android/debug.keystore` 或卸载旧包重装。FilmCraft 0.12.1 / EffectCraft 0.16.1 的音频已确认链接 `libaaudio.so`，**尚未在真机验证出声**（详见根目录 `NEXT-COMPUTER.md`）。

## 本地生成并放到这里

```bash
./scripts/prepare-upstream.sh
./scripts/build-app.sh filmcraft
./scripts/package-apk.sh filmcraft    # 自动复制到 dist/FilmCraft-<versionName>-android-arm64.apk
```
