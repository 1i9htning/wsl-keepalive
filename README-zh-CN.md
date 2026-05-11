# wsl-keepalive

[English](./README.md)

`wsl-keepalive` 是一个小型 Bash 脚本，用来通过在目标发行版中启动一个 `sleep infinity` 进程，让对应的 WSL 发行版持续保持运行状态。

当你希望 WSL 在后台持续存活，而不是在最后一个 Linux 进程退出后很快自动关闭时，这个脚本会比较有用。

## 工作原理

通常情况下，WSL 实例在没有剩余进程时会自动停止。

这个脚本通过以下方式避免这种情况：

1. 在 WSL 内调用 `powershell.exe`。
2. 通过 PowerShell 和 WMI 创建一个隐藏的 Windows 进程。
3. 启动下面这条命令：

```bash
wsl.exe -d <distro> --exec sleep infinity
```

由于这个进程是从 Windows 侧拉起的，它可以独立存在，并持续让指定的 WSL 发行版保持运行。

脚本还使用了以下状态文件：

- `/dev/shm/wsl_keepalive_lock`：轻量级锁标记。
- `$HOME/.wsl-keepalive/.enabled`：自动启动开关标记。

## 依赖条件

- 已安装并可正常使用 WSL。
- 在 WSL 中可以调用 `powershell.exe`。
- Windows 侧可以调用 `wsl.exe`。
- 目标发行版中存在 `sleep` 命令。
- 如果你要使用 `enable`，需要你的 shell 启动流程会加载 `~/.bashrc`。

## 安装

把脚本放到你的 `PATH` 中即可。

例如：

```bash
mkdir -p ~/.local/bin
cp ./wsl-keepalive ~/.local/bin/wsl-keepalive
chmod +x ~/.local/bin/wsl-keepalive
```

同时确认 `~/.local/bin` 已经在你的 `PATH` 里。

## 发行版选择

脚本会优先使用 `WSL_DISTRO_NAME` 环境变量。

如果该变量不存在，则回退到：

```text
Ubuntu-22.04
```

如果你的发行版名称不同，建议直接在该发行版内部运行脚本，这样 `WSL_DISTRO_NAME` 会自动带上；或者直接修改脚本里的默认值。

## 用法

```bash
wsl-keepalive start
wsl-keepalive stop
wsl-keepalive status
wsl-keepalive enable
wsl-keepalive disable
```

另外还有一个供 shell 自动触发使用的内部命令：

```bash
wsl-keepalive autostart
```

## 命令说明

### `start`

如果当前未运行保活进程，则启动保活。

可能输出：

```text
started
already running
```

### `stop`

停止匹配 `sleep infinity` 的进程，并删除锁文件。

输出：

```text
stopped
```

注意：当前实现使用的是 `pkill -f "sleep infinity"`。这样做简单直接，但也可能误匹配到发行版内其他无关的 `sleep infinity` 进程。

### `status`

显示保活进程是否处于运行状态，以及自动启动是否启用。

示例输出：

```text
running: yes
autostart: enabled
```

### `enable`

启用自动启动，具体会做两件事：

1. 创建 `$HOME/.wsl-keepalive/.enabled`。
2. 如果 `~/.bashrc` 中还没有对应内容，就追加下面这段：

```bash
# WSL-KeepAlive-Trigger
~/.local/bin/wsl-keepalive autostart
```

输出：

```text
autostart enabled
```

注意：这里默认脚本安装在 `~/.local/bin/wsl-keepalive`。

### `disable`

通过删除启用标记文件来关闭自动启动。

输出：

```text
autostart disabled
```

注意：这个操作不会删除之前写入 `~/.bashrc` 的触发代码，只是通过标记文件让它失效。

## 自动启动行为

执行过 `enable` 后，加入到 `.bashrc` 的代码会调用：

```bash
wsl-keepalive autostart
```

`autostart` 只有在以下条件同时满足时才会真正启动保活进程：

- 启用标记存在。
- 锁文件当前不存在。

它的输出会被抑制，因此正常打开 shell 时不会看到额外提示。

## 当前限制

- `stop` 可能会终止其他命令行同样匹配 `sleep infinity` 的进程。
- `enable` 默认假设脚本路径为 `~/.local/bin/wsl-keepalive`。
- `disable` 不会自动清理注入到 `.bashrc` 中的内容。
- 锁文件只是一个标记，脚本仍然会额外用 `pgrep` 检查真实进程状态。

## 许可证

见 `LICENSE`。
