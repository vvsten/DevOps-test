#!/usr/bin/env bash

PROCESS="test"
LOG="/var/log/monitoring.log"
URL="https://test.com/monitoring/test/api"
PIDFILE="/tmp/${PROCESS}_pid"

# Получаем текущий PID процесса
CURRENT_PID=$(pgrep -x "$PROCESS" | head -n1)

# Проверяем, был ли процесс перезапущен
if [ -n "$CURRENT_PID" ]; then
    # Если процесс запущен
    if [ -f "$PIDFILE" ]; then
        OLD_PID=$(cat "$PIDFILE")
        if [ "$OLD_PID" != "$CURRENT_PID" ]; then
            # PID изменился - процесс был перезапущен
            echo "$(date +"%Y-%m-%d %H:%M:%S") process restarted" >> "$LOG"
        fi
    fi
    # Сохраняем текущий PID
    echo "$CURRENT_PID" > "$PIDFILE"
    
    # Делаем HTTPS запрос
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$URL" 2>/dev/null)
    exit_code=$?
    
    # Проверяем доступность сервера
    if [ $exit_code -ne 0 ] || [ -z "$code" ] || [ "$code" = "000" ] || ! echo "$code" | grep -q "^2"; then
        error_msg="monitoring server unavailable"
        if [ $exit_code -ne 0 ] || [ "$code" = "000" ]; then
            error_msg="$error_msg: connection failed"
        else
            error_msg="$error_msg: HTTP $code"
        fi
        echo "$(date +"%Y-%m-%d %H:%M:%S") $error_msg" >> "$LOG"
    fi
else
    # Процесс не запущен - удаляем PID файл
    rm -f "$PIDFILE"
fi
