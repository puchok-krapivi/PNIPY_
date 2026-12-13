#!/bin/bash
# ftp_backup.sh — скрипт для резервного копирования каталога с отправкой на FTP
# Автор: Петров И.С., ИКС-23-2Б
# Формат вызова:
#   ftp_backup.sh <каталог> <IP/префикс>
#   ftp_backup.sh <каталог> <IP> <маска>
# Переменные окружения: FTP_LOGIN, FTP_PASSWORD

set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# ---------- Константы ----------
readonly TIMEOUT_CONN=3
readonly CURL_TIMEOUT=10

# ---------- Функции ----------

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }
msg()  { echo "[$(timestamp)] INFO:  $*"; }
err()  { echo "[$(timestamp)] ERROR: $*" >&2; }
fail() { err "$@"; exit 1; }

# Проверка валидности IP-адреса
check_ip() {
    local ip="$1"
    local IFS='.'
    read -ra octets <<< "$ip"
    [[ ${#octets[@]} -eq 4 ]] || return 1
    for o in "${octets[@]}"; do
        [[ "$o" =~ ^[0-9]+$ ]] || return 1
        (( o >= 0 && o <= 255 )) || return 1
        # Запрет ведущих нулей (кроме самого 0)
        [[ ${#o} -gt 1 && "${o:0:1}" == "0" ]] && return 1
    done
    return 0
}

# Перевод IP в 32-битное число
ip_to_int() {
    local IFS='.'
    read -ra p <<< "$1"
    printf '%d' $(( (p[0] << 24) + (p[1] << 16) + (p[2] << 8) + p[3] ))
}

# Перевод 32-битного числа в IP
int_to_ip() {
    local n="$1"
    printf '%d.%d.%d.%d' \
        $(( (n >> 24) & 0xFF )) \
        $(( (n >> 16) & 0xFF )) \
        $(( (n >> 8)  & 0xFF )) \
        $(( n & 0xFF ))
}

# Проверка валидности маски подсети
check_mask() {
    local mask_str="$1"
    check_ip "$mask_str" || return 1
    local mask_int
    mask_int=$(ip_to_int "$mask_str")
    # Маска должна быть непрерывной: все 1 идут перед 0
    local inverted=$(( ~mask_int & 0xFFFFFFFF ))
    # Если маска валидна, то inverted + 1 = степень двойки (или inverted = 0 для /32)
    if (( inverted == 0 )); then
        return 0  # /32
    fi
    (( (inverted & (inverted + 1)) == 0 )) || return 1
    return 0
}

# Префикс в маску
prefix_to_mask() {
    local prefix="$1"
    if (( prefix == 0 )); then
        echo 0
    else
        printf '%d' $(( (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF ))
    fi
}

# Маска в префикс (количество единиц)
mask_to_prefix() {
    local mask_int="$1"
    local count=0
    local tmp="$mask_int"
    while (( tmp > 0 )); do
        (( count += tmp & 1 ))
        (( tmp >>= 1 ))
    done
    echo "$count"
}

# Проверка доступности FTP-порта через nc
probe_ftp() {
    local host="$1"
    nc -z -w "$TIMEOUT_CONN" "$host" 21 &>/dev/null
}

# ---------- Основная логика ----------

# Проверка аргументов
if (( $# < 2 || $# > 3 )); then
    err "Неверное количество аргументов"
    echo "Использование: $0 <каталог> <IP/префикс | IP маска>" >&2
    exit 1
fi

TARGET_DIR="$1"

# Проверка каталога
[[ "$TARGET_DIR" == /* ]] || fail "Путь должен быть абсолютным: $TARGET_DIR"
[[ -d "$TARGET_DIR" ]]    || fail "Каталог не существует: $TARGET_DIR"

# Разбор сетевого адреса
if (( $# == 2 )); then
    # Формат IP/prefix
    [[ "$2" == */* ]] || fail "Ожидается формат IP/префикс, получено: $2"
    NET_IP="${2%%/*}"
    NET_PREFIX="${2##*/}"
    check_ip "$NET_IP" || fail "Неверный IP-адрес: $NET_IP"
    [[ "$NET_PREFIX" =~ ^[0-9]+$ ]] || fail "Префикс должен быть числом: $NET_PREFIX"
    (( NET_PREFIX >= 0 && NET_PREFIX <= 32 )) || fail "Префикс вне диапазона 0-32: $NET_PREFIX"
    MASK_INT=$(prefix_to_mask "$NET_PREFIX")
else
    # Формат IP mask
    NET_IP="$2"
    MASK_STR="$3"
    check_ip "$NET_IP"  || fail "Неверный IP-адрес: $NET_IP"
    check_mask "$MASK_STR" || fail "Некорректная маска подсети: $MASK_STR"
    MASK_INT=$(ip_to_int "$MASK_STR")
fi

# Вычисление диапазона
IP_INT=$(ip_to_int "$NET_IP")
NETWORK=$(( IP_INT & MASK_INT ))
BROADCAST=$(( NETWORK | (~MASK_INT & 0xFFFFFFFF) ))

HOST_FIRST=$(( NETWORK + 1 ))
HOST_LAST=$(( BROADCAST - 1 ))

if (( HOST_FIRST > HOST_LAST )); then
    fail "В данной сети нет хостовых адресов для сканирования"
fi

TOTAL_HOSTS=$(( HOST_LAST - HOST_FIRST + 1 ))
PREFIX_DISPLAY=$(mask_to_prefix "$MASK_INT")
msg "Сеть: $(int_to_ip $NETWORK)/$PREFIX_DISPLAY, хостов для проверки: $TOTAL_HOSTS"

# Проверка учётных данных
FTP_LOGIN="${FTP_LOGIN:?Не задана переменная FTP_LOGIN}"
FTP_PASSWORD="${FTP_PASSWORD:?Не задана переменная FTP_PASSWORD}"

# Создание архива
DIR_NAME=$(basename "$TARGET_DIR")
TIMESTAMP=$(date '+%Y-%m-%d_%H%M%S')
ARCHIVE_NAME="${DIR_NAME}_backup_${TIMESTAMP}.tar.gz"
ARCHIVE_PATH="/tmp/${ARCHIVE_NAME}"

msg "Создание архива: $ARCHIVE_PATH"
tar -czf "$ARCHIVE_PATH" -C "$TARGET_DIR" . || fail "Ошибка создания архива"
ARCHIVE_SIZE=$(stat -c%s "$ARCHIVE_PATH" 2>/dev/null || echo "?")
msg "Размер архива: ${ARCHIVE_SIZE} байт"

# Поиск FTP-сервера и загрузка
msg "Поиск FTP-сервера в диапазоне адресов..."
FOUND=0

for (( addr = HOST_FIRST; addr <= HOST_LAST; addr++ )); do
    CURRENT_IP=$(int_to_ip "$addr")
    
    if probe_ftp "$CURRENT_IP"; then
        msg "Обнаружен FTP-сервер: $CURRENT_IP"
        msg "Загрузка архива на $CURRENT_IP..."
        
        if curl -sS --connect-timeout "$CURL_TIMEOUT" \
                -u "${FTP_LOGIN}:${FTP_PASSWORD}" \
                -T "$ARCHIVE_PATH" \
                "ftp://${CURRENT_IP}/" 2>&1; then
            msg "Архив успешно загружен на $CURRENT_IP"
            rm -f "$ARCHIVE_PATH"
            FOUND=1
            break
        else
            err "Загрузка на $CURRENT_IP не удалась, продолжаю поиск..."
        fi
    fi
done

if (( FOUND == 0 )); then
    fail "FTP-сервер не найден в указанной сети. Архив сохранён: $ARCHIVE_PATH"
fi

msg "Резервное копирование завершено успешно"
exit 0
