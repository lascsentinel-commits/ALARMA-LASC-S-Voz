#!/bin/bash
# Script de habla de Piper (v178)
DIR_PIPER="$HOME/piper"
AUDIO_TEMP="/dev/shm/voz_tmp.wav"
DEFAULT_VOICE_FILE="$DIR_PIPER/.default_voice"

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
    # No se pasaron argumentos, usar voz por defecto
    if [ -f "$DEFAULT_VOICE_FILE" ]; then
        VOICE_ARG=$(cat "$DEFAULT_VOICE_FILE")
        MODELO="$DIR_PIPER/$VOICE_ARG"
        # El texto es todo lo que sigue, pero en este caso $1 $2... están vacíos o son texto
        TEXTO="$*"
    else
        MODELO=$(ls "$DIR_PIPER"/es_*.onnx "$DIR_PIPER"/*.onnx 2>/dev/null | head -1)
        TEXTO="$*"
    fi
else
    # Se pasó al menos un argumento
    # ¿Es una voz que existe?
    POTENCIAL_VOZ="$1"
    # Quitarle .onnx si lo tiene para normalizar
    POTENCIAL_VOZ="${POTENCIAL_VOZ%.onnx}"
    
    if [ -f "$DIR_PIPER/$POTENCIAL_VOZ.onnx" ]; then
        MODELO="$DIR_PIPER/$POTENCIAL_VOZ.onnx"
        shift
        TEXTO="$*"
    else
        # No es una voz, usar la default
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

echo "$TEXTO" | "$PIPER_CMD" --model "$MODELO" --output_file "$AUDIO_TEMP"
if [ -f "$AUDIO_TEMP" ]; then
    ffplay -nodisp -autoexit "$AUDIO_TEMP" > /dev/null 2>&1
    rm -f "$AUDIO_TEMP"
fi
