#!/bin/bash
# Script de habla de Piper (v178) - Versión Lineal Estable
DIR_PIPER="$HOME/piper"
AUDIO_TEMP="/tmp/lasc_sentinel_reporte.wav"
DEFAULT_VOICE_FILE="$DIR_PIPER/.default_voice"

# === CONFIGURACIÓN DE VELOCIDAD POR DEFECTO ===
VELOCIDAD_DEFAULT="1.65" 
# ===============================================

# Encontrar Piper
if [ -f "$DIR_PIPER/piper/piper" ]; then
    PIPER_CMD="$DIR_PIPER/piper/piper"
elif [ -f "$DIR_PIPER/piper" ]; then
    PIPER_CMD="$DIR_PIPER/piper"
else
    echo "Error: No se encuentra el ejecutable de Piper en ~/piper"
    exit 1
fi

# Determinar modelo de voz
if [ -z "$1" ]; then
    if [ -f "$DEFAULT_VOICE_FILE" ]; then
        VOICE_ARG=$(cat "$DEFAULT_VOICE_FILE")
        MODELO="$DIR_PIPER/$VOICE_ARG"
        TEXTO="$*"
    else
        MODELO=$(ls "$DIR_PIPER"/es_*.onnx "$DIR_PIPER"/*.onnx 2>/dev/null | head -1)
        TEXTO="$*"
    fi
else
    POTENCIAL_VOZ="$1"
    POTENCIAL_VOZ="${POTENCIAL_VOZ%.onnx}"
    
    if [ -f "$DIR_PIPER/$POTENCIAL_VOZ.onnx" ]; then
        MODELO="$DIR_PIPER/$POTENCIAL_VOZ.onnx"
        shift
        TEXTO="$*"
    else
        if [ -f "$DEFAULT_VOICE_FILE" ]; then
            VOICE_ARG=$(cat "$DEFAULT_VOICE_FILE")
            MODELO="$DIR_PIPER/$VOICE_ARG"
        else
            MODELO=$(ls "$DIR_PIPER"/es_*.onnx "$DIR_PIPER"/*.onnx 2>/dev/null | head -1)
        fi
        TEXTO="$*"
    fi
fi

if [ -z "$MODELO" ] || [ ! -f "$MODELO" ]; then
    echo "Error: No se encontró ningún modelo de voz en $DIR_PIPER"
    exit 1
fi

[ -z "$TEXTO" ] && exit 0

# === DETECTAR PARÁMETRO DE VELOCIDAD EN CALIENTE ===
if [[ "$TEXTO" =~ ^([0-9]\.[0-9]+)\ (.*)$ ]]; then
    VELOCIDAD="${BASH_REMATCH[1]}"
    TEXTO="${BASH_REMATCH[2]}"
else
    VELOCIDAD="$VELOCIDAD_DEFAULT"
fi

# === DETECCIÓN DE GUARDADO PERMANENTE (--save) ===
GUARDAR_PERMANENTE=false
if [[ "$TEXTO" =~ ^--save,?\ *(.*)$ ]]; then
    GUARDAR_PERMANENTE=true
    TEXTO="${BASH_REMATCH[1]}"
fi

# === SÍNTESIS DE AUDIO (Espera en la terminal) ===
echo "🎙️  LASC Sentinel procesando voz de Piper... por favor espera."
echo "$TEXTO" | "$PIPER_CMD" --model "$MODELO" --output_file "$AUDIO_TEMP" --length_scale "$VELOCIDAD" > /dev/null 2>&1

# === REPRODUCCIÓN EN PRIMER PLANO ===
if [ -f "$AUDIO_TEMP" ]; then
    if [ "$GUARDAR_PERMANENTE" = true ]; then
        FECHA_KEY=$(date +"%Y%m%d_%H%M%S")
        AUDIO_FINAL="$HOME/piper/guardados/reporte_${FECHA_KEY}.wav"
        
        mkdir -p "$HOME/piper/guardados"
        mv "$AUDIO_TEMP" "$AUDIO_FINAL"
        
        echo -e "\n💾 [LASC Sentinel - Audio Guardado]"
        echo "📂 Ubicación: $AUDIO_FINAL"
        echo "🎵 Archivo:   reporte_${FECHA_KEY}.wav"
        
        # Abre VLC de forma síncrona (bloquea la terminal hasta que lo cierres)
        vlc "$AUDIO_FINAL" > /dev/null 2>&1
    else
        echo -e "\n🔊 [LASC Sentinel - Audio Temporal]"
        echo "📂 Ubicación: $AUDIO_TEMP"
        echo "🎛️  Usa la interfaz de VLC para pausar, retroceder o adelantar."
        echo "⚠️  El archivo se auto-eliminará de inmediato al cerrar la ventana de VLC."
        
        # Abre VLC de forma síncrona
        vlc "$AUDIO_TEMP" > /dev/null 2>&1
        
        # Eliminación garantizada justo al cerrar la ventana
        rm -f "$AUDIO_TEMP"
    fi
fi

exit 0
