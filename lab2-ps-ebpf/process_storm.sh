#!/usr/bin/env bash
# process_storm.sh — генератор короткоживущих процессов
# Создаёт максимальное количество fork+exec за единицу времени
# Каждый процесс живёт < 1 мс (выполняет /bin/true)
# Автор: Петров И.С., ИКС-23-2Б (ЛР №2)

set -uo pipefail

DURATION="${1:-10}"
counter=0
deadline=$(( SECONDS + DURATION ))

while (( SECONDS < deadline )); do
    /bin/true
    (( counter++ ))
done

echo "========================================="
echo "  Генератор нагрузки"
echo "========================================="
echo "Время работы (сек):               $DURATION"
echo "Создано короткоживущих процессов: $counter"
echo "========================================="
