# 小米平板 5 Pro 12.4（elish）永久 root 与加固

> **M2105K81AC** · MIUI 14（V14.0.3.0.TKYCNXM）· Android 13 · 内核 4.19.157
> **Magisk 26.1 (26100)** · **BL 已解锁 · 永久 root**

本仓库记录这台平板的 root 现状、已装 Magisk 模块、云控/遥测组件排查与处置。

---

## 与同系列另两个仓库的区别

| | [OPPO PYC110](../PHONE-coloros16-ota-blocker) | [荣耀 Magic Vs2](../PHONE-honor_vs2_root) | **本仓库（小米平板）** |
|---|---|---|---|
| root 类型 | **临时**（Shark LKM） | **临时**（GhostLock） | **永久**（Magisk） |
| BL 状态 | 锁定 | 锁定 | **已解锁** |
| 重启后 | root 消失，需重跑 | root 消失，需重跑 | **root 依然在** |
| 模块持久化 | late-load，需 metamodule | late-load，需 metamodule | **Magisk 原生支持** |
| 环境 | Android 16 / 内核 6.12 | Android 15 / 内核 5.10 | **Android 13 / 内核 4.19** |

**这台平板是三台设备里最好处理的**：永久 root 意味着改动一次、长期有效，
不需要每次重启都重跑漏洞利用。

---

## 设备信息

| 项目 | 值 |
|---|---|
| 型号 | Xiaomi Pad 5 Pro 12.4 |
| 设备代号 | `elish` |
| 产品编号 | M2105K81AC |
| 系统 | MIUI 14 · **V14.0.3.0.TKYCNXM** |
| Android | **13** (SDK 33) |
| 构建 | `TKQ1.221013.002` · `test-keys` |
| 内核 | `4.19.157-perf-gbfafbd1901db` |
| 屏幕 | 1600×2560 · 360 dpi |
| Root | **Magisk 26.1 (26100)** |
| Bootloader | **已解锁**（`verifiedbootstate=green` 但可刷写） |
| 安全上下文 | `u:r:magisk:s0` |
| 已装应用 | 374 个包 |

> 注：`ro.boot.verifiedbootstate` 显示 `green` 是因为 Magisk 对启动状态做了
> 处理，实际 BL 是解锁的（能刷入 boot 分区安装 Magisk 本身就证明了这点）。

---

## 已装 Magisk 模块（9 个）

| 模块 | 作用 |
|---|---|
| `zygisk_shamiko` | **root 隐藏**。把已授权的 root 痕迹从目标 App 的进程视图中抹掉，应对银行/游戏的反作弊检测 |
| `zygisk_lsposed` | LSPosed 框架，Xposed 模块运行时 |
| **`yt-morphe`** | **YouTube 去广告**（v21.30.216 / Morphe patches 2.4.0）。挂载补丁版替换系统 YouTube |
| **`zygisk-detach`** | 阻止 Play 商店自动更新 YouTube（否则模块会被覆盖） |
| `miui_guard` | MIUI 保护/增强 |
| `RescueBrick` | **救砖模块**。开机卡死时自动回滚，避免刷坏后无法恢复 |
| `Automatic_brick_rescue` | 同上，另一套救砖方案（双保险） |
| `WorkSettingPro` | 工作设置增强 |
| `HttpCanary336` | HttpCanary 抓包工具的证书/系统集成 |
| `ProxyPinCA` | ProxyPin 抓包工具的 CA 证书安装 |

> **救砖双保险**是本机最值得说明的一点：`RescueBrick` + `Automatic_brick_rescue`
> 两个独立方案并存，即使某个模块把系统搞挂，也能自动回滚。
> 这是解锁 BL 的机器必须配备的保险。

### YouTube 去广告（2026-12-01 新增）

**方案**：`NoName-exe/revanced-extended` 提供的成品 Magisk 模块
（4.2k stars，2026-11-27 构建，Morphe patches 2.4.0）。

| 项 | 值 |
|---|---|
| 模块 | `yt-morphe` v21.30.216 (patches 2.4.0.mpp) |
| 大小 | 229 MB |
| 原理 | Magisk 挂载补丁版 `base.apk` 覆盖系统 YouTube |
| 副作用 | **原版 21.46.522 被卸载，降级到 21.30.216**（patches 尚不支持 21.46） |
| 配套 | `zygisk-detach` v1.24.0 + App `com.jhc.detach` 阻止商店更新（**已 detach**） |

