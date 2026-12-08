#!/bin/bash
# =============================================================================
# PIPER: INSTALADOR DEFINITIVO CON DETECCIÓN DE JSON FALTANTE
# Versión: 9.0 - "La que avisa si falta el .json"
# =============================================================================
# Características:
#   - Instalación por rangos completos (ej: 1-14)
#   - Detecta si falta el archivo .json y lo indica en la tabla
#   - Muestra bandera, país y nombre de archivo en todas las listas
#   - Al final indica el archivo de configuración correcto (bashrc o zshrc)
#   - El ejecutable de Piper se busca automáticamente para evitar errores
#   - Ejemplo de uso: Di "hola" (con comillas)
# =============================================================================

set -u  # Detectar variables no definidas, pero sin salir por error

# Colores
ROJO='\033[0;31m'
VERDE='\033[0;32m'
AMARILLO='\033[1;33m'
AZUL='\033[0;34m'
CIAN='\033[0;36m'
MAGENTA='\033[0;35m'
NEGRITA='\033[1m'
NC='\033[0m'

error() { echo -e "${ROJO}❌ $1${NC}"; exit 1; }
info() { echo -e "${AZUL}ℹ️ $1${NC}"; }
ok() { echo -e "${VERDE}✅ $1${NC}"; }
warn() { echo -e "${AMARILLO}⚠️ $1${NC}"; }

# Base de datos de voces (14 disponibles)
declare -A VOCES
VOCES[1,nombre]="es_ES-sharvard-medium"; VOCES[1,desc]="Español de España";       VOCES[1,band]="🇪🇸"
VOCES[2,nombre]="es_MX-claude-high";    VOCES[2,desc]="Español de México";         VOCES[2,band]="🇲🇽"
VOCES[3,nombre]="es_AR-daniela-high";   VOCES[3,desc]="Español de Argentina";      VOCES[3,band]="🇦🇷"
VOCES[4,nombre]="en_US-amy-medium";     VOCES[4,desc]="Inglés Americano";          VOCES[4,band]="🇺🇸"
VOCES[5,nombre]="en_GB-alba-medium";    VOCES[5,desc]="Inglés Británico";          VOCES[5,band]="🇬🇧"
VOCES[6,nombre]="fr_FR-siwis-medium";   VOCES[6,desc]="Francés";                   VOCES[6,band]="🇫🇷"
VOCES[7,nombre]="de_DE-thorsten-medium";VOCES[7,desc]="Alemán";                    VOCES[7,band]="🇩🇪"
VOCES[8,nombre]="it_IT-riccardo-medium";VOCES[8,desc]="Italiano";                  VOCES[8,band]="🇮🇹"
VOCES[9,nombre]="pt_PT-tugao-medium";   VOCES[9,desc]="Portugués de Portugal";     VOCES[9,band]="🇵🇹"
VOCES[10,nombre]="pt_BR-edson-medium";  VOCES[10,desc]="Portugués de Brasil";      VOCES[10,band]="🇧🇷"
VOCES[11,nombre]="ca_ES-upc-medium";    VOCES[11,desc]="Catalán";                  VOCES[11,band]="🇨🇦"
VOCES[12,nombre]="ru_RU-irina-medium";  VOCES[12,desc]="Ruso";                     VOCES[12,band]="🇷🇺"
VOCES[13,nombre]="ja_JP-ryoko-medium";  VOCES[13,desc]="Japonés";                  VOCES[13,band]="🇯🇵"
VOCES[14,nombre]="zh_CN-huayan-medium"; VOCES[14,desc]="Chino";                    VOCES[14,band]="🇨🇳"

