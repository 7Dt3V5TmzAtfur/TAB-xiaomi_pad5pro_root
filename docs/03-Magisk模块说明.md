# 03 · Magisk 模块说明

> 采集时间：2026-12-01
> 本机 Magisk 26.1 (26100)，共 **11** 个模块

## 已装模块清单

```
$ adb shell su -c "ls /data/adb/modules/"
Automatic_brick_rescue
GGAT_10007
HttpCanary336
ProxyPinCA
RescueBrick
WorkSettingPro
miui_guard
yt-morphe              ← 2026-12-01 新增
zygisk-detach          ← 2026-12-01 新增
zygisk_lsposed
zygisk_shamiko
```

### 按用途分类

| 类别 | 模块 | 说明 |
|---|---|---|
| **root 隐藏** | `zygisk_shamiko` | 核心，见下 |
| **框架** | `zygisk_lsposed` | Xposed 模块运行时 |
| **YouTube 去广告** | `yt-morphe` + `zygisk-detach` | 2026-12-01 新增，见下 |
| **救砖** | `RescueBrick` + `Automatic_brick_rescue` | 双保险，见下 |
| **抓包** | `HttpCanary336` + `ProxyPinCA` | 两个抓包工具的 CA 证书 |
| **系统增强** | `miui_guard`、`WorkSettingPro`、`GGAT_10007` | — |

---

## 重点模块

### `yt-morphe` —— YouTube 去广告（2026-12-01 新增）

**方案选型过程**：

| 方案 | 评价 |
|---|---|
| ReVanced Manager（30k stars） | 需要在手机上手动 patch，步骤多 |
| j-hc/revanced-magisk-module（7.7k，日更） | 构建产物按需生成，最新 release 只有 Google Photos |
| **NoName-exe/revanced-extended（4.2k）** | ✅ **提供现成 Magisk 模块，2026-11-27 构建** |
| Svznify/MorpheX | 版本更旧（20.47.62） |

**最终选用**：`NoName-exe/revanced-extended` 的 `youtube-morphe-module-v21.30.216-all.zip`

```
模块 ID     : yt-morphe
版本        : v21.30.216 (patches 2.4.0.mpp)
versionCode : 166
构建时间    : 2026-11-27
大小        : 229 MB
```

**模块结构**：

```
yt-morphe/
├── module.prop
├── config              PKG_NAME=com.google.android.youtube
│                       PKG_VER=21.30.216
├── base.apk            ← 补丁过的 YouTube（79 MB）
├── stock/base.apk      ← 原版 YouTube（199 MB，用于对照/回滚）
├── bin/{arm64,arm,x64,x86}/cmpr   解压工具
├── utils.sh  service.sh  action.sh  uninstall.sh
└── META-INF/           Magisk 安装脚本
```

**工作原理**：用 Magisk 的挂载机制，把 `base.apk` 覆盖到
`/data/app/.../com.google.android.youtube-.../base.apk`。系统看到的
是补丁版，但包名、签名、数据都保持原样。

**安装时发生的重要事件**：

```
- Updating com.google.android.youtube to 21.30.216
Failure [INSTALL_FAILED_VERSION_DOWNGRADE: Downgrade detected:
  Update version code 1561187872 is older than current 1561314006]
- Uninstalling...
- Updating com.google.android.youtube to 21.30.216
- Extracting native libs
- Mounting com.google.android.youtube
- Optimizing com.google.android.youtube
- Done
```

**模块自动卸载了原版 21.46.522，然后安装 21.30.216 并挂载。**
这是预期行为——Morphe patches 2.4.0 只支持到 21.30.216，无法直接
补丁 21.46.522。

> ⚠️ **代价：降级 + 重装，YouTube 的本地设置和数据会重置。**
> 账号登录状态如果存在 Google 账号体系里则不受影响。

**安装后状态**：

```
versionName=21.30.216
codePath=/data/app/~~Cwmbd1-.../com.google.android.youtube-.../
mount: /dev/block/dm-39 on .../base.apk type f2fs    ← 挂载生效
```

