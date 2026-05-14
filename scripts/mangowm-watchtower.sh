#!/bin/bash

LAST_APP=""
PREVIOUS_UNIT=""

echo "Iniciando Watchtower V5 (Limpio y Transparente)..."
echo "------------------------------------------------------"

mmsg -w -c | while read -r monitor prop value; do
    
    if [[ "$prop" == "appid" && -n "$value" && "$value" != "$LAST_APP" ]]; then
        LAST_APP="$value"
        
        # 1. QUITAR CORONA (Solo modificamos CPU, sin parámetros inválidos)
        if [[ -n "$PREVIOUS_UNIT" ]]; then
            systemctl --user set-property "$PREVIOUS_UNIT" CPUWeight=100 --runtime
            sleep 0.1
            VERIFY_OFF=$(systemctl --user show -p CPUWeight "$PREVIOUS_UNIT" | cut -d= -f2)
            echo "[-] Corona quitada a: $PREVIOUS_UNIT -> Kernel dice: $VERIFY_OFF"
            PREVIOUS_UNIT=""
        fi

        # 2. Buscar PID
        TARGET_PID=""
        if [[ "$value" == steam_app_* ]]; then
            GAME_ID="${value#steam_app_}"
            TARGET_PID=$(pgrep -f "AppId=$GAME_ID" | head -n 1)
        elif [[ "$value" == *"brave"* ]]; then
            TARGET_PID=$(pgrep -x "brave" | head -n 1)
        else
            TARGET_PID=$(pgrep -x "$value" | head -n 1)
            [[ -z "$TARGET_PID" ]] && TARGET_PID=$(pgrep -i "$value" | head -n 1)
        fi

        # 3. DAR CORONA 
        if [[ -n "$TARGET_PID" ]]; then
            CGROUP_PATH=$(cat "/proc/$TARGET_PID/cgroup" 2>/dev/null)
            UNIT_NAME=$(echo "$CGROUP_PATH" | awk -F '/' '{print $NF}')

            if [[ -n "$UNIT_NAME" && "$UNIT_NAME" != "session-"* && "$UNIT_NAME" != "init.scope" ]]; then
                # Solo inyectamos CPUWeight=1000
                systemctl --user set-property "$UNIT_NAME" CPUWeight=1000 --runtime
                sleep 0.1
                VERIFY_ON=$(systemctl --user show -p CPUWeight "$UNIT_NAME" | cut -d= -f2)
                echo "[+] VIP asignado a: $value ($UNIT_NAME) -> Kernel dice: $VERIFY_ON"
                PREVIOUS_UNIT="$UNIT_NAME"
            fi
        fi
    fi
done
