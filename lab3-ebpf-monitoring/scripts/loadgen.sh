#!/bin/bash
# loadgen.sh — генератор нагрузки для демонстрации дашборда
# Создаёт форки, дисковый I/O, сетевой трафик
# Автор: Петров И.С., ИКС-23-2Б

set -uo pipefail

DURATION="${1:-60}"
echo "[*] Генерация нагрузки на ${DURATION} секунд..."

deadline=$(( SECONDS + DURATION ))

while (( SECONDS < deadline )); do
    # Форки процессов
    for i in $(seq 1 30); do
        /bin/true &
    done
    wait

    # Дисковый ввод-вывод
    dd if=/dev/zero of=/tmp/loadtest_file bs=1M count=4 oflag=dsync 2>/dev/null
    dd if=/tmp/loadtest_file of=/dev/null bs=1M 2>/dev/null
    rm -f /tmp/loadtest_file

    # Сетевая активность
    curl -sf http://localhost:9090/-/healthy > /dev/null 2>&1 || true

    sleep 1
done

echo "[+] Нагрузка завершена"