**功能验证**：通过 URL intent 启动成功，界面正常，底部导航（首页/Shorts/
订阅/媒体库）完好，无崩溃。因国内网络访问 YouTube 受限，未能完整验证
去广告效果。

**补丁包含的功能**（Morphe patches 2.4.0 标准集）：

- 移除视频广告 / 首页广告 / Shorts 广告
- 后台播放
- 画中画
- 移除视频信息栏广告
- SponsorBlock 支持
- 禁用 Play Store 更新检测

### `zygisk-detach` —— 阻止 Play 商店自动更新（2026-12-01 新增）

**为什么需要**：YouTube Morphe 是 21.30.216，但 Play 商店会不断提示更新到
最新版。一旦更新，模组挂载就会被覆盖，去广告失效。

```
模块 ID     : zygisk-detach
版本        : v1.24.0
作者        : j-hc
大小        : 362 KB
依赖        : Zygisk（本机 zygisk=1，已启用）
```

**配套 App**：`com.jhc.detach`（zygisk-detach-app v1.4，1.4 MB）

**安装踩的坑**：

```bash
$ adb install zygisk-detach-app-v1.4.apk
Failure [INSTALL_FAILED_USER_RESTRICTED: Install canceled by user]
```

MIUI 的「通过 USB 安装应用」限制拦截了标准 adb install。**正确做法是用
su 绕过**：

```bash
adb push zygisk-detach-app-v1.4.apk /data/local/tmp/
adb shell su -c "pm install -r /data/local/tmp/zygisk-detach-app-v1.4.apk"
# → Success
```

> 这是 MIUI 的常见限制，其他机型（OPPO/荣耀）上 adb install 正常。
> **以后在这台平板上装 APK 一律用 `su -c pm install`。**

#### ⚠️ 踩坑记录：App 报 "zygisk-detach is not installed"

**现象**：装完模块后打开 App，界面一闪而过只显示
`zygisk-detach is not installed`，然后退出。

**根因**：`magisk --install-module` 解压到 `/data/adb/modules_update/`，
**需要重启才迁移到 `/data/adb/modules/`**。我装完就清理临时文件、又没重启，导致：

```bash
$ ls /data/adb/modules/zygisk-detach/
module.prop     214 B
update          0 B      ← 空标记，表示"待迁移但从未完成"

$ ls /data/adb/modules/zygisk-detach/zygisk/
No such file or directory        ← 关键的 .so 文件根本不存在
```

而 App 检测的正是 `modules/zygisk-detach/` 下的完整性。

**对比 `yt-morphe` 为什么没受影响**：它的实际挂载源是
`/data/adb/rvhc/yt-morphe.apk`（79 MB），**独立于 modules 目录**，
所以即使 modules 里的文件不全也能正常工作。

**修复步骤**：

```bash
# 1. 手动迁移（不改动 modules_update 里的原始数据）
adb shell su -c "rm -rf /data/adb/modules/zygisk-detach"
adb shell su -c "cp -a /data/adb/modules_update/zygisk-detach /data/adb/modules/"
adb shell su -c "rm -f /data/adb/modules/zygisk-detach/update"

# 2. 用 CLI 直接 detach（不依赖 App UI，立即生效）
adb shell su -c "/data/adb/modules/zygisk-detach/detach detach com.google.android.youtube"
# → Changes are applied. No need for a reboot!

# 3. 验证
adb shell su -c "/data/adb/modules/zygisk-detach/detach list"
# → com.google.android.youtube
```

**修复后**：App 界面正常，YouTube 显示为已勾选（`Detached` 标签下）。

#### CLI 用法（比 App 更可靠）

detach 模块自带一个 CLI，有 5 个子命令：

```bash
DETACH=/data/adb/modules/zygisk-detach/detach

$DETACH list                          # 列出已 detach 的包
$DETACH detach <package>              # detach 单个包
$DETACH detachall                     # detach 所有
$DETACH reset                         # 全部撤销
$DETACH serialize                     # 重新生成 detach.bin
```