# URLs de descarga
declare -A URL_ONNX
declare -A URL_JSON
for i in {1..14}; do
    case $i in
        1) base="es/es_ES/sharvard/medium/es_ES-sharvard-medium" ;;
        2) base="es/es_MX/claude/high/es_MX-claude-high" ;;
        3) base="es/es_AR/daniela/high/es_AR-daniela-high" ;;
        4) base="en/en_US/amy/medium/en_US-amy-medium" ;;
        5) base="en/en_GB/alba/medium/en_GB-alba-medium" ;;
        6) base="fr/fr_FR/siwis/medium/fr_FR-siwis-medium" ;;
        7) base="de/de_DE/thorsten/medium/de_DE-thorsten-medium" ;;
        8) base="it/it_IT/riccardo/medium/it_IT-riccardo-medium" ;;
        9) base="pt/pt_PT/tugao/medium/pt_PT-tugao-medium" ;;
        10) base="pt/pt_BR/edson/medium/pt_BR-edson-medium" ;;
        11) base="ca/ca_ES/upc/medium/ca_ES-upc-medium" ;;
        12) base="ru/ru_RU/irina/medium/ru_RU-irina-medium" ;;
        13) base="ja/ja_JP/ryoko/medium/ja_JP-ryoko-medium" ;;
        14) base="zh/zh_CN/huayan/medium/zh_CN-huayan-medium" ;;
    esac
    URL_ONNX[$i]="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/${base}.onnx"
    URL_JSON[$i]="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/${base}.onnx.json"
done

# Frases de ejemplo
declare -A FRASE
FRASE[es_ES]="Hola, soy la voz española. ¿Qué tal estás?"
FRASE[es_MX]="¡Qué onda, wey! Soy la voz mexicana. ¿Cómo estás?"
FRASE[es_AR]="Che, boludo, soy la voz argentina. ¿Todo bien?"
FRASE[en_US]="Hello, I'm the American voice. How are you today?"
FRASE[en_GB]="Hello, I'm the British voice. How do you do?"
FRASE[fr_FR]="Bonjour, je suis la voix française. Comment allez-vous ?"
FRASE[de_DE]="Hallo, ich bin die deutsche Stimme. Wie geht es dir?"
FRASE[it_IT]="Ciao, sono la voce italiana. Come stai?"
FRASE[pt_PT]="Olá, sou a voz portuguesa. Como estás?"
FRASE[pt_BR]="Olá, sou a voz brasileira. Como você está?"
FRASE[ca_ES]="Hola, sóc la veu catalana. Com estàs?"
FRASE[ru_RU]="Привет, я русский голос. Как дела?"
FRASE[ja_JP]="こんにちは、私は日本語の声です。お元気ですか？"
FRASE[zh_CN]="你好，我是中文声音。你好吗？"

# Alias predefinidos
declare -A ALIAS_POR_CODIGO
ALIAS_POR_CODIGO[es_ES]="Dies"
ALIAS_POR_CODIGO[es_MX]="Dimx"
ALIAS_POR_CODIGO[es_AR]="Diar"
ALIAS_POR_CODIGO[en_US]="Dius"
ALIAS_POR_CODIGO[en_GB]="Diuk"
ALIAS_POR_CODIGO[fr_FR]="Difr"
ALIAS_POR_CODIGO[de_DE]="Dide"
ALIAS_POR_CODIGO[it_IT]="Diit"
ALIAS_POR_CODIGO[pt_PT]="Dipt"
ALIAS_POR_CODIGO[pt_BR]="Dibr"
ALIAS_POR_CODIGO[ca_ES]="Dica"
ALIAS_POR_CODIGO[ru_RU]="Diru"
ALIAS_POR_CODIGO[ja_JP]="Dija"
ALIAS_POR_CODIGO[zh_CN]="Dizh"

# =============================================================================
# FUNCIONES AUXILIARES
# =============================================================================
parsear_rango() {
    local input="$1"
    input=$(echo "$input" | tr ',' ' ')
    local nums=()
    for token in $input; do
        if [[ "$token" =~ ^[0-9]+$ ]]; then
            nums+=("$token")
        elif [[ "$token" =~ ^([0-9]+)-([0-9]+)$ ]]; then
            for ((i=${BASH_REMATCH[1]}; i<=${BASH_REMATCH[2]}; i++)); do
                nums+=("$i")
            done
        fi
    done
    printf '%s\n' "${nums[@]}" | sort -nu
}

