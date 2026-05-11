# wsl-keepalive

[中文说明](./README-zh-CN.md)

`wsl-keepalive` is a small Bash script that keeps a WSL distribution alive by starting a hidden Windows-side process that runs `sleep infinity` inside the target distro.

This is useful when you want your WSL environment to stay active in the background instead of shutting down shortly after the last Linux process exits.

## How it works

WSL instances usually stop when there are no remaining processes to keep them active.

This script avoids that by:

1. Calling `powershell.exe` from inside WSL.
2. Using PowerShell and WMI to create a hidden Windows process.
3. Launching:

```bash
wsl.exe -d <distro> --exec sleep infinity
```

Because that process is started from the Windows side, it continues to exist independently and keeps the selected WSL distribution running.

The script also uses:

- `/dev/shm/wsl_keepalive_lock` as a lightweight lock marker.
- `$HOME/.wsl-keepalive/.enabled` as the autostart flag.

## Requirements

- WSL installed and working.
- `powershell.exe` available from inside WSL.
- `wsl.exe` available on the Windows side.
- A target distro with `sleep` available.
- A shell startup flow that loads `~/.bashrc` if you want to use `enable`.

## Installation

Place the script somewhere in your `PATH`.

Example:

```bash
mkdir -p ~/.local/bin
cp ./wsl-keepalive ~/.local/bin/wsl-keepalive
chmod +x ~/.local/bin/wsl-keepalive
```

Make sure `~/.local/bin` is in your `PATH`.

## Distro selection

The script uses `WSL_DISTRO_NAME` when available.

If that variable is not set, it falls back to:

```text
Ubuntu-22.04
```

If your distro name is different, run the script from inside that distro so `WSL_DISTRO_NAME` is populated, or edit the fallback value in the script.

## Usage

```bash
wsl-keepalive start
wsl-keepalive stop
wsl-keepalive status
wsl-keepalive enable
wsl-keepalive disable
```

There is also an internal command used for shell-triggered autostart:

```bash
wsl-keepalive autostart
```

## Commands

### `start`

Starts the keepalive process if it is not already running.

Possible output:

```text
started
already running
```

### `stop`

Stops processes matching `sleep infinity` and removes the lock file.

Output:

```text
stopped
```

Note: the current implementation uses `pkill -f "sleep infinity"`. That is simple and effective, but it may also match unrelated `sleep infinity` processes inside the distro.

### `status`

Shows whether the keepalive process appears to be running and whether autostart is enabled.

Example output:

```text
running: yes
autostart: enabled
```

### `enable`

Enables autostart by:

1. Creating `$HOME/.wsl-keepalive/.enabled`.
2. Appending this block to `~/.bashrc` if it is not already present:

```bash
# WSL-KeepAlive-Trigger
~/.local/bin/wsl-keepalive autostart
```

Output:

```text
autostart enabled
```

Important: this assumes the script is installed at `~/.local/bin/wsl-keepalive`.

### `disable`

Disables autostart by removing the enabled flag file.

Output:

```text
autostart disabled
```

Note: this does not remove the previously appended trigger line from `~/.bashrc`; it only disables it through the flag file.

## Autostart behavior

When `enable` has been used, the added `.bashrc` snippet calls:

```bash
wsl-keepalive autostart
```

The `autostart` command only starts the keepalive process when:

- the enabled flag exists, and
- the lock file does not already exist.

Its output is suppressed, so normal shell startup stays quiet.

## Limitations

- `stop` may terminate other processes whose command line matches `sleep infinity`.
- `enable` assumes the script path is `~/.local/bin/wsl-keepalive`.
- `disable` does not clean up the injected `.bashrc` block.
- The lock file is only a marker; process state is still checked separately with `pgrep`.

## License

See `LICENSE`.