安装时模块自动处理了版本降级：

```
- Updating com.google.android.youtube to 21.30.216
Failure [INSTALL_FAILED_VERSION_DOWNGRADE: ... 1561187872 < 1561314006]
- Uninstalling...                    ← 自动卸载原版
- Updating com.google.android.youtube to 21.30.216
- Mounting com.google.android.youtube
- Done
```

功能：移除视频/首页/Shorts 广告，后台播放，画中画，SponsorBlock 支持。

> ⚠️ **MIUI 装 APK 必须用 su**：
> `adb install` 会被 `INSTALL_FAILED_USER_RESTRICTED` 拦截。
> 正确做法：`adb push xxx.apk /data/local/tmp/` 然后
> `adb shell su -c "pm install -r /data/local/tmp/xxx.apk"`。

---

## 云控组件处置

### 处置结果

| 项 | 处置前 | 处置后 |
|---|---|---|
| 禁用包总数 | 24 | **34** |
| 云控/遥测包 | — | **10/10 已禁用** |
| 高通 QDMA 网络 | 可联网 | **UID 级 DROP** |
| 系统健康 | — | ✅ telephony 存活、网络可达 |

### 本次新禁用的 10 个包

| 包名 | 性质 | 关键证据 |
|---|---|---|
| `com.qualcomm.qti.autoregistration` | **运营商自动注册** | APK 内硬编码 **`http://zzhc.vnet.cn`**（明文 HTTP）；缓存 `build_fingerprint`/`wifi_macid`/`lte_imsi0`/`sim_iccid` |
| `com.miui.wmsvc` | **小米广告 SDK 配置下发** | 232× `track`，指向 `sdkconfig.ad.xiaomi.com` |
| `com.xiaomi.metoknlp` | 小米网络定位 SDK | 34× `upload` / 23× `collection` |
| `com.xiaomi.security.onetrack` | 安全遥测 | 38× `track` / 27× `Tracker` |
| `com.miui.otaprovision` | OTA 配置上报 | 31× `tracking` / 24× `collection` |
| `com.miui.uireporter` | MIUI UI 上报 | 19× `reporter` |
| `com.qti.diagservices` | 高通诊断采集 | 插入 PC 时启动，收集硬件数据 |
| `com.qualcomm.qti.devicestatisticsservice` | 高通设备统计 | — |
| `com.android.adservices.api` | Google 广告 ID | `ACCESS_ADSERVICES_AD_ID` / `COBALT_UPLOAD` |
| `com.android.ondevicepersonalization.services` | Google 设备画像 | AdServices 配套 |

### 之前已禁用的（本仓库接手时已是此状态）

`com.xiaomi.joyose`（性能遥测）、`com.miui.systemAdSolution`（广告框架，
UAD 直接标为 *Spyware*）、`com.miui.bugreport`（Mi Feedback）、
`com.miui.hybrid`（快应用，UAD: *"shows you ads and tracks you"*）、
`com.miui.newmidrive`（小米云盘）

---

## ⚠️ 一个必须记录的坑：UID 1001 是共享的

处置 `com.qualcomm.qti.autoregistration` 时，我按包名取 UID 加了 iptables 规则：

```bash
U=$(pm list packages -U | grep autoregistration | grep -oE 'uid:[0-9]+' | cut -d: -f2)
# → 1001
iptables -I OUTPUT -m owner --uid-owner 1001 -j DROP    # ❌ 危险
```

**UID 1001 是 `radio` 用户组，被 15 个以上的包共享**：

```
com.android.phone                    ← 电话
com.android.providers.telephony      ← 电话数据库
com.android.stk                      ← SIM 卡工具包
com.android.ons                      ← 运营商选择
com.android.cellbroadcastservice     ← 紧急广播
com.qualcomm.atfwd
vendor.qti.imsrcs
com.android.mms.service
com.qti.qualcomm.datastatusnotification
com.qti.dpmserviceapp
com.qualcomm.qti.uceShimService
com.qualcomm.qti.dynamicddsservice
com.miui.vsimcore
com.qti.qualcomm.deviceinfo
com.qualcomm.qti.autoregistration    ← 想拦的就是它
```

**这条规则等于切断整个蜂窝通信栈。** 发现后立即撤销：

```bash
iptables -D OUTPUT -m owner --uid-owner 1001 -j DROP
```