> **注意**：CLI 不支持 `ls` / `--help`，只接受上面 5 个命令，输错会提示
> `Accepted commands are: 'detach', 'detachall', 'reset', 'list', 'serialize'`。

数据落地在 `/data/adb/zygisk-detach/detach.bin`（52 字节）。

**结论**：`magisk --install-module` 之后**要么重启，要么手动迁移**。
App 的 "not installed" 不代表模块损坏，只是文件没到位。

**detach 后 Play 商店不再看到 YouTube，也就不会提示更新。**


### `zygisk_shamiko` —— root 隐藏

**这是解锁 BL 设备上最重要的模块。**

它的作用是把 root 痕迹从目标 App 的进程视图中抹掉，让银行、游戏、支付类
App 检测不到设备已 root。

具体机制：
- 拦截 App 对 `/system/bin/su`、`/sbin/magisk` 等路径的访问
- 隐藏 Magisk 的挂载点（`mount` 输出过滤）
- 清理可疑的系统属性
- 处理 Zygisk 的注入痕迹

> **与另两台设备的对比**：OPPO 和荣耀用的是 KernelSU + 关闭 `su_compat`，
> 但后来证明那条路会锁死自己（详见 OPPO 仓库 docs/07 的「致命误判修正」）。
> **本机用 Magisk + Shamiko 才是正确做法**：既保留 root，又隐藏痕迹。

配置要点：
- 在 Magisk App 的「设置」里启用 **Zygisk**
- 在 Shamiko 的配置里勾选需要隐藏的 App
- 如果要隐藏 Magisk 自身的包名，用「隐藏 Magisk 应用」功能

### `RescueBrick` + `Automatic_brick_rescue` —— 救砖双保险

**解锁 BL 的设备必须配备这个。**

两套独立的救砖方案并存：

| 模块 | 机制 |
|---|---|
| `RescueBrick` | 开机卡死时自动回滚最近的模块变更 |
| `Automatic_brick_rescue` | 另一套实现，检测到 bootloop 时自动禁用可疑模块 |

为什么需要两个：
- 单个救砖模块本身也可能失效（比如它自己被错误配置影响）
- 两套独立实现互为备份
- 本机装了 `zygisk_lsposed`（Xposed 框架），这类模块最容易导致 bootloop

**实测价值**：安装 Xposed 模块后如果开机卡在 logo，救砖模块会自动接管，
进入安全模式并禁用最后安装的模块，避免必须重新刷机。

### `zygisk_lsposed` —— Xposed 框架

LSPosed 是 Xposed 的现代实现（基于 Zygisk）。它本身不改变行为，
是给 Xposed 模块（如「应用变量」「去广告」类模块）提供运行时。

目前 `ls /data/adb/modules/` 里看不到具体的 Xposed 模块，说明框架装了但
没有装模块，或者模块放在其他位置（LSPosed 的模块在 `/data/adb/lspd/modules/`）。

> ⚠️ **注意**：LSPosed 会增加被检测的概率。有些 App 会检查 LSPosed 的存在。
> 如果遇到某个 App 检测 root，先试关掉 LSPosed 再测。

### 抓包相关：`HttpCanary336` + `ProxyPinCA`

这两个是**把抓包工具的 CA 证书装进系统证书区**的模块。

`HttpCanary` 和 `ProxyPin` 都是安卓抓包工具。默认情况下它们只能安装
"用户证书"，而 Android 7+ 的 App 默认不信任用户证书，只信任系统证书。
这两个模块把证书移到 `/system/etc/security/cacerts/`，让所有 App 都信任。

**安全提示**：装了这两个模块后，**任何能截获你流量的人都可以解密你的 HTTPS**。
如果不需要长期抓包，建议用完后禁用这两个模块。

### `miui_guard` / `WorkSettingPro` / `GGAT_10007`

