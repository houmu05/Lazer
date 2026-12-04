# 一个 Lazer 的上游自动构建项目

把 [Sunrise-codes/Lazer](https://github.com/Sunrise-codes/Lazer) 的最新源码交给 GitHub Actions 编译，产物发布到本仓库 [houmu05/Lazer](https://github.com/houmu05/Lazer) 的 Releases。

# 为什么有这个项目

因为上游[Sunrise-codes/Lazer](https://github.com/Sunrise-codes/Lazer)没有发布任何发行版，为了便于用户使用，便有了此项目

## 它会做什么

```text
每 6 小时 / 手动触发
        │
        ▼
读取上游 nextgen 的 HEAD commit、pubspec 版本、Flutter 版本
        │
        ├── 这个 commit 已经成功构建过 ──► 跳过
        │
        ▼
Windows / Linux(x64+arm64) / Android 并行构建
        │
        ├── 主平台任一失败 ──► 不创建 Release，不覆盖上一次成功版本
        │                      只把失败写入 builds/history.jsonl
        ▼
主平台全部成功 ──► 创建 Release（tag = upstream-<版本>-<短SHA>）
                   提交 builds/latest.json + builds/history.jsonl
        │
        ▼
macOS / iOS 独立构建 ──► 成功则补传产物到同一个 Release
                        失败不影响主发布
```

### 行为规则

| 场景 | 行为 |
| --- | --- |
| 上游有新 Commit | 自动构建 |
| 上游没有变化 | 跳过，不重复发布 |
| 手动触发 | 可指定上游分支 / tag / Commit，可强制重建 |
| 主平台失败 | 不创建 Release，上一次成功版本原样保留 |
| macOS / iOS 失败 | 不影响主发布，不会创建空白 Release |
| macOS / iOS 成功 | 产物补传到同一个 Release |
| 构建成功 | Release 标识为 `upstream-<上游版本>-<短SHA>` |
| Release 内容 | 上游 Commit、构建时间、目标平台、产物清单 |

## 产物

| 平台 | 文件 |
| --- | --- |
| Windows x86_64 | `Lazer-<版本>-Windows-x86_64-Setup.exe`（安装程序）、`Lazer-<版本>-Windows-x86_64.zip`（免安装） |
| macOS aarch64 | `Lazer-<版本>-macOS-aarch64.zip`（独立构建，成功后补传） |
| iOS aarch64 | `Lazer-<版本>-iOS-aarch64.ipa`（未签名，需自行签名；独立构建，成功后补传） |
| Linux x86_64 | `Lazer-<版本>-Linux-x86_64.AppImage` / `.deb` / `.rpm` |
| Linux aarch64 | `Lazer-<版本>-Linux-aarch64.AppImage` / `.deb` / `.rpm` |
| Android | `Lazer-<版本>-Android-universal.apk` |

每个 Release 附带 `SHA256SUMS.txt`。

> macOS / iOS 使用 GitHub 的 macOS arm64 runner，容量紧张时可能排队很久或直接失败。它们不阻塞主发布：成功后把产物补传到同一个 Release，失败则保持主平台产物不变，不影响 Windows / Linux / Android 的下载。

## 快速开始

只需要两个文件：

```text
.github/workflows/upstream-build.yml
packaging/windows/Lazer.iss
```

### 方式一：手动（推荐）

```powershell
git clone https://github.com/houmu05/Lazer.git
cd Lazer

# 把本目录下的两个文件按同样的相对路径复制进去
#   .github/workflows/upstream-build.yml
#   packaging/windows/Lazer.iss

git add .github/workflows/upstream-build.yml packaging/windows/Lazer.iss
git commit -m "ci: 从上游自动构建"
git push
```

推送后打开仓库的 **Actions** 标签页，左侧选「上游镜像构建」，点 **Run workflow** 先手动跑一次。

> 旧仓库里原有的代码可以保留，这个工具不依赖也不修改它们。如果你想彻底清空仓库，删掉旧文件即可，只要保留上面两个新文件。

### 方式二：脚本

```powershell
./install.ps1                 # 默认安装到 houmu05/Lazer
./install.ps1 -Repo houmu05/Lazer -NoPush   # 只改本地，不推送
```

脚本会临时 clone 仓库、复制文件、提交并推送。推送时会走 Git 凭据管理器；没有登录过会弹出 GitHub 登录。

## 触发方式

### 定时

`.github/workflows/upstream-build.yml` 里：

```yaml
schedule:
  - cron: '0 */6 * * *'
```

每 6 小时检查一次（UTC 0/6/12/18 点，即北京时间 08:00 / 14:00 / 20:00 / 次日 02:00）。GitHub 的定时任务可能延迟几分钟到几十分钟，这是平台行为。

### 手动

**Actions → 上游镜像构建 → Run workflow**：

- `ref`：留空用 `nextgen`；也可以填分支名、tag（如 `v2.0.299`）或 40 位 Commit SHA。
- `force`：勾选后即使这个 Commit 已经构建过也重新构建。

### 修改默认上游

编辑 workflow 顶部的 `env`：

```yaml
env:
  UPSTREAM_REPO: Sunrise-codes/Lazer
  UPSTREAM_REF: nextgen
```

`UPSTREAM_REF` 改成 `main` 之类的分支即可切换主线。

## 构建记录

每次运行都会写：

- `builds/latest.json`：最近一次**成功**构建的上游 commit、版本、各平台状态、Release 链接、产物清单。
- `builds/history.jsonl`：每次尝试一行，失败也记录，便于追溯。

这两个文件由 workflow 自动 commit 回仓库。如果默认分支开了分支保护、拒绝 `github-actions[bot]` 推送，workflow 会在日志里给出警告，但 Release 不受影响；此时可以关闭该分支的保护，或给 Actions 放行。

## 可选：Android 发布签名

不配置也能构建，但 APK 会用 **debug 签名**，无法覆盖安装上游正式版，也无法后续升级。

要使用发布签名，在仓库 **Settings → Secrets and variables → Actions** 添加四个 secret（值由 `ci/generate-android-keystore.ps1` 生成，详见[上游构建说明](https://github.com/Sunrise-codes/Lazer/blob/nextgen/docs/builds.md#android-release-signing)）：

| Secret | 内容 |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | keystore 的 base64 |
| `ANDROID_KEYSTORE_PASSWORD` | storePassword |
| `ANDROID_KEY_ALIAS` | keyAlias |
| `ANDROID_KEY_PASSWORD` | keyPassword |

配置后 workflow 会自动注入签名；没有配置时走 debug 签名并在日志里警告。

## 已知限制

1. **产物放 Release，不进 git。** 二进制直接 commit 会让仓库迅速膨胀，且单文件超过 100 MB 会被 GitHub 拒绝。`builds/` 下只存轻量 JSON 记录。
2. **macOS 是 ad-hoc 签名，未公证。** 首次打开需要在「系统设置 → 隐私与安全性」里放行。没有 Apple 开发者账号，无法做到无警告。
3. **iOS 是未签名 IPA。** 不能直接安装，需要用 AltStore、TrollStore 或自己的开发者证书重签。构建只保证 IPA 结构正确，不包含任何签名。
3. **应用内更新检查仍指向上游 Release。** 应用里的更新检查读取的是 `Sunrise-codes/Lazer` 的 Release，不会提示你仓库里的新版本。要让更新指向自己的仓库，需要改源码里的更新检查地址，这超出了「只构建」的范围。
4. **依赖上游的构建脚本。** 构建命令复刻自上游 `build.yml`，并动态读取它的 Flutter 版本。如果上游改了构建方式（换 SDK、加依赖、改打包脚本），这里可能失败；失败时对照上游 `build.yml` 同步对应步骤即可。
5. **macOS / iOS runner 成本较高。** 公开仓库免费；私有仓库会按 macOS 10 倍分钟计费。不需要时，删掉 `macos`、`ios` 两个 job，并从 `publish.needs` 里去掉它们即可。

## 故障排查

| 现象 | 检查 |
| --- | --- |
| `Author identity unknown` | 脚本已自动给当前仓库配置身份；也可以手动 `git config user.name` / `git config user.email` |
| resolve 报 `gh: Not Found` | 上游仓库/分支名是否写对；仓库是否公开 |
| 构建被跳过 | 该 commit 已有成功 Release；需要重建就勾选 `force` |
| Windows 安装程序失败 | Actions 日志里 `ISCC.exe` 路径；`choco install innosetup` 是否成功 |
| Android 签名警告 | 未配置 secrets，属预期行为 |
| 构建记录没更新 | 默认分支保护拒绝 push；看 `提交构建记录` 步骤的 warning |
| Release 没创建 | 有平台失败；看对应 job 日志，修好后重新运行 |

## 文件说明

```text
.github/workflows/upstream-build.yml   主 workflow
packaging/windows/Lazer.iss            Inno Setup 安装程序脚本
install.ps1                            一键安装脚本（可选）
README.md                              本文件
```
