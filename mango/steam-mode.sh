#!/bin/bash

# Ruta dinámica de tu GPU en el kernel
DRM_PATH=$(find /sys/kernel/debug/dri/*/DP-2/force -maxdepth 0 -print -quit 2>/dev/null)
STEAM_FLAG="/tmp/boot_to_steam"

# ==========================================
# PURGA NUCLEAR (El mata-fantasmas)
# ==========================================
# 1. Limpiamos el cerebro de systemd de la sesión anterior
systemctl --user unset-environment WAYLAND_DISPLAY DISPLAY XDG_SESSION_TYPE
systemctl --user reset-failed

# 2. Borramos los sockets físicos que MangoWM dejó al crashear
rm -f /run/user/$(id -u)/wayland-* 2>/dev/null
rm -f /run/user/$(id -u)/xwayland-* 2>/dev/null
rm -rf /tmp/.X11-unix/X* 2>/dev/null

# 3. Limpiamos las variables locales de este script
unset WAYLAND_DISPLAY DISPLAY XDG_SESSION_TYPE


if [ -f "$STEAM_FLAG" ]; then
    # ==========================================
    #             MODO STEAMOS
    # ==========================================
    rm -f "$STEAM_FLAG"
    
    # Matamos cualquier Steam zombie en silencio
    killall -TERM steam 2>/dev/null || true
    
    # Apagamos el monitor DP-2 con retraso de 5s en segundo plano.
    # (Le da tiempo a Gamescope de tomar control de la GPU sin asustarse)
    if [ -n "$DRM_PATH" ]; then
        ( sleep 5 && echo off | sudo tee "$DRM_PATH" > /dev/null && sudo udevadm trigger -c change ) &
    fi

    # Iniciar SteamOS puro a través de systemd
    exec gamescope-session-plus steam

else
    # ==========================================
    #             MODO MANGO (Escritorio)
    # ==========================================
    
    # Encender el monitor inmediatamente
    if [ -n "$DRM_PATH" ]; then
        echo on | sudo tee "$DRM_PATH" > /dev/null
        sudo udevadm trigger -c change
    fi
    
    killall -TERM steam 2>/dev/null || true
    
    # Iniciar tu escritorio
    exec mango
fi
