#!/usr/bin/env bash
# 使用 MangoHud 采集 GL/Vulkan 应用的真实交换链 FPS 与 1% low。
#
# 用法：
#   ./scripts/capture-mangohud.sh <可执行文件> [秒数] [名称]
#
# 说明：
# - MangoHud 在应用自身的 GL/Vulkan 上下文中注入，Wayland 原生可用。
# - 只适用于 GL/Vulkan 应用；纯 CPU 渲染与 WebView 不会产生日志。
# - 日志目录：/tmp/mangohud-<名称>

set -euo pipefail

BIN="${1:?usage: capture-mangohud.sh <binary> [seconds] [name]}"
DURATION="${2:-8}"
NAME="${3:-$(basename "${BIN}")}"
OUT_DIR="/tmp/mangohud-${NAME}"

if ! command -v mangohud >/dev/null 2>&1; then
    echo "mangohud not installed; run: sudo apt install mangohud" >&2
    exit 1
fi
if [[ ! -x "${BIN}" ]]; then
    echo "not executable: ${BIN}" >&2
    exit 1
fi

mkdir -p "${OUT_DIR}"
rm -f "${OUT_DIR:?}"/*

set +e
MANGOHUD=1 \
MANGOHUD_CONFIG="output_folder=${OUT_DIR},autostart_log=1,log_duration=${DURATION},log_interval=100" \
    timeout "$((DURATION + 4))" mangohud "${BIN}" >"/tmp/mangohud-${NAME}.log" 2>&1
set -e

SUMMARY="$(ls "${OUT_DIR}"/*_summary.csv 2>/dev/null | tail -1 || true)"
if [[ -z "${SUMMARY}" ]]; then
    echo "no MangoHud summary; the app may not use GL/Vulkan" >&2
    exit 1
fi
awk -F, 'NR==2 { printf "avg_fps=%s  1%%_low=%s  0.1%%_low=%s  97%%_fps=%s\n", $4, $2, $1, $3 }' "${SUMMARY}"
