# root 相关 APK 备份

> 2026-12-01 存档。防止上游删库/改版后无法复现。

## 已入库的 APK

| 文件 | 大小 | 用途 | 来源 |
|---|---|---|---|
| `zygisk-detach-v1.24.0.zip` | 363 KB | 阻止 Play 商店自动更新 YouTube | [j-hc/zygisk-detach](https://github.com/j-hc/zygisk-detach/releases/tag/v1.24.0) |
| `zygisk-detach-app-v1.4.apk` | 1.4 MB | detach 模块的配套 App（`com.jhc.detach`） | [j-hc/zygisk-detach-app](https://github.com/j-hc/zygisk-detach-app/releases/tag/v1.4) |

## 因体积过大未入库的（记录下载地址）

### YouTube Morphe 模块（229 MB）

```
文件名 : youtube-morphe-module-v21.30.216-all.zip
版本   : v21.30.216 (Morphe patches 2.4.0.mpp)
构建   : 2026-11-27
来源   : https://github.com/NoName-exe/revanced-extended/releases/tag/166
直链   : https://github.com/NoName-exe/revanced-extended/releases/download/166/youtube-morphe-module-v21.30.216-all.zip
```

**下载命令**：

```bash
gh release download 166 --repo NoName-exe/revanced-extended \
  --pattern "youtube-morphe-module-*.zip"
```

**备用源**（版本可能不同）：

| 项目 | stars | 更新时间 | 说明 |
|---|---|---|---|
| [NoName-exe/revanced-extended](https://github.com/NoName-exe/revanced-extended) | 4.2k | 每日构建 | ✅ 本次使用，提供成品 Magisk 模块 |
| [j-hc/revanced-magisk-module](https://github.com/j-hc/revanced-magisk-module) | 7.7k | 每日构建 | 更活跃，但 YouTube 需等待构建 |
| [ReVanced/revanced-manager](https://github.com/ReVanced/revanced-manager) | 30k | 官方 | 需在手机上手动 patch |
| [Svznify/MorpheX](https://github.com/Svznify/MorpheX) | 507 | 2026-05 | 版本较旧（20.47.62） |

### Magisk 本体（26.1）

平板当前跑 Magisk 26.1 (26100)，但 **App 包名被隐藏了**（Shamiko 的常规操作）。
如需重装：

```
https://github.com/topjohnwu/Magisk/releases/tag/v26.1
```

> ⚠️ 恢复 App 会丢失当前的隐藏包名配置。如果不想破坏隐藏状态，
> 不要卸载重装，直接用现有的。

## 三台设备的 root 相关 APK 对照

| 设备 | root 方案 | 必需 APK |
|---|---|---|
| **小米平板 5 Pro** | Magisk 26.1 永久 | Magisk App（已隐藏包名）+ 上表的模块 |
| [OPPO PYC110](../PHONE-coloros16-ota-blocker/tree/main/apk) | Shark + KSU 临时 | `KernelSU-v3.3.1-me.weishu.apk`<br>`Shark-Moto-v2.6.26.apk` |
| [荣耀 Magic Vs2](../PHONE-honor_vs2_root/tree/main/files) | GhostLock + KSU 临时 | `KernelSU_v3.3.0_32601-release.apk`<br>`KernelSU_Next_v3.4.2.apk` |

## 校验

```bash
# 下载后校验
sha256sum youtube-morphe-module-v21.30.216-all.zip
```

> 本仓库入库的两个文件可用 git 自身保证完整性（Git 用 SHA-1 内容寻址）。

## 更新策略

| 模块 | 建议 |
|---|---|
| `yt-morphe` | **不要自动更新**。新版可能需要重新 patch，且会重置 YouTube 数据。<br>只在遇到「视频无法播放」等问题时才升级 |
| `zygisk-detach` | 可以更新，兼容性好 |
| Magisk 本体 | 谨慎更新。新版可能改变 Shamiko 的隐藏机制 |

## 相关文档

- [01-设备与root现状](01-设备与root现状.md)
- [02-云控组件排查](02-云控组件排查.md)
- [03-Magisk模块说明](03-Magisk模块说明.md)