obtener_instaladas() {
    local inst=()
    if [ -d "$HOME/piper" ]; then
        for f in "$HOME/piper"/*.onnx; do
            [ -f "$f" ] || continue
            nombre=$(basename "$f" .onnx)
            inst+=("$nombre")
        done
    fi
    printf '%s\n' "${inst[@]}"
}

# Nueva función: verifica si una voz tiene su archivo .json
tiene_json() {
    local nombre="$1"
    [ -f "$HOME/piper/$nombre.onnx.json" ] && return 0 || return 1
}

instalar_una() {
    local num=$1
    local nombre=${VOCES[$num,nombre]}
    local desc="${VOCES[$num,band]} ${VOCES[$num,desc]}"
    local url_on=${URL_ONNX[$num]}
    local url_js=${URL_JSON[$num]}

    echo ""
    info "Instalando $num: $desc ($nombre)..."

    cd "$HOME/piper" 2>/dev/null || mkdir -p "$HOME/piper" && cd "$HOME/piper"

    if wget -q --show-progress "$url_on" -O "$nombre.onnx"; then
        ok "ONNX descargado: $nombre"
        # Intentar descargar JSON
        if wget -q --show-progress "$url_js" -O "$nombre.onnx.json" 2>/dev/null; then
            ok "JSON descargado"
            return 0
        else
            curl -L -k "$url_js" -o "$nombre.onnx.json" 2>/dev/null && ok "JSON descargado con curl" || warn "No se pudo descargar el JSON. La voz puede no funcionar correctamente sin él."
            # Aunque falle el JSON, la voz se considera instalada (pero se marcará como "Sin JSON" en la tabla)
            return 0
        fi
    else
        warn "Error al descargar $nombre. Posiblemente no exista en el repositorio."
        return 1
    fi
}

probar_una() {
    local nombre="$1"
    local cod="${nombre%%-*}"
    local frase="${FRASE[$cod]:-Hola, esta es una prueba de la voz $nombre}"
    echo -e "${CIAN}▶ $frase${NC}"
    # Buscar ejecutable de Piper
    if [ -f "$HOME/piper/piper/piper" ]; then
        PIPER_CMD="$HOME/piper/piper/piper"
    elif [ -f "$HOME/piper/piper" ]; then
        PIPER_CMD="$HOME/piper/piper"
    else
        error "No se encuentra el ejecutable de Piper en $HOME/piper"
    fi
    echo "$frase" | "$PIPER_CMD" --model "$HOME/piper/$nombre.onnx" --output_file /dev/shm/prueba.wav
    ffplay -nodisp -autoexit /dev/shm/prueba.wav > /dev/null 2>&1
}

# =============================================================================
# INICIO
# =============================================================================
clear
echo -e "${MAGENTA}${NEGRITA}"
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     PIPER: INSTALADOR DEFINITIVO                          ║"
echo "║     ✓ Instalación por rangos completos                    ║"
echo "║     ✓ Detecta si falta el archivo .json                   ║"
echo "║     ✓ Muestra bandera, país y nombre de archivo           ║"
echo "║     ✓ Voz por defecto seleccionable                       ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Detectar shell (para el mensaje final)
if [ -n "${ZSH_VERSION-}" ]; then
    SHELL_RC="$HOME/.zshrc"
    SHELL_NAME="zsh"
elif [ -n "${BASH_VERSION-}" ]; then
    SHELL_RC="$HOME/.bashrc"
    SHELL_NAME="bash"
else
    # Si no se detecta, preguntar al usuario o asumir bash
    SHELL_RC="$HOME/.bashrc"
    SHELL_NAME="bash"
fi
info "Archivo de configuración detectado: $SHELL_RC"

# Dependencias
info "Verificando dependencias..."
DEPS=("wget" "ffmpeg" "mpv" "curl")
for dep in "${DEPS[@]}"; do
    if ! command -v "$dep" &>/dev/null; then
        sudo apt update && sudo apt install -y "$dep"
    fi
done
ok "Dependencias listas"

# Piper
if [ ! -d "$HOME/piper" ] || [ ! -f "$HOME/piper/piper/piper" ] && [ ! -f "$HOME/piper/piper" ]; then
    info "Instalando Piper..."
    mkdir -p "$HOME/piper"
    cd "$HOME/piper"
    wget -q --show-progress https://github.com/rhasspy/piper/releases/download/v1.2.0/piper_amd64.tar.gz
    tar -xf piper_amd64.tar.gz
    # La extracción puede crear una carpeta 'piper' dentro, o extraer directamente. Aseguramos.
    if [ -d "piper" ] && [ -f "piper/piper" ]; then
        ok "Piper instalado (en carpeta piper/)"
    elif [ -f "piper" ]; then
        ok "Piper instalado (directamente en ~/piper/)"
    else
        error "No se pudo instalar Piper correctamente."
    fi
else
    ok "Piper ya está instalado"
fi

# Voces instaladas (mostrar con bandera y nombre)
mapfile -t INSTALADAS < <(obtener_instaladas)
echo ""
if [ ${#INSTALADAS[@]} -gt 0 ]; then
    ok "Voces que ya tienes instaladas:"
    for v in "${INSTALADAS[@]}"; do
        for i in {1..14}; do
            if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                echo "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                break
            fi
        done
    done
else
    info "No tienes ninguna voz instalada aún."
fi

# Variable para la voz por defecto
DEFAULT_VOZ=""

# =============================================================================
# MENÚ PRINCIPAL
# =============================================================================
while true; do
    echo ""
    echo -e "${CIAN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${CIAN}   MENÚ PRINCIPAL${NC}"
    echo -e "${CIAN}═══════════════════════════════════════════════════════════════${NC}"
    echo "1) Ver voces instaladas"
    echo "2) Instalar nuevas voces"
    echo "3) Probar una voz"
    echo "4) Probar TODAS las voces"
    echo "5) Elegir voz por defecto (Di)"
    echo "6) Eliminar TODAS las voces"
    echo "7) Finalizar"
    echo ""
    read -p "Selecciona [1-7]: " opcion

    case $opcion in
        1)
            if [ ${#INSTALADAS[@]} -eq 0 ]; then
                warn "No hay voces instaladas"
            else
                ok "Voces instaladas:"
                for v in "${INSTALADAS[@]}"; do
                    for i in {1..14}; do
                        if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                            if tiene_json "$v"; then
                                echo "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                            else
                                echo "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v) ${AMARILLO}(sin JSON)${NC}"
                            fi
                            break
                        fi
                    done
                done
            fi
            read -p "Presiona Enter para continuar..."
            ;;
        2)
            echo ""
            echo "VOCES DISPONIBLES (14):"
            for i in {1..14}; do
                printf "  %2d) %s %-25s" "$i" "${VOCES[$i,band]}" "${VOCES[$i,desc]}"
                if [ $((i%2)) -eq 0 ]; then echo ""; fi
            done
            echo ""
            echo ""
            echo "Ejemplos: '4-7' instala 4,5,6,7"
            echo "         '3 5 7' instala 3,5,7"
            echo "         '1,3,5' instala 1,3,5"
            echo ""
            read -p "Selecciona: " seleccion

            numeros=($(parsear_rango "$seleccion"))
            echo -e "${CIAN}Números a instalar: ${numeros[*]}${NC}"

            nuevas=0
            for num in "${numeros[@]}"; do
                if [ "$num" -lt 1 ] || [ "$num" -gt 14 ]; then
                    echo ""
                    warn "Número $num inválido, se omite."
                    continue
                fi
                nombre=${VOCES[$num,nombre]}
                if [[ " ${INSTALADAS[*]} " =~ " ${nombre} " ]]; then
                    echo ""
                    warn "La voz $nombre ya está instalada."
                    continue
                fi
                if instalar_una "$num"; then
                    INSTALADAS+=("$nombre")
                    ((nuevas++))
                    read -p "¿Quieres probarla ahora? (s/n): " probar_ahora
                    if [[ "$probar_ahora" =~ ^[Ss]$ ]]; then
                        probar_una "$nombre"
                    fi
                fi
                echo ""
            done

            if [ $nuevas -gt 0 ]; then
                ok "Se instalaron $nuevas voces nuevas"
                INSTALADAS=($(printf '%s\n' "${INSTALADAS[@]}" | sort -u))
            fi
            read -p "Presiona Enter para volver al menú..."
            ;;
        3)
            if [ ${#INSTALADAS[@]} -eq 0 ]; then
                warn "No hay voces instaladas"
            else
                echo ""
                echo "Selecciona una voz:"
                # Mostrar lista numerada con bandera, país y archivo, y si falta JSON
                for idx in "${!INSTALADAS[@]}"; do
                    v="${INSTALADAS[$idx]}"
                    for i in {1..14}; do
                        if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                            if tiene_json "$v"; then
                                echo "$((idx+1))) ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                            else
                                echo "$((idx+1))) ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v) ${AMARILLO}(sin JSON)${NC}"
                            fi
                            break
                        fi
                    done
                done
                echo "$(( ${#INSTALADAS[@]} + 1 ))) Cancelar"
                read -p "Opción: " opc
                if [ "$opc" -ge 1 ] && [ "$opc" -le "${#INSTALADAS[@]}" ]; then
                    probar_una "${INSTALADAS[$((opc-1))]}"
                fi
            fi
            read -p "Presiona Enter para continuar..."
            ;;
        4)
            if [ ${#INSTALADAS[@]} -eq 0 ]; then
                warn "No hay voces"
            else
                echo ""
                for v in "${INSTALADAS[@]}"; do
                    probar_una "$v"
                    sleep 1
                done
            fi
            read -p "Presiona Enter para continuar..."
            ;;
        5)
            if [ ${#INSTALADAS[@]} -eq 0 ]; then
                warn "No hay voces"
            else
                echo ""
                echo "Elige voz para 'Di':"
                for idx in "${!INSTALADAS[@]}"; do
                    v="${INSTALADAS[$idx]}"
                    for i in {1..14}; do
                        if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                            if tiene_json "$v"; then
                                echo "$((idx+1))) ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                            else
                                echo "$((idx+1))) ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v) ${AMARILLO}(sin JSON)${NC}"
                            fi
                            break
                        fi
                    done
                done
                echo "$(( ${#INSTALADAS[@]} + 1 ))) Cancelar"
                read -p "Opción: " opc
                if [ "$opc" -ge 1 ] && [ "$opc" -le "${#INSTALADAS[@]}" ]; then
                    DEFAULT_VOZ="${INSTALADAS[$((opc-1))]}"
                    ok "Voz por defecto establecida: $DEFAULT_VOZ"
                fi
            fi
            read -p "Presiona Enter para continuar..."
            ;;
        6)
            echo ""
            warn "VAS A ELIMINAR TODAS LAS VOCES INSTALADAS"
            read -p "¿Estás seguro? (escribe 'si' para confirmar): " conf
            if [ "$conf" = "si" ]; then
                if [ -d "$HOME/piper" ]; then
                    rm -f "$HOME/piper"/*.onnx "$HOME/piper"/*.onnx.json
                    ok "Archivos de voz eliminados."
                    INSTALADAS=()
                    DEFAULT_VOZ=""
                    # Limpiar alias del archivo de configuración
                    sed -i '/# PIPER ALIAS/d' "$SHELL_RC"
                    sed -i '/alias Di=/d' "$SHELL_RC"
                    for a in Diar Dimx Dies Dius Diuk Difr Dide Diit Dipt Dibr Dica Diru Dija Dizh; do
                        sed -i "/alias $a=/d" "$SHELL_RC"
                    done
                    ok "Alias eliminados."
                fi
            else
                info "Cancelado."
            fi
            read -p "Presiona Enter para continuar..."
            ;;
        7)
            break
            ;;
        *)
            warn "Opción no válida"
            read -p "Presiona Enter..."
            ;;
    esac
done

# =============================================================================
# FINALIZACIÓN: CONFIGURAR ALIAS Y MOSTRAR TABLA
# =============================================================================
if [ ${#INSTALADAS[@]} -eq 0 ]; then
    echo ""
    info "No hay voces instaladas. Saliendo."
    exit 0
fi

# Crear script habla.sh con búsqueda inteligente del ejecutable de Piper
if [ ! -f "$HOME/habla.sh" ]; then
    cat > "$HOME/habla.sh" << 'EOF'
#!/bin/bash
# Script para usar Piper con las voces instaladas
# Busca automáticamente el ejecutable de Piper

DIR_PIPER="$HOME/piper"
AUDIO_TEMP="/dev/shm/voz_tmp.wav"

# Encontrar el ejecutable de Piper
if [ -f "$DIR_PIPER/piper/piper" ]; then
    PIPER_CMD="$DIR_PIPER/piper/piper"
elif [ -f "$DIR_PIPER/piper" ]; then
    PIPER_CMD="$DIR_PIPER/piper"
else
    echo "Error: No se encuentra el ejecutable de Piper en $DIR_PIPER"
    exit 1
fi

if [ -f "$DIR_PIPER/$1.onnx" ]; then
    MODELO="$DIR_PIPER/$1.onnx"
    shift
else
    MODELO=$(ls "$DIR_PIPER"/*.onnx 2>/dev/null | head -1)
    [ -z "$MODELO" ] && echo "No hay voces" && exit 1
fi

echo "$*" | "$PIPER_CMD" --model "$MODELO" --output_file "$AUDIO_TEMP"
[ -f "$AUDIO_TEMP" ] && ffplay -nodisp -autoexit "$AUDIO_TEMP" > /dev/null 2>&1
rm -f "$AUDIO_TEMP" 2>/dev/null
EOF
    chmod +x "$HOME/habla.sh"
fi

# Establecer voz por defecto si no se eligió
if [ -z "$DEFAULT_VOZ" ]; then
    if [[ " ${INSTALADAS[*]} " =~ " es_AR-daniela-high " ]]; then
        DEFAULT_VOZ="es_AR-daniela-high"
        info "Usando voz argentina como predeterminada (recomendada)."
    else
        echo ""
        info "No has elegido una voz por defecto. Selecciona una de las instaladas:"
        for idx in "${!INSTALADAS[@]}"; do
            v="${INSTALADAS[$idx]}"
            for i in {1..14}; do
                if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                    echo "$((idx+1))) ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                    break
                fi
            done
        done
        read -p "Opción: " opc
        if [ "$opc" -ge 1 ] && [ "$opc" -le "${#INSTALADAS[@]}" ]; then
            DEFAULT_VOZ="${INSTALADAS[$((opc-1))]}"
        else
            DEFAULT_VOZ="${INSTALADAS[0]}"
            info "Opción inválida, usando la primera: $DEFAULT_VOZ"
        fi
    fi
fi

# Configurar alias
cp "$SHELL_RC" "$SHELL_RC.backup.$(date +%s)" 2>/dev/null
sed -i '/# PIPER ALIAS/d' "$SHELL_RC"
sed -i '/alias Di=/d' "$SHELL_RC"
for a in Diar Dimx Dies Dius Diuk Difr Dide Diit Dipt Dibr Dica Diru Dija Dizh; do
    sed -i "/alias $a=/d" "$SHELL_RC"
done

echo "" >> "$SHELL_RC"
echo "# PIPER ALIAS - $(date)" >> "$SHELL_RC"

for v in "${INSTALADAS[@]}"; do
    cod="${v%%-*}"
    alias_name="${ALIAS_POR_CODIGO[$cod]:-Di_${cod}}"
    echo "alias $alias_name='$HOME/habla.sh $v'" >> "$SHELL_RC"
done
echo "alias Di='$HOME/habla.sh $DEFAULT_VOZ'" >> "$SHELL_RC"

ok "Alias configurados en $SHELL_RC"

# Mostrar tabla resumen
echo ""
echo -e "${VERDE}${NEGRITA}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${VERDE}${NEGRITA}   TABLA DE ALIAS DISPONIBLES (14 VOCES)${NC}"
echo -e "${VERDE}${NEGRITA}═══════════════════════════════════════════════════════════════${NC}"
printf "%-4s %-12s %-30s %s\n" "No." "Alias" "País/Idioma" "Estado"
echo "---------------------------------------------------------------"
for i in {1..14}; do
    nombre="${VOCES[$i,nombre]}"
    desc="${VOCES[$i,desc]}"
    band="${VOCES[$i,band]}"
    cod="${nombre%%-*}"
    alias="${ALIAS_POR_CODIGO[$cod]}"
    if [[ " ${INSTALADAS[*]} " =~ " ${nombre} " ]]; then
        if tiene_json "$nombre"; then
            estado="${VERDE}Instalada${NC}"
        else
            estado="${AMARILLO}Sin JSON${NC}"
        fi
    else
        estado="${ROJO}No instalada${NC}"
    fi
    printf "%-4s %-12s %s %-26s %b\n" "$i" "$alias" "$band" "$desc" "$estado"
done
echo "---------------------------------------------------------------"

# Buscar datos de la voz por defecto
def_band=""
def_desc=""
for i in {1..14}; do
    if [ "${VOCES[$i,nombre]}" = "$DEFAULT_VOZ" ]; then
        def_band="${VOCES[$i,band]}"
        def_desc="${VOCES[$i,desc]}"
        break
    fi
done
echo -e "${CIAN}Voz por defecto (Di):${NC} $def_band $def_desc ($DEFAULT_VOZ)"

# Mensaje final claro
echo ""
echo -e "${VERDE}${NEGRITA}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${VERDE}${NEGRITA}║              🎉 INSTALACIÓN COMPLETADA 🎉                  ║${NC}"
echo -e "${VERDE}${NEGRITA}╠════════════════════════════════════════════════════════════╣${NC}"
echo -e "${VERDE}${NEGRITA}║  Para usar las voces, recarga tu configuración:           ║${NC}"
echo -e "${VERDE}${NEGRITA}║    source $SHELL_RC                                        ║${NC}"
echo -e "${VERDE}${NEGRITA}║                                                           ║${NC}"
echo -e "${VERDE}${NEGRITA}║  Luego prueba con:                                         ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Di \"hola\"                                             ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Diar \"che boludo\"                                     ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Dimx \"qué onda\"                                       ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Dies \"hola\"                                           ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Dius \"hello\"                                          ║${NC}"
echo -e "${VERDE}${NEGRITA}╚════════════════════════════════════════════════════════════╝${NC}"

# Prueba final opcional
echo ""
read -p "¿Quieres probar la voz por defecto ahora? (s/n): " probar
if [[ "$probar" =~ ^[Ss]$ ]]; then
    probar_una "$DEFAULT_VOZ"
fi

ok "¡Todo listo! Disfruta tus voces."
