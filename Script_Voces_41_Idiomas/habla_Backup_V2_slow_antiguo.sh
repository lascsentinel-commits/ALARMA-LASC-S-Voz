#!/bin/bash
# Script de habla de Piper (v178) - Modificado para velocidad
DIR_PIPER="$HOME/piper"
AUDIO_TEMP="/dev/shm/voz_tmp.wav"
DEFAULT_VOICE_FILE="$DIR_PIPER/.default_voice"

# === NUEVA CONFIGURACIÓN DE VELOCIDAD ===
# 1.0 es normal. Súbelo a 1.2 o 1.25 para que por defecto sea más lento.
VELOCIDAD_DEFAULT="1.65" 
# =======================================

# Encontrar Piper
if [ -f "$DIR_PIPER/piper/piper" ]; then
    PIPER_CMD="$DIR_PIPER/piper/piper"
elif [ -f "$DIR_PIPER/piper" ]; then
    PIPER_CMD="$DIR_PIPER/piper"
else
    echo "Error: No se encuentra el ejecutable de Piper en ~/piper"
    exit 1
fi

# Determinar modelo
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
# Si el texto empieza con un número flotante seguido de espacio (ej: "1.4 hola mundo")
# extraemos ese número como la velocidad para esta ejecución.
if [[ "$TEXTO" =~ ^([0-9]\.[0-9]+)\ (.*)$ ]]; then
    VELOCIDAD="${BASH_REMATCH[1]}"
    TEXTO="${BASH_REMATCH[2]}"
else
    VELOCIDAD="$VELOCIDAD_DEFAULT"
fi

# Invocamos a Piper con el parámetro --length_scale
echo "$TEXTO" | "$PIPER_CMD" --model "$MODELO" --output_file "$AUDIO_TEMP" --length_scale "$VELOCIDAD"

if [ -f "$AUDIO_TEMP" ]; then
    ffplay -nodisp -autoexit "$AUDIO_TEMP" > /dev/null 2>&1
    rm -f "$AUDIO_TEMP"
fi
