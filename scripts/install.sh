#!/usr/bin/env bash

set -euo pipefail

# 安装脚本只做一件事：把当前仓库里的主脚本复制到用户 PATH
SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
SOURCE_SCRIPT="$SCRIPT_DIR/wsl-keepalive"
INSTALL_DIR="$HOME/.local/bin"
INSTALL_PATH="$INSTALL_DIR/wsl-keepalive"

if [ ! -f "$SOURCE_SCRIPT" ]; then
    echo "error: source script not found: $SOURCE_SCRIPT" >&2
    exit 1
fi

mkdir -p "$INSTALL_DIR"
install -m 0755 "$SOURCE_SCRIPT" "$INSTALL_PATH"

echo "installed: $INSTALL_PATH"

case ":${PATH:-}:" in
    *":$INSTALL_DIR:"*) ;;
    *) echo "warning: $INSTALL_DIR is not in PATH" ;;
esac

echo "next: run 'wsl-keepalive enable' to enable autostart"
