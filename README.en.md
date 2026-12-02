# wsl-keepalive

[简体中文](./README.md)

> A simple WSL background keep-alive script.

## Native WSL 2 keepalive: this script is no longer needed

**With WSL 2 and WSL version 2.5.4 or later, native configuration can keep your distributions running, so this script is no longer needed.**

Create or edit `%UserProfile%\.wslconfig` in your Windows user directory (not `/etc/wsl.conf` inside a distribution) and add the following configuration. If a `[general]` section already exists, merge the setting into it instead of adding another section:

```ini
[general]
instanceIdleTimeout=-1
```

`instanceIdleTimeout=-1` disables automatic distribution shutdown when idle.

After saving the configuration, run the following command in **Windows PowerShell**, then relaunch WSL to apply it:

```powershell
wsl --shutdown
```

**Warning: this command stops all running WSL distributions. Save your work first.**

If this script is already installed, run `wsl-keepalive uninstall` inside WSL to remove it. Older WSL versions can still use this script; its usage instructions remain below.

Official references: [General WSL settings](https://learn.microsoft.com/en-us/windows/wsl/wsl-config#general-wsl-settings) · [WSL 2.5.4 release notes](https://github.com/microsoft/WSL/releases/tag/2.5.4)

`wsl-keepalive` is a small Bash script that keeps a WSL distribution alive by maintaining a background `sleep infinity` process inside the target distro

For older WSL versions without the native configuration above, this script can keep WSL alive in the background instead of letting it shut down shortly after the last Linux process exits

## How it works

WSL instances usually stop when there are no remaining processes to keep them active

This script avoids that by:

1. Calling `powershell.exe` from inside WSL
2. Launching `wsl.exe` from the Windows side
3. Executing a tiny helper script inside the target distro
4. Letting that helper write a PID file and `exec sleep infinity`

Because that process is started from the Windows side, it continues to exist independently and keeps the selected WSL distribution running

The script uses these state files:

- `/dev/shm/wsl_keepalive_lock` as a lightweight lock marker
- `$HOME/.wsl-keepalive/.enabled` as the autostart flag
- `$HOME/.wsl-keepalive/keepalive.pid` as the keepalive PID file
- `$HOME/.wsl-keepalive/distro` as the last known distro name fallback
- `$HOME/.wsl-keepalive/wsl-keepalive.log` as the runtime log

## Requirements

- WSL installed and working
- `powershell.exe` available from inside WSL
- `wsl.exe` available on the Windows side
- A target distro with `sleep` available
- A shell startup flow that loads the relevant rc file if you want to use `enable`, such as `~/.bashrc` for bash or `~/.zshrc` for zsh

## Installation

Run from the project root:

```bash
bash ./scripts/install.sh
```

This installs a standalone copy to `~/.local/bin/wsl-keepalive`

## Distro selection

The script resolves the target distro in this order:

1. `WSL_KEEPALIVE_DISTRO`
2. `WSL_DISTRO_NAME`
3. `$HOME/.wsl-keepalive/distro`

You can also set it explicitly:

```bash
export WSL_KEEPALIVE_DISTRO="your-distro-name"
```

## Usage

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

There is also an internal command used for shell-triggered autostart:

```bash
wsl-keepalive autostart
```

## Commands

### `start`

Starts the keepalive process if it is not already running

Possible output:

```text
started
already running
```

### `stop`

Stops the keepalive process recorded in the PID file and removes local state files

Output:

```text
stopped
```

The current implementation tracks the keepalive process through a PID file, so it no longer relies on broad matching like `pkill -f "sleep infinity"`

### `status`

Shows whether the keepalive process appears to be running and whether autostart is enabled

Example output:

```text
running: yes
autostart: enabled
log: /home/you/.wsl-keepalive/wsl-keepalive.log
```

### `enable`

Enables autostart by:

1. Creating `$HOME/.wsl-keepalive/.enabled`
2. Appending the installed script path to the active shell rc file if it is not already present, for example:

```bash
# WSL-KeepAlive-Trigger
/home/you/.local/bin/wsl-keepalive autostart
```

If no keepalive process is currently running, `enable` also starts it immediately, so you do not need to run `start` separately

### `disable`

Disables autostart by removing the enabled flag file

This does not remove the shell trigger line; use `uninstall` for full cleanup

### `doctor`

Prints environment diagnostics such as:

- whether WSL is detected
- whether `powershell.exe` is actually callable right now
- which rc file is active
- the resolved distro value and persisted fallback
- install state, enabled state, and running state

### `uninstall`

Fully removes the installed command and local state:

- stops the keepalive process
- disables autostart
- removes injected shell trigger blocks from `~/.bashrc` and `~/.zshrc`
- removes `~/.local/bin/wsl-keepalive`
- removes `~/.wsl-keepalive/`

## Autostart behavior

When `enable` has been used, the added shell rc snippet calls:

```bash
wsl-keepalive autostart
```

`autostart` only schedules a background retry worker during shell startup; that worker performs the actual retries and startup, and also uses a lock directory to avoid duplicate concurrent launches

## Limitations

- the lock file is only an auxiliary marker; real state is determined from the PID file and process liveness checks

## License

See `LICENSE`
