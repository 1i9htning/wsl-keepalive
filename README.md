# wsl-keepalive

[English](./README.en.md)

> 一个简单的 WSL 后台保活脚本。

## WSL 2 原生保活：无需再使用本脚本

**使用 WSL 2 且 WSL 版本为 2.5.4 或更高时，可以通过原生配置保持发行版运行，不再需要本脚本。**

在 Windows 用户目录下创建或编辑 `%UserProfile%\.wslconfig`（不是发行版内的 `/etc/wsl.conf`），添加以下配置。如果已有 `[general]` 节，请将该设置合并到现有节中，不要重复添加节：

```ini
[general]
instanceIdleTimeout=-1
```

`instanceIdleTimeout=-1` 表示禁用发行版空闲时的自动关闭。

保存配置后，在 **Windows PowerShell** 中运行以下命令，然后重新启动 WSL，使配置生效：

```powershell
wsl --shutdown
```

**注意：此命令会停止所有正在运行的 WSL 发行版，请先保存工作。**

如果已安装本脚本，可以在 WSL 中运行 `wsl-keepalive uninstall` 将其移除。旧版 WSL 仍可使用本脚本，相关用法保留如下。

官方说明：[WSL 通用设置](https://learn.microsoft.com/en-us/windows/wsl/wsl-config#general-wsl-settings) · [WSL 2.5.4 发布说明](https://github.com/microsoft/WSL/releases/tag/2.5.4)

`wsl-keepalive` 是一个小型 Bash 脚本，用来通过在目标发行版中维持一个后台 `sleep infinity` 进程，让对应的 WSL 发行版持续保持运行状态

对于不支持上述原生配置的旧版 WSL，当你希望 WSL 在后台持续存活，而不是在最后一个 Linux 进程退出后很快自动关闭时，可以使用这个脚本

## 工作原理

通常情况下，WSL 实例在没有剩余进程时会自动停止

这个脚本通过以下方式避免这种情况：

1. 在 WSL 内调用 `powershell.exe`
2. 从 Windows 侧启动 `wsl.exe`
3. 在目标发行版里执行一个很小的 helper 脚本
4. 由 helper 写入 PID 文件后 `exec sleep infinity`

由于这个进程是从 Windows 侧拉起的，它可以独立存在，并持续让指定的 WSL 发行版保持运行

脚本会使用这些状态文件：

- `/dev/shm/wsl_keepalive_lock`：轻量级锁标记
- `$HOME/.wsl-keepalive/.enabled`：自动启动开关标记
- `$HOME/.wsl-keepalive/keepalive.pid`：保活进程 PID
- `$HOME/.wsl-keepalive/distro`：最近一次成功解析到的发行版名
- `$HOME/.wsl-keepalive/wsl-keepalive.log`：运行日志

## 依赖条件

- 已安装并可正常使用 WSL
- 在 WSL 中可以调用 `powershell.exe`
- Windows 侧可以调用 `wsl.exe`
- 目标发行版中存在 `sleep` 命令
- 如果你要使用 `enable`，需要你的 shell 启动流程会加载对应的 rc 文件，例如 bash 的 `~/.bashrc`、zsh 的 `~/.zshrc`

## 安装

在项目根目录执行：

```bash
bash ./scripts/install.sh
```

它会把独立副本安装到 `~/.local/bin/wsl-keepalive`

## 发行版选择

脚本会按下面的顺序解析目标发行版：

1. `WSL_KEEPALIVE_DISTRO`
2. `WSL_DISTRO_NAME`
3. `$HOME/.wsl-keepalive/distro`

你也可以显式设置：

```bash
export WSL_KEEPALIVE_DISTRO="你的发行版名"
```

## 用法

```bash
wsl-keepalive start
wsl-keepalive stop
wsl-keepalive status
wsl-keepalive enable
wsl-keepalive disable
wsl-keepalive doctor
wsl-keepalive uninstall
wsl-keepalive version
```

另外还有一个供 shell 自动触发使用的内部命令：

```bash
wsl-keepalive autostart
```

## 命令说明

### `start`

如果当前未运行保活进程，则启动保活

可能输出：

```text
started
already running
```

### `stop`

停止记录在 PID 文件中的保活进程，并删除本地状态文件

输出：

```text
stopped
```

当前实现使用 PID 文件精确跟踪保活进程，不再依赖 `pkill -f "sleep infinity"` 这种模糊匹配

### `status`

显示保活进程是否处于运行状态，以及自动启动是否启用

示例输出：

```text
running: yes
autostart: enabled
log: /home/you/.wsl-keepalive/wsl-keepalive.log
```

### `enable`

启用自动启动，具体会做两件事：

1. 创建 `$HOME/.wsl-keepalive/.enabled`
2. 如果当前 shell 对应的 rc 文件中还没有对应内容，就追加已安装脚本路径，例如：

```bash
# WSL-KeepAlive-Trigger
/home/you/.local/bin/wsl-keepalive autostart
```

如果当前还没有运行保活进程，`enable` 也会立刻启动一次，因此不需要再手动执行 `start`

### `disable`

通过删除启用标记文件来关闭自动启动

这不会删除之前写入 shell rc 文件的触发代码；如果需要完整清理，请使用 `uninstall`

### `doctor`

输出当前环境诊断信息，例如：

- 是否运行在 WSL 中
- `powershell.exe` 当前是否真的可调用
- 使用中的 rc 文件
- 发行版解析结果与持久化值
- 安装状态、启用状态、运行状态

### `uninstall`

完整移除已安装命令和本地状态：

- 停止保活进程
- 关闭自动启动
- 删除写入到 `~/.bashrc` 和 `~/.zshrc` 的触发块
- 删除 `~/.local/bin/wsl-keepalive`
- 删除 `~/.wsl-keepalive/`

## 自动启动行为

执行过 `enable` 后，加入到 shell rc 文件的代码会调用：

```bash
wsl-keepalive autostart
```

`autostart` 在 shell 启动时只负责投递一个后台重试 worker；真正的重试和启动由这个 worker 完成，同时它也会用锁目录避免并发重复启动

## 当前限制

- lock 文件只是一个辅助标记，真实状态以 PID 文件和进程存活检查为准

## 许可证

见 `LICENSE`
