#!/bin/bash
# ==============================================================================
# INSTALADOR UNIVERSAL LASC SENTINEL
# Propósito: Alarma Inteligente con Abstracción de Hardware y Gestión Académica
# ==============================================================================

set -e # Salir en caso de error

echo "🚀 Iniciando Instalación Universal LASC Sentinel por Dhamit..."

# 0. Variables Dinámicas
USUARIO_REAL=$USER
HOME_REAL=$HOME
DIR_APP="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
FLAG_FILE="$HOME_REAL/.lasc_sentinel_flag"

echo "👤 Usuario detectado: $USUARIO_REAL"
echo "📂 Directorio Home: $HOME_REAL"

# 1. Check de Dependencias
echo "🔍 Validando dependencias..."
DEPENDENCIAS=("mpv" "aplay" "rtcwake" "python3" "zenity")
for dep in "${DEPENDENCIAS[@]}"; do
    if ! command -v $dep &> /dev/null; then
        echo "❌ Error: $dep no está instalado. Por favor instálalo (sudo apt install $dep)."
        exit 1
    fi
done

# 2. Abstracción de Hardware (Audio Auto-Detect)
echo "🔊 Detectando tarjeta de sonido..."
CARD_ID=$(aplay -l | grep -i "card" | head -n 1 | cut -d " " -f 2 | tr -d ":" || echo "0")
DEVICE_ID=$(aplay -l | grep -i "card" | head -n 1 | cut -d " " -f 7 | tr -d ":" || echo "0")
AUDIO_TARGET="alsa/hw:$CARD_ID,$DEVICE_ID"
echo "✅ Audio detectado en: $AUDIO_TARGET"

# 3. Preparación de Archivos y Permisos
echo "🛠️ Asegurando permisos..."
chmod 755 "$HOME_REAL" # Permite que root entre a buscar audios
touch "$FLAG_FILE"
chmod 644 "$FLAG_FILE"

# 4. Generación de Configuración Base
CONFIG_FILE="$HOME_REAL/.sentinel_config.json"
echo "📝 Generando configuración base en $CONFIG_FILE..."

cat <<EOF > "$CONFIG_FILE"
{
    "default_time": "08:15",
    "repeat_interval_sec": 180,
    "repeat_max_count": 10,
    "default_song": "$HOME_REAL/Música/alarma_despertador.mp3",
    "piper_exe": "$HOME_REAL/piper/piper/piper",
    "piper_model": "$HOME_REAL/piper/es_ES-dani-low.onnx",
    "audio_target": "$AUDIO_TARGET",
    "dias": {
        "1": "Buen día Dhani. Hoy es lunes. Tienes Tecnologías de Virtualización a las 19:01. Aprovecha la mañana para avanzar en LASC Sentinel.",
        "2": "Hola Dhani. Hoy es martes. Toca Ética Profesional a las 19:01. No olvides revisar los requerimientos del portafolio.",
        "3": "Arriba Dhani. Miércoles de Diseño de Soluciones de Infraestructura a las 7 con 1 minuto de la tarde.",
        "4": "Atención. Jueves de Seguridad Informática a las 19:01. Protege los perímetros de la red hoy.",
        "5": "Último esfuerzo de la semana. Hoy cierras con Inglés Técnico a las 19:01.",
        "6": "Día de combate Dhani. Empiezas a las 08:31 con Gestión de Servicios TI, luego Inglés y terminas con Ciberseguridad Ofensiva hasta las 15:50 (Sala B-303). ¡Dale con todo!",
        "7": "Domingo de descanso. Relájate o trabaja en la infraestructura de LASC si te sientes inspirado."
    },
    "misiones_especiales": [
        {
            "fecha": "31-03-2026",
            "hora": "08:15",
            "text": "Dhani, HOY es el Proceso de Portafolio Final a las 20:31 con el docente Argenis Valencia en la sala V205. No puedes fallar.",
            "active": true
        },
        {
            "fecha": "28-04-2026",
            "hora": "08:15",
            "text": "Dhani, hoy es día crítico: Tienes Proceso de Portafolio Final a las 20:31 con el docente Argenis Valencia en la sala V205.",
            "active": true
        },
        {
            "fecha": "26-05-2026",
            "hora": "08:15",
            "text": "Recordatorio Crítico: Portafolio Final hoy a las 20:31, sala V205.",
            "active": true
        },
        {
            "fecha": "23-06-2026",
            "hora": "08:15",
            "text": "Último Proceso de Portafolio Final hoy a las 20:31, sala V205. ¡El último esfuerzo!",
            "active": true
        }
    ]
}
EOF

# 5. Configuración de Systemd
SERVICE_FILE="/tmp/lasc-alarm.service"
BIN_DESTINO="$HOME_REAL/.lasc_sentinel/sentinel_routine"
mkdir -p "$HOME_REAL/.lasc_sentinel"
cp "$DIR_APP/sentinel_routine" "$BIN_DESTINO"
chmod +x "$BIN_DESTINO"

echo "⚙️ Configurando servicio Systemd para el binario compilado..."

cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=LASC Sentinel Universal Alarm Service (Compiled)
After=sound.target network.target multi-user.target

[Service]
Type=simple
User=$USUARIO_REAL
Environment=XDG_RUNTIME_DIR=/run/user/$(id -u $USUARIO_REAL)
Environment=DISPLAY=:0
ExecStartPre=/bin/sleep 25
ExecStart=$BIN_DESTINO
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

sudo mv "$SERVICE_FILE" /etc/systemd/system/lasc-alarm.service
sudo systemctl daemon-reload
sudo systemctl enable lasc-alarm.service

# 6. Crontab para RTCWake
echo "⏰ Configurando Crontab para encendido automático..."
(crontab -l 2>/dev/null | grep -v "rtcwake" ; echo "30 08 * * * sudo /usr/sbin/rtcwake -m no -t \$(date -d 'tomorrow 08:30' +\%s)") | crontab -

echo "✅ INSTALACIÓN COMPLETADA EXITOSAMENTE."
echo "🔔 Sentinel está configurado para ejecutarse al inicio y despertar el equipo."
echo "📝 El modo oscuro premium para XFCE ya está integrado en la lógica de rutina_dhan.py."