验证 `com.android.phone` 仍存活、网络可达，确认无残留影响。

### 教训写进了脚本

`tools/harden.sh` 和 Magisk 模块的 `service.sh` 都加了 `uid_is_dedicated()` 检查：

```bash
uid_is_dedicated() {
  CNT=$(pm list packages -U 2>/dev/null | grep -c "uid:$1\$")
  [ "$CNT" = "1" ]
}
```

只有 UID 被**恰好一个**包占用时才允许拦截。实测输出：

```
OK   DROP uid=10211 (com.qti.qcc)
SKIP com.qualcomm.qti.autoregistration — uid 1001 is SHARED by 15 packages (blocking would break them)
```

**自动化防呆比人靠谱。** 这个检查现在会阻止任何人再犯同样的错误。

---

## ⚠️ 第二个坑：QDMA 禁不掉

`com.qti.qcc`（高通 QDMA）在三台设备上都有，行为一致：

```
*PERS* UID 10211 ProcessRecord{3af52f 3761:com.qti.qcc/u0a211}
    PERS #75: pers   F/ /PER  LCMN  t: 0 3761:com.qti.qcc/u0a211 (fixed)
```

`android:persistent="true"` + `(fixed)` = 系统强制守护，`disable-user` /
`suspend` / `kill -9` 全部无效，进程壳永远在。

但 `enabled=3` 后它零采集、零联网，所以处理方式是：

```bash
pm disable-user --user 0 com.qti.qcc
pm suspend --user 0 com.qti.qcc
iptables -I OUTPUT -m owner --uid-owner 10211 -j DROP
```

彻底移除需要改系统分区（本机虽是永久 root，但删系统包会破坏 MIUI 完整性）。

---

## 一键加固

```bash
adb push tools/harden.sh /data/local/tmp/
adb shell su -c "sh /data/local/tmp/harden.sh"
```

输出示例：

```
=== [1/4] Disable telemetry / cloud-control packages ===
  OK   com.qualcomm.qti.autoregistration
  OK   com.miui.wmsvc
  ...
  OK   cleared cached fingerprint (build_fingerprint/wifi_macid/imsi/iccid)

=== [2/4] Neutralize Qualcomm QDMA & add UID-level net block ===
  OK   com.qti.qcc disabled
  OK   com.qti.qcc suspended
  OK   DROP uid=10211 (com.qti.qcc)
  SKIP com.qualcomm.qti.autoregistration — uid 1001 is SHARED by 15 packages

=== [3/4] Persistence info ===
  Magisk modules present: 9

==========================================
 VERIFY
==========================================
root          : uid=0 OK
Magisk        : 26100
SELinux       : Enforcing
disabled pkgs : 34
cloud pkgs    : 10/10 disabled
QDMA          : disabled + net-blocked (uid=10211)
iptables UID  : 1
telephony     : com.android.phone alive (pid 3685)
network       : reachable OK
```

### 持久化

包禁用（`packages.xml`）**重启后自动保持**，无需任何操作。

iptables 规则**重启会丢失**。两种解决方式：

**方式 A（推荐）**：安装 Magisk 模块

```bash
adb push xiaomi_harden-v1.0.0.zip /data/local/tmp/
# 在 Magisk App 里「从本地安装」，或者：
adb shell su -c "magisk --install-module /data/local/tmp/xiaomi_harden-v1.0.0.zip"
```

模块的 `service.sh` 会在每次开机时自动重加 UID 规则（同样带共享 UID 检查）。

**方式 B**：每次重启手动跑一遍 `harden.sh`（幂等，无副作用）。

---

## 仓库结构

```
TAB-xiaomi_pad5pro_root/
├── README.md                          ← 本文件
├── tools/
│   └── harden.sh                      ← 一键加固脚本
├── module/
│   └── xiaomi_harden/
│       ├── module.prop
│       └── service.sh                 ← 开机自动重加 iptables 规则
├── xiaomi_harden-v1.0.0.zip           ← 打包好的 Magisk 模块
└── docs/
    ├── 01-设备与root现状.md
    ├── 02-云控组件排查.md
    └── 03-Magisk模块说明.md
```

---

## 免责声明

仅供**自有设备**使用。禁用系统包可能导致部分功能失效（详见各文档的「风险」小节）。
解锁 BL 会降低设备安全性，请自行判断。**禁止用于他人设备或商业用途。**
