# 03 · Magisk 模块说明

> 采集时间：2026-12-01
> 本机 Magisk 26.1 (26100)，共 9 个模块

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
zygisk_lsposed
zygisk_shamiko
```

### 按用途分类

| 类别 | 模块 | 说明 |
|---|---|---|
| **root 隐藏** | `zygisk_shamiko` | 核心，见下 |
| **框架** | `zygisk_lsposed` | Xposed 模块运行时 |
| **救砖** | `RescueBrick` + `Automatic_brick_rescue` | 双保险，见下 |
| **抓包** | `HttpCanary336` + `ProxyPinCA` | 两个抓包工具的 CA 证书 |
| **系统增强** | `miui_guard`、`WorkSettingPro`、`GGAT_10007` | — |

---

## 重点模块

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
