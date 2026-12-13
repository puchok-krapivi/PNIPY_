#!/usr/bin/env bash
# compare_idle.sh — сравнение ps и bpftrace БЕЗ нагрузки
# Оба инструмента работают одновременно на одном интервале
# Автор: Петров И.С., ИКС-23-2Б (ЛР №2, часть 3 — idle)

set -uo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Требуется root: sudo $0 [длительность_сек]" >&2
    exit 1
fi

SECS="${1:-10}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_DIR="${SCRIPT_DIR}/output_idle"
mkdir -p "$RESULTS_DIR"

# bpftrace-программа: считаем все вызовы execve за время измерения
BPF_PROG="tracepoint:syscalls:sys_enter_execve { @total_execve = count(); } interval:s:${SECS} { exit(); }"

echo ">>> Запуск bpftrace (фон)..."
bpftrace -e "$BPF_PROG" > "${RESULTS_DIR}/bpftrace_raw.txt" 2>&1 &
BPF_PID=$!

# Ожидаем, пока bpftrace прикрепится к tracepoint
retries=0
while (( retries < 200 )); do
    if grep -q 'Attaching' "${RESULTS_DIR}/bpftrace_raw.txt" 2>/dev/null; then
        break
    fi
    sleep 0.05
    (( retries++ ))
done

echo ">>> Запуск polling-мониторинга (ps)..."
bash "${SCRIPT_DIR}/snapshot_monitor.sh" "$SECS" > "${RESULTS_DIR}/ps_result.txt"

# Ожидаем завершения bpftrace
wait "$BPF_PID" 2>/dev/null

echo ""
echo "========== РЕЗУЛЬТАТЫ (IDLE — без нагрузки) =========="
echo ""
echo "--- ps (polling) ---"
cat "${RESULTS_DIR}/ps_result.txt"
echo ""
echo "--- bpftrace (eBPF) ---"
cat "${RESULTS_DIR}/bpftrace_raw.txt"
echo ""
echo "======================================================="
