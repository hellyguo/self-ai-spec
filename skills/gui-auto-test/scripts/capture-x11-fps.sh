#!/usr/bin/env bash
# 通过 XGetImage 轮询窗口像素哈希，统计窗口内容真正变化的 FPS。
#
# 用法：
#   ./scripts/capture-x11-fps.sh <可执行文件> [秒数] [crop-x crop-y crop-w crop-h]
#
# 说明：
# - 强制 X11 后端，便于 xdotool 定位窗口。
# - 预热 3 秒后开始采集。
# - 这是窗口内容变化率；EGL/WebView 表面可能无法读取，GPU 应用优先用 MangoHud。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${1:?usage: capture-x11-fps.sh <binary> [seconds] [crop-x crop-y crop-w crop-h]}"
DURATION="${2:-5}"
shift 2 2>/dev/null || shift $#

if [[ ! -x "${BIN}" ]]; then
    echo "not executable: ${BIN}" >&2
    exit 1
fi
TOOL="/tmp/xgetimage-fps"
if [[ ! -x "${TOOL}" ]]; then
    gcc -O2 -o "${TOOL}" "${SCRIPT_DIR}/xgetimage-fps.c" -lX11
fi

unset WAYLAND_DISPLAY
export WINIT_UNIX_BACKEND=x11
export GDK_BACKEND=x11
export SLINT_BACKEND=winit

"${BIN}" >"/tmp/capture-x11.log" 2>&1 &
APP_PID=$!
cleanup() { kill "${APP_PID}" 2>/dev/null || true; }
trap cleanup EXIT

WINDOW_ID=""
for _ in $(seq 1 50); do
    WINDOW_ID="$(xdotool search --pid "${APP_PID}" --onlyvisible 2>/dev/null | head -1 || true)"
    [[ -n "${WINDOW_ID}" ]] && break
    sleep 0.2
done
if [[ -z "${WINDOW_ID}" ]]; then
    echo "window not found" >&2
    exit 1
fi

sleep 3
xdotool windowactivate "${WINDOW_ID}" 2>/dev/null || true
xdotool windowmove "${WINDOW_ID}" 100 100 2>/dev/null || true
sleep 1

if [[ $# -ge 4 ]]; then
    "${TOOL}" "${WINDOW_ID}" "${DURATION}" 97 "$1" "$2" "$3" "$4"
else
    "${TOOL}" "${WINDOW_ID}" "${DURATION}"
fi
