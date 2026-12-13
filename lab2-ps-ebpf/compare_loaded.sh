#!/usr/bin/env bash
# compare_loaded.sh — сравнение ps и bpftrace С нагрузкой
# Одновременно: bpftrace + ps + генератор короткоживущих процессов
# Автор: Петров И.С., ИКС-23-2Б (ЛР №2, часть 3 — с нагрузкой)

set -uo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Требуется root: sudo $0 [длительность_сек]" >&2
    exit 1
fi

SECS="${1:-10}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_DIR="${SCRIPT_DIR}/output_loaded"
mkdir -p "$RESULTS_DIR"

# bpftrace-программа
BPF_PROG="tracepoint:syscalls:sys_enter_execve { @total_execve = count(); } interval:s:${SECS} { exit(); }"

echo ">>> Запуск bpftrace (фон)..."
bpftrace -e "$BPF_PROG" > "${RESULTS_DIR}/bpftrace_raw.txt" 2>&1 &
BPF_PID=$!

# Ждём attaching
retries=0
while (( retries < 200 )); do
    if grep -q 'Attaching' "${RESULTS_DIR}/bpftrace_raw.txt" 2>/dev/null; then
        break
    fi
    sleep 0.05
    (( retries++ ))
done

# Запускаем генератор нагрузки
echo ">>> Запуск генератора короткоживущих процессов..."
bash "${SCRIPT_DIR}/process_storm.sh" "$SECS" > "${RESULTS_DIR}/storm_result.txt" &
STORM_PID=$!

# Запускаем polling
echo ">>> Запуск polling-мониторинга (ps)..."
bash "${SCRIPT_DIR}/snapshot_monitor.sh" "$SECS" > "${RESULTS_DIR}/ps_result.txt"

# Ждём все фоновые процессы
wait "$STORM_PID" 2>/dev/null
wait "$BPF_PID" 2>/dev/null

echo ""
echo "========== РЕЗУЛЬТАТЫ (С НАГРУЗКОЙ) =========="
echo ""
echo "--- ps (polling) ---"
cat "${RESULTS_DIR}/ps_result.txt"
echo ""
echo "--- Генератор нагрузки ---"
cat "${RESULTS_DIR}/storm_result.txt"
echo ""
echo "--- bpftrace (eBPF) ---"
cat "${RESULTS_DIR}/bpftrace_raw.txt"
echo ""
echo "================================================"
