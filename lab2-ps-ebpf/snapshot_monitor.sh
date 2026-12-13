#!/usr/bin/env bash
# snapshot_monitor.sh — polling-мониторинг процессов через ps
# Собирает уникальные PID за заданный интервал времени
# Автор: Петров И.С., ИКС-23-2Б (ЛР №2, часть 1)

set -uo pipefail

DURATION="${1:-10}"
declare -A pids_seen
count=0
deadline=$(( SECONDS + DURATION ))

while (( SECONDS < deadline )); do
    # Получаем PID всех пользовательских процессов (исключая kernel threads)
    while IFS= read -r line; do
        pid="${line%% *}"
        pids_seen["$pid"]=1
    done < <(ps -e -o pid=,comm= | grep -v '^\s*$' | awk '{
        # Пропускаем kernel threads (имена в скобках)
        cmd = $2
        if (substr(cmd, 1, 1) != "[") print $1
    }')
    (( count++ ))
    sleep 0.05  # небольшая пауза для снижения нагрузки
done

echo "========================================="
echo "  Результаты polling-мониторинга (ps)"
echo "========================================="
echo "Длительность наблюдения (сек):    $DURATION"
echo "Всего снимков сделано:            $count"
echo "Уникальных PID обнаружено:        ${#pids_seen[@]}"
echo "========================================="