| 模块 | 推测作用 |
|---|---|
| `miui_guard` | MIUI 系统保护/增强（可能是防止 MIUI 自动恢复被禁用的包） |
| `WorkSettingPro` | 工作设置增强 |
| `GGAT_10007` | 不明确，可能是某个 App 的辅助模块 |

> 这三个模块的具体功能未深究。如果需要清理，建议先在 Magisk App 里
> 暂时禁用，观察一两天确认无影响再删除。

---

## 本仓库新增的模块：`xiaomi_harden`

```bash
adb push xiaomi_harden-v1.0.0.zip /data/local/tmp/
adb shell su -c "magisk --install-module /data/local/tmp/xiaomi_harden-v1.0.0.zip"
```

或者在 Magisk App → 模块 → 从本地安装。

### 作用

只做一件事：**每次开机自动重加 `com.qti.qcc` 的 UID 级 iptables DROP 规则。**

因为包禁用（`packages.xml`）重启后自动保持，但 iptables 规则会丢失。

### service.sh 的逻辑

```bash
QCC_PKG=com.qti.qcc

# 等包管理器就绪（最多 20 秒）
for i in 1 2 3 4 5 6 7 8 9 10; do
  pm list packages 2>/dev/null | grep -q "package:$QCC_PKG" && break
  sleep 2
done

U=$(pm list packages -U 2>/dev/null | grep "^package:$QCC_PKG " | grep -oE 'uid:[0-9]+' | cut -d: -f2)
[ -z "$U" ] && exit 0

# 安全检查：UID 必须被恰好一个包占用
CNT=$(pm list packages -U 2>/dev/null | grep -c "uid:$U\$")
[ "$CNT" != "1" ] && exit 0        # ← 防止误伤共享 UID（如 1001）

# 幂等添加
iptables -D OUTPUT -m owner --uid-owner "$U" -j DROP 2>/dev/null
iptables -I OUTPUT -m owner --uid-owner "$U" -j DROP 2>/dev/null

pm disable-user --user 0 "$QCC_PKG" >/dev/null 2>&1
```

**那个 `CNT != 1` 检查是关键。** 它确保永远不会误拦共享 UID
（比如 1001 是 radio 组，拦了整个蜂窝通信就废了）。

### 卸载

```bash
adb shell su -c "touch /data/adb/modules/xiaomi_harden/remove"
# 重启后自动移除
```

或者直接在 Magisk App 里删除模块。

---

## 模块管理备忘

### 查看所有模块状态

```bash
adb shell su -c "ls /data/adb/modules/"
# 有 "disable" 文件 = 已禁用
# 有 "remove" 文件 = 待删除
```

### 安全模式下禁用模块

如果某个模块导致 bootloop：
1. 长按电源键进入 recovery（或让救砖模块自动接管）
2. 音量上键 + 电源键进安全模式
3. 在 Magisk App 里禁用可疑模块

### 模块日志

```bash
adb shell su -c "cat /data/adb/modules/<模块名>/service.log"
```

---

## 与另两台设备的模块机制对比

| | OPPO PYC110 | 荣耀 Vs2 | **小米平板** |
|---|---|---|---|
| 模块系统 | KernelSU | KernelSU | **Magisk** |
| 加载方式 | late-load（内存） | late-load（内存） | **原生（分区持久）** |
| 重启后 | 模块消失 | 模块消失 | **模块保持** |
| 需要 metamodule | ✅ meta-overlayfs | ✅ meta-overlayfs | ❌ 不需要 |
| root 隐藏方案 | 关 su_compat（**已验证是错的**） | 无 | **Shamiko** ✅ |

**本机的模块生态最完整、最省心。** 另两台因为 root 是临时的，每次重启
都要重新加载模块，且需要 metamodule 才能挂载 `system/` 内容。

> 这也是为什么推荐：**如果设备能解锁 BL，优先用 Magisk 永久 root**，
> 而不是折腾临时 root 方案。临时 root 适合 BL 锁死的机器（如 OPPO/荣耀），
> 但有大量限制。
