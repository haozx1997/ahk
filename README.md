# AHK 个人改键与效率脚本

基于 **AutoHotkey v2** + **Windows 注册表内核级改键（Scancode Map）** 的个人键盘增强配置，解决普通 AHK 映射 `CapsLock` 在管理员窗口、游戏或钩子超时下偶发失效的问题。

---

## 新电脑一键配置

在新 Windows 电脑上打开 **PowerShell**，直接运行以下一行命令即可：

```powershell
irm https://raw.githubusercontent.com/haozx1997/ahk/main/setup-new-pc.ps1 | iex
```

脚本会自动完成以下全部操作：
1. 自动弹出 UAC 请求管理员权限；
2. 检测并安装 **AutoHotkey v2**（未安装时通过 `winget` 静默安装）；
3. 部署最新版 `rAlt.ahk`（默认存放于 `%USERPROFILE%\Documents\ahk\rAlt.ahk`）；
4. 创建并立即启动计划任务 **`rAlt - 管理员登录启动`**（最高管理员权限、兼容笔记本电池模式）；
5. 写入注册表内核级映射：物理 **`CapsLock` → `Left Ctrl`**。

> **提示**：执行完成后，请**注销或重启一次 Windows**，内核级 `CapsLock → Left Ctrl` 改键即可永久生效。

### 自定义路径与一键还原

如果将本仓库下载到本地，也可在仓库目录下运行：

```powershell
# 自定义 rAlt.ahk 部署目录
.\setup-new-pc.ps1 -InstallDir "C:\DDD\softwares\AAA"

# 一键还原（停止脚本、删除开机计划任务、恢复系统默认 CapsLock）
.\setup-new-pc.ps1 -Uninstall
```

---

## 快捷键速查

### 核心改键与输入法

| 按键 / 组合 | 功能 | 实现方式 |
| :--- | :--- | :--- |
| `CapsLock` | 映射为 **`Left Ctrl`** | Windows 注册表 `Scancode Map`（内核级，管理员窗口/游戏全生效） |
| `右 Alt`（单击） | 切换中英文输入法（中文布局发 `Ctrl+Space`，其他发 `Win+Space`） | `rAlt.ahk` |
| `右 Alt`（双击） | 切换 **大写锁定（Caps Lock）**（已屏蔽长按连发误触） | `rAlt.ahk` |
| `ScrollLock` | 切换微软拼音 **双拼 / 全拼** | `rAlt.ahk` |
| `NumLock` | 立即锁定 Windows（`LockWorkStation`） | `rAlt.ahk` |

### 音量与媒体控制

| 按键 / 组合 | 功能 |
| :--- | :--- |
| `AppsKey + Pause` | 静音 |
| `AppsKey + PgUp` / `PgDn` | 增大 / 降低音量 |
| `AppsKey + Insert` | 播放 / 暂停 |
| `AppsKey + Home` / `End` | 上一首 / 下一首 |
| `Win + 滚轮上 / 下` | 增大 / 降低音量 |
| `Win + 滚轮左 / 右` | 上一首 / 下一首 |
| `Win + 鼠标中键` / `Win + F1` | 播放 / 暂停 |
| `F24 + 滚轮上 / 下` | 增大 / 降低音量 |

### 其他快捷绑定

| 按键 / 组合 | 功能 |
| :--- | :--- |
| `鼠标侧键 1 (XButton1)` | 发送 `Alt + Shift + S` |
| `按住 F23 + 鼠标左 / 右移` | 触发方向键 `Left` / `Right` |
| `Launch_App2` | 运行 `D:\me\Documents\ahk\win+L.bat` |

---

## 文件说明

- `rAlt.ahk`：AutoHotkey v2 主脚本
- `setup-new-pc.ps1`：新电脑一键安装 / 卸载还原脚本（注册表改键 + 管理员登录自启动）
- `keyboard_V1a.ino` / `MM/`：自定义键盘固件与相关文件
