# 01 · 设备与 root 现状

> 采集时间：2026-12-01
> 设备：Xiaomi Pad 5 Pro 12.4（elish / M2105K81AC）

## 硬件与系统

| 项目 | 值 | 采集命令 |
|---|---|---|
| 型号 | Xiaomi Pad 5 Pro 12.4 | `getprop ro.product.marketname` |
| 设备代号 | `elish` | `getprop ro.product.device` |
| 产品编号 | M2105K81AC | `getprop ro.product.model` |
| 系统版本 | MIUI 14 · V14.0.3.0.TKYCNXM | `getprop ro.build.display.id` |
| Android | 13 | `getprop ro.build.version.release` |
| SDK | 33 | `getprop ro.build.version.sdk` |
| 构建 ID | TKQ1.221013.002 | `getprop ro.build.description` |
| 构建类型 | `test-keys` | 同上 |
| 内核 | 4.19.157-perf-gbfafbd1901db | `uname -r` |
| 屏幕 | 1600×2560 · 360 dpi | `wm size` / `wm density` |
| 设备指纹 | `Xiaomi/elish/elish:13/TKQ1.221013.002/V14.0.3.0.TKYCNXM:user/release-keys` | — |

## Root 状态

```
$ adb shell su -c "id -u"
0
$ adb shell su -c "cat /proc/self/attr/current"
u:r:magisk:s0

$ adb shell su -c "magisk -V"
26100
$ adb shell su -c "magisk -v"
26.1:MAGISK:R
```

| 项目 | 值 |
|---|---|
| Root 方案 | **Magisk 26.1 (26100)** |
| Root 类型 | **永久**（重启后保持） |
| SELinux | Enforcing |
| 安全上下文 | `u:r:magisk:s0` |
| adb shell 默认身份 | `uid=2000(shell)`，需 `su` 提权 |

### Bootloader 状态说明

```bash
$ adb shell getprop ro.boot.verifiedbootstate
green
$ adb shell getprop ro.boot.flash.locked
1
$ adb shell getprop ro.secureboot.lockstate
locked
```

**这三个值显示"已锁定/验证通过"，但 BL 实际是解锁的。** 判断依据：

1. 能刷入 patch 过的 boot 分区安装 Magisk —— 锁定的 BL 不允许
2. `ro.build.description` 是 `test-keys`（非 `release-keys`）
3. Magisk 会对 Verified Boot 状态做处理，使属性看起来正常（这是它的
   root 隐藏功能的一部分，配合 `zygisk_shamiko` 使用）

> **不要被 `verifiedbootstate=green` 误导。** 在已 root 的机器上，这个属性
> 不可信。真正判断 BL 状态要看能否 `fastboot flash boot`。

## 已装应用

```
总包数: 374
已禁用: 34（加固后）
```

## Magisk 状态

```
$ adb shell su -c "ls /data/adb/modules/"
Automatic_brick_rescue
GGAT_10007
HttpCanary336
ProxyPinCA
RescueBrick
WorkSettingPro
miui_guard
zygisk_lsposed
zygisk_shamiko
```

共 9 个模块，详见 [03-Magisk模块说明](03-Magisk模块说明.md)。

## 与另两台设备的差异

| 维度 | OPPO PYC110 | 荣耀 Vs2 | **本机** |
|---|---|---|---|
| Android | 16 | 15 | **13** |
| 内核 | 6.12 (SM4850) | 5.10 (SM8550) | **4.19 (SM8250)** |
| root | Shark LKM 临时 | GhostLock LKM 临时 | **Magisk 永久** |
| BL | 锁定 | 锁定 | **已解锁** |
| 每次重启 | 需重跑攻击 | 需重跑攻击 | **什么都不用做** |
| 模块机制 | KSU late-load | KSU late-load | **Magisk 原生** |

**核心差异**：另两台是"内存里 root，重启即失"，本机是"分区级 root，永久有效"。
这带来两个好处和一个坏处：

- ✅ 改一次长期有效，无需反复操作
- ✅ Magisk 模块（如 Shamiko 隐藏）可以常驻
- ❌ 系统完整性被破坏，部分 App 会检测到（靠 Shamiko 缓解）
