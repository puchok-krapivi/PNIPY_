#!/bin/bash
# start_exporter.sh — запуск eBPF-экспортёра с проверками
# Автор: Петров И.С., ИКС-23-2Б

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
EXPORTER="${SCRIPT_DIR}/../exporter/kernel_exporter.py"
LOG_FILE="/tmp/kernel_exporter.log"

# Проверки
if [[ $EUID -ne 0 ]]; then
    echo "[!] Требуется root (eBPF требует привилегий CAP_BPF/CAP_SYS_ADMIN)" >&2
    exit 1
fi

if ! python3 -c "from bcc import BPF" 2>/dev/null; then
    echo "[!] Модуль bcc не установлен. Выполните: sudo apt install python3-bpfcc" >&2
    exit 1
fi

if ! python3 -c "from prometheus_client import start_http_server" 2>/dev/null; then
    echo "[!] Модуль prometheus_client не установлен. Выполните: pip3 install prometheus-client" >&2
    exit 1
fi

# Удаляем старый лог (обход fs.protected_regular)
rm -f "$LOG_FILE"

echo "[*] Запуск eBPF-экспортёра..."
nohup python3 "$EXPORTER" > "$LOG_FILE" 2>&1 &
EXPORTER_PID=$!
echo "$EXPORTER_PID" > /tmp/kernel_exporter.pid

# Ожидаем готовности
for i in $(seq 1 20); do
    if curl -sf http://localhost:9436/metrics > /dev/null 2>&1; then
        echo "[+] Экспортёр готов (PID: $EXPORTER_PID)"
        echo "[+] Метрики: http://localhost:9436/metrics"
        exit 0
    fi
    sleep 1
done

echo "[!] Экспортёр не ответил за 20 секунд. Лог:" >&2
cat "$LOG_FILE" >&2
exit 1
