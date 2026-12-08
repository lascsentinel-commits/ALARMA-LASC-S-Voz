#!/bin/bash

# =============================================================================
# PIPER: INSTALADOR DEFINITIVO CON CONFIGURACIÓN INTERACTIVA
# Versión: 7.0 - "La que te deja elegir TODO"
# =============================================================================
# CARACTERÍSTICAS:
#   ✓ Elige qué voz será el alias 'Di' (por defecto)
#   ✓ Instalación múltiple de voces con selección
#   ✓ Prueba individual o todas las voces
#   ✓ Detección automática del shell (Bash/ZSH)
#   ✓ Verificación y descarga de JSON faltantes
#   ✓ Alias en mayúsculas para evitar conflictos
# =============================================================================

set -e

# Colores
ROJO='\033[0;31m'
VERDE='\033[0;32m'
AMARILLO='\033[1;33m'
AZUL='\033[0;34m'
MAGENTA='\033[0;35m'
CIAN='\033[0;36m'
NEGRITA='\033[1m'
NC='\033[0m'

# =============================================================================
# FUNCIONES DE MENSAJE
# =============================================================================
mostrar_error() { echo -e "${ROJO}${NEGRITA}❌ ERROR: $1${NC}"; exit 1; }
mostrar_exito() { echo -e "${VERDE}${NEGRITA}✅ $1${NC}"; }
mostrar_info() { echo -e "${AZUL}${NEGRITA}ℹ️ $1${NC}"; }
mostrar_advertencia() { echo -e "${AMARILLO}${NEGRITA}⚠️ $1${NC}"; }

mostrar_titulo() {
    echo -e "${CIAN}${NEGRITA}"
    echo "═══════════════════════════════════════════════════════════════"
    echo "   $1"
    echo "═══════════════════════════════════════════════════════════════"
    echo -e "${NC}"
}

mostrar_separador() {
    echo -e "${MAGENTA}───────────────────────────────────────────────────────────────${NC}"
}

# =============================================================================
# FUNCIÓN: Detectar shell REAL del usuario
# =============================================================================
detectar_shell_real() {
    if command -v getent &>/dev/null; then
        USER_SHELL=$(getent passwd $USER | cut -d: -f7)
    else
        USER_SHELL="$SHELL"
    fi
    
    if [[ -z "$USER_SHELL" ]]; then
        PARENT_PROCESS=$(ps -p $PPID -o comm= 2>/dev/null)
        [[ "$PARENT_PROCESS" == *"zsh"* ]] && USER_SHELL="zsh"
        [[ "$PARENT_PROCESS" == *"bash"* ]] && USER_SHELL="bash"
    fi
    
    if [[ "$USER_SHELL" == *"zsh"* ]] || [ -f "$HOME/.zshrc" ]; then
        SHELL_CONFIG="$HOME/.zshrc"
        SHELL_NAME="ZSH"
        SHELL_IS_ZSH=true
    else
        SHELL_CONFIG="$HOME/.bashrc"
        SHELL_NAME="Bash"
        SHELL_IS_ZSH=false
    fi
    
    mostrar_info "Shell real: $SHELL_NAME (config: $SHELL_CONFIG)"
}

# =============================================================================
# FUNCIÓN: Obtener voces instaladas (solo válidas)
# =============================================================================
obtener_voces_instaladas() {
    local voces=()
    if [ -d "$HOME/piper" ]; then
        while IFS= read -r archivo; do
            if [ -f "$archivo" ]; then
                nombre=$(basename "$archivo" .onnx)
                if [[ "$nombre" =~ ^[a-z]{2}_[A-Z]{2}-[a-z]+-[a-z]+$ ]]; then
                    voces+=("$nombre")
                fi
            fi
        done < <(find "$HOME/piper" -maxdepth 1 -name "*.onnx" 2>/dev/null | sort)
    fi
    printf '%s\n' "${voces[@]}" | sort -u
}

# =============================================================================
# FUNCIÓN: Verificar/Descargar JSON faltante
# =============================================================================
verificar_json() {
    local voz="$1"
    local json_file="$HOME/piper/$voz.onnx.json"
    
    if [ ! -f "$json_file" ]; then
        echo -e "${AMARILLO}⚠️  Descargando JSON para $voz...${NC}"
        base=$(echo "$voz" | cut -d'-' -f1)
        nombre=$(echo "$voz" | cut -d'-' -f2)
        calidad=$(echo "$voz" | cut -d'-' -f3)
        pais=$(echo "$base" | cut -d'_' -f2 | tr '[:upper:]' '[:lower:]')
        
        if [[ "$base" =~ ^es_ ]]; then
            url="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_${pais}/${nombre}/${calidad}/${voz}.onnx.json"
        elif [[ "$base" =~ ^en_ ]]; then
            url="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_${pais}/${nombre}/${calidad}/${voz}.onnx.json"
        else
            url="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/${base:0:2}/${base}/${nombre}/${calidad}/${voz}.onnx.json"
        fi
        
        wget -q --show-progress "$url" -O "$json_file" 2>/dev/null || curl -L -k "$url" -o "$json_file" 2>/dev/null
    fi
}

# =============================================================================
# FUNCIÓN: Obtener alias en mayúscula
# =============================================================================
obtener_alias_mayuscula() {
    local codigo=$1
    case "$codigo" in
        es_ES*) echo "Dies" ;;
        es_MX*) echo "Dimx" ;;
        es_AR*) echo "Diar" ;;
        es_CL*) echo "Dicl" ;;
        en_US*) echo "Dius" ;;
        en_GB*) echo "Diuk" ;;
        fr_FR*) echo "Difr" ;;
        de_DE*) echo "Dide" ;;
        it_IT*) echo "Diit" ;;
        pt_PT*) echo "Dipt" ;;
        pt_BR*) echo "Dibr" ;;
        ca_ES*) echo "Dica" ;;
        ru_RU*) echo "Diru" ;;
        ja_JP*) echo "Dija" ;;
        zh_CN*) echo "Dizh" ;;
        *) echo "Di_${codigo:0:4}" ;;
    esac
}

# =============================================================================
# FUNCIÓN: Obtener descripción
# =============================================================================
obtener_descripcion() {
    local codigo=$1
    case "$codigo" in
        es_ES*) echo "Español de España" ;;
        es_MX*) echo "Español de México" ;;
        es_AR*) echo "Español de Argentina" ;;
        es_CL*) echo "Español de Chile (no oficial)" ;;
        en_US*) echo "Inglés Americano" ;;
        en_GB*) echo "Inglés Británico" ;;
        fr_FR*) echo "Francés" ;;
        de_DE*) echo "Alemán" ;;
        it_IT*) echo "Italiano" ;;
        pt_PT*) echo "Portugués PT" ;;
        pt_BR*) echo "Portugués BR" ;;
        ca_ES*) echo "Catalán" ;;
        ru_RU*) echo "Ruso" ;;
        ja_JP*) echo "Japonés" ;;
        zh_CN*) echo "Chino" ;;
        *) echo "Voz: $codigo" ;;
    esac
}

# =============================================================================
# FUNCIÓN: Frase de ejemplo
# =============================================================================
obtener_frase_ejemplo() {
    local codigo=$1
    case "$codigo" in
        es_ES*) echo "Hola, soy la voz española. ¿Qué tal estás?" ;;
        es_MX*) echo "¡Qué onda, wey! Soy la voz mexicana. ¿Cómo estás?" ;;
        es_AR*) echo "Che, boludo, soy la voz argentina. ¿Todo bien?" ;;
        es_CL*) echo "Wena, soy la voz chilena. ¿Cómo estái?" ;;
        en_US*) echo "Hello, I'm the American voice. How are you today?" ;;
        en_GB*) echo "Hello, I'm the British voice. How do you do?" ;;
        fr_FR*) echo "Bonjour, je suis la voix française. Comment allez-vous?" ;;
        de_DE*) echo "Hallo, ich bin die deutsche Stimme. Wie geht es dir?" ;;
        it_IT*) echo "Ciao, sono la voce italiana. Come stai?" ;;
        pt_PT*) echo "Olá, sou a voz portuguesa. Como estás?" ;;
        pt_BR*) echo "Olá, sou a voz brasileira. Como você está?" ;;
        ca_ES*) echo "Hola, sóc la veu catalana. Com estàs?" ;;
        ru_RU*) echo "Привет, я русский голос. Как дела?" ;;
        ja_JP*) echo "こんにちは、私は日本語の声です。お元気ですか？" ;;
        zh_CN*) echo "你好，我是中文声音。你好吗？" ;;
        *) echo "Hola, esta es una prueba de la voz $codigo" ;;
    esac
}

# =============================================================================
# FUNCIÓN: Descargar voz (SIN mensajes extra)
# =============================================================================
descargar_voz() {
    local opcion=$1
    cd "$HOME/piper"
    
    case $opcion in
        1) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_ES/sharvard/medium/es_ES-sharvard-medium.onnx" -O "es_ES-sharvard-medium.onnx" && echo "es_ES-sharvard-medium" ;;
        2) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_MX/claude/high/es_MX-claude-high.onnx" -O "es_MX-claude-high.onnx" && echo "es_MX-claude-high" ;;
        3) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_AR/daniela/high/es_AR-daniela-high.onnx" -O "es_AR-daniela-high.onnx" && echo "es_AR-daniela-high" ;;
        4) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US/amy/medium/en_US-amy-medium.onnx" -O "en_US-amy-medium.onnx" && echo "en_US-amy-medium" ;;
        5) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_GB/alba/medium/en_GB-alba-medium.onnx" -O "en_GB-alba-medium.onnx" && echo "en_GB-alba-medium" ;;
        6) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/fr/fr_FR/siwis/medium/fr_FR-siwis-medium.onnx" -O "fr_FR-siwis-medium.onnx" && echo "fr_FR-siwis-medium" ;;
        7) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/de/de_DE/thorsten/medium/de_DE-thorsten-medium.onnx" -O "de_DE-thorsten-medium.onnx" && echo "de_DE-thorsten-medium" ;;
        8) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/it/it_IT/riccardo/medium/it_IT-riccardo-medium.onnx" -O "it_IT-riccardo-medium.onnx" && echo "it_IT-riccardo-medium" ;;
        9) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_PT/tugao/medium/pt_PT-tugao-medium.onnx" -O "pt_PT-tugao-medium.onnx" && echo "pt_PT-tugao-medium" ;;
        10) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_BR/edson/medium/pt_BR-edson-medium.onnx" -O "pt_BR-edson-medium.onnx" && echo "pt_BR-edson-medium" ;;
        11) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ca/ca_ES/upc/medium/ca_ES-upc-medium.onnx" -O "ca_ES-upc-medium.onnx" && echo "ca_ES-upc-medium" ;;
        12) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ru/ru_RU/irina/medium/ru_RU-irina-medium.onnx" -O "ru_RU-irina-medium.onnx" && echo "ru_RU-irina-medium" ;;
        13) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ja/ja_JP/ryoko/medium/ja_JP-ryoko-medium.onnx" -O "ja_JP-ryoko-medium.onnx" && echo "ja_JP-ryoko-medium" ;;
        14) wget -q --show-progress "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/zh/zh_CN/huayan/medium/zh_CN-huayan-medium.onnx" -O "zh_CN-huayan-medium.onnx" && echo "zh_CN-huayan-medium" ;;
    esac
}

# =============================================================================
# FUNCIÓN: Parsear selección múltiple
# =============================================================================
parsear_numeros() {
    local input="$1"
    input=$(echo "$input" | tr ',' ' ')
    local nums=()
    
    for elem in $input; do
        if [[ "$elem" =~ ^[0-9]+$ ]]; then
            nums+=("$elem")
        elif [[ "$elem" =~ ^([0-9]+)-([0-9]+)$ ]]; then
            for ((i=${BASH_REMATCH[1]}; i<=${BASH_REMATCH[2]}; i++)); do
                nums+=("$i")
            done
        fi
    done
    
    printf '%s\n' "${nums[@]}" | sort -nu
}

# =============================================================================
# FUNCIÓN: Probar una voz específica
# =============================================================================
probar_voz() {
    local voz="$1"
    if [ -f "$HOME/piper/$voz.onnx" ]; then
        frase=$(obtener_frase_ejemplo "$voz")
        echo -e "${CIAN}▶ $frase${NC}"
        echo "$frase" | "$HOME/piper/piper/piper" --model "$HOME/piper/$voz.onnx" --output_file /dev/shm/prueba.wav
        ffplay -nodisp -autoexit /dev/shm/prueba.wav > /dev/null 2>&1
        return 0
    fi
    return 1
}

# =============================================================================
# INICIO
# =============================================================================
clear
echo -e "${MAGENTA}${NEGRITA}"
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     PIPER: INSTALADOR INTERACTIVO DEFINITIVO              ║"
echo "║     ✓ Elige la voz por defecto (Di)                       ║"
echo "║     ✓ Instalación múltiple de voces                       ║"
echo "║     ✓ Prueba individual o todas las voces                 ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

# Detectar shell
detectar_shell_real
mostrar_separador

# =============================================================================
# PASO 1: Dependencias
# =============================================================================
mostrar_titulo "PASO 1: VERIFICANDO DEPENDENCIAS"

DEPS=("wget" "ffmpeg" "mpv" "curl")
FALTAN=()
for dep in "${DEPS[@]}"; do
    ! command -v "$dep" &>/dev/null && FALTAN+=("$dep")
done

if [ ${#FALTAN[@]} -gt 0 ]; then
    mostrar_info "Instalando: ${FALTAN[*]}"
    sudo apt update
    sudo apt install -y "${FALTAN[@]}"
fi
mostrar_exito "Dependencias OK"
mostrar_separador

# =============================================================================
# PASO 2: Piper
# =============================================================================
mostrar_titulo "PASO 2: VERIFICANDO PIPER"

if [ ! -d "$HOME/piper" ] || [ ! -f "$HOME/piper/piper/piper" ]; then
    mostrar_info "Instalando Piper..."
    mkdir -p "$HOME/piper"
    cd "$HOME/piper"
    wget -q --show-progress https://github.com/rhasspy/piper/releases/download/v1.2.0/piper_amd64.tar.gz
    tar -xf piper_amd64.tar.gz
    mostrar_exito "Piper instalado"
else
    mostrar_exito "Piper ya está instalado"
fi
mostrar_separador

# =============================================================================
# PASO 3: Detectar voces existentes
# =============================================================================
mostrar_titulo "PASO 3: DETECTANDO VOCES ACTUALES"

cd "$HOME/piper"
VOCES_EXISTENTES=($(obtener_voces_instaladas))

if [ ${#VOCES_EXISTENTES[@]} -eq 0 ]; then
    mostrar_advertencia "No hay voces instaladas"
else
    mostrar_exito "Voces encontradas:"
    for i in "${!VOCES_EXISTENTES[@]}"; do
        echo "   $((i+1)). ${VOCES_EXISTENTES[$i]} - $(obtener_descripcion "${VOCES_EXISTENTES[$i]}")"
        # Verificar JSON
        verificar_json "${VOCES_EXISTENTES[$i]}"
    done
fi
mostrar_separador

# =============================================================================
# PASO 4: MENÚ PRINCIPAL INTERACTIVO
# =============================================================================
VOCES=("${VOCES_EXISTENTES[@]}")

while true; do
    mostrar_titulo "MENÚ PRINCIPAL"
    echo "1) Ver voces instaladas"
    echo "2) Instalar nuevas voces"
    echo "3) Probar una voz específica"
    echo "4) Probar TODAS las voces"
    echo "5) Elegir voz por defecto (Di)"
    echo "6) Finalizar y configurar"
    echo ""
    read -p "Selecciona una opción [1-6]: " opcion_menu
    
    case $opcion_menu in
        1)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces instaladas"
            else
                echo ""
                mostrar_exito "Voces instaladas:"
                for i in "${!VOCES[@]}"; do
                    echo "   $((i+1)). ${VOCES[$i]} - $(obtener_descripcion "${VOCES[$i]}")"
                done
            fi
            echo ""
            read -p "Presiona Enter para continuar..."
            ;;
            
        2)
            echo ""
            echo "┌─────────────────────────────────────────────────────────────────┐"
            echo "│ VOCES DISPONIBLES PARA INSTALAR:                                │"
            echo "├─────────────────────────────────────────────────────────────────┤"
            echo "│  1) 🇪🇸 España       2) 🇲🇽 México      3) 🇦🇷 Argentina          │"
            echo "│  4) 🇺🇸 Inglés US    5) 🇬🇧 Inglés UK   6) 🇫🇷 Francés            │"
            echo "│  7) 🇩🇪 Alemán       8) 🇮🇹 Italiano    9) 🇵🇹 Portugués PT       │"
            echo "│ 10) 🇧🇷 Portugués BR 11) 🇨🇦 Catalán    12) 🇷🇺 Ruso              │"
            echo "│ 13) 🇯🇵 Japonés      14) 🇨🇳 Chino                               │"
            echo "└─────────────────────────────────────────────────────────────────┘"
            echo ""
            echo "Selecciona (ej: 1 3 5, o 1-5, o 1,3,5):"
            read -p "➤ " seleccion
            
            numeros=($(parsear_numeros "$seleccion"))
            nuevas=0
            
            for num in "${numeros[@]}"; do
                if [ "$num" -ge 1 ] && [ "$num" -le 14 ]; then
                    mostrar_info "Instalando opción $num..."
                    voz_nueva=$(descargar_voz $num)
                    if [ -n "$voz_nueva" ]; then
                        if [[ ! " ${VOCES[@]} " =~ " ${voz_nueva} " ]]; then
                            VOCES+=("$voz_nueva")
                            verificar_json "$voz_nueva"
                            mostrar_exito "✓ Instalada: $voz_nueva"
                            ((nuevas++))
                        else
                            mostrar_advertencia "Ya existía: $voz_nueva"
                        fi
                    fi
                fi
            done
            
            if [ $nuevas -gt 0 ]; then
                mostrar_exito "Se instalaron $nuevas voz/ces nuevas"
            fi
            echo ""
            read -p "Presiona Enter para continuar..."
            ;;
            
        3)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces para probar"
            else
                echo ""
                echo "Selecciona una voz para probar:"
                select voz in "${VOCES[@]}" "Cancelar"; do
                    if [ "$voz" = "Cancelar" ]; then
                        break
                    elif [ -n "$voz" ]; then
                        probar_voz "$voz"
                        break
                    fi
                done
            fi
            echo ""
            read -p "Presiona Enter para continuar..."
            ;;
            
        4)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces para probar"
            else
                echo ""
                mostrar_info "Probando TODAS las voces (${#VOCES[@]})..."
                echo ""
                for voz in "${VOCES[@]}"; do
                    echo -e "${CIAN}► $(obtener_descripcion "$voz"):${NC}"
                    probar_voz "$voz"
                    sleep 1
                    echo ""
                done
            fi
            echo ""
            read -p "Presiona Enter para continuar..."
            ;;
            
        5)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces instaladas. Instala alguna primero."
            else
                echo ""
                echo "Elige qué voz será el alias 'Di' (la que se usa por defecto):"
                select voz_defecto in "${VOCES[@]}" "Cancelar"; do
                    if [ "$voz_defecto" = "Cancelar" ]; then
                        break
                    elif [ -n "$voz_defecto" ]; then
                        DI_DEFAULT="$voz_defecto"
                        mostrar_exito "Voz por defecto seleccionada: $voz_defecto - $(obtener_descripcion "$voz_defecto")"
                        break
                    fi
                done
            fi
            echo ""
            read -p "Presiona Enter para continuar..."
            ;;
            
        6)
            break
            ;;
    esac
done

# =============================================================================
# PASO 5: Verificar voces
# =============================================================================
if [ ${#VOCES[@]} -eq 0 ]; then
    mostrar_error "No hay voces instaladas. El script no puede continuar."
fi
mostrar_separador

# =============================================================================
# PASO 6: Crear script habla.sh
# =============================================================================
mostrar_titulo "PASO 5: CONFIGURANDO SCRIPT"

cat > "$HOME/habla.sh" << 'EOF'
#!/bin/bash
DIR_PIPER="$HOME/piper"
AUDIO_TEMP="/dev/shm/voz_tmp.wav"

[ "$1" = "-h" ] && echo "Uso: $0 [voz] texto" && exit 0

if [ -f "$DIR_PIPER/$1.onnx" ]; then
    MODELO="$DIR_PIPER/$1.onnx"
    shift
else
    MODELO=$(ls "$DIR_PIPER"/*.onnx 2>/dev/null | head -1)
    [ -z "$MODELO" ] && echo "Error: No hay voces" && exit 1
fi

echo "$*" | "$DIR_PIPER/piper/piper" --model "$MODELO" --output_file "$AUDIO_TEMP"
[ -f "$AUDIO_TEMP" ] && ffplay -nodisp -autoexit "$AUDIO_TEMP" > /dev/null 2>&1
rm -f "$AUDIO_TEMP" 2>/dev/null
EOF

chmod +x "$HOME/habla.sh"
mostrar_exito "Script ~/habla.sh actualizado"
mostrar_separador

# =============================================================================
# PASO 7: Configurar alias
# =============================================================================
mostrar_titulo "PASO 6: CONFIGURANDO ALIAS EN $SHELL_NAME"

# Si no se eligió una voz por defecto, usar Argentina o la primera
if [ -z "$DI_DEFAULT" ]; then
    if [[ " ${VOCES[@]} " =~ "es_AR-daniela-high" ]]; then
        DI_DEFAULT="es_AR-daniela-high"
    else
        DI_DEFAULT="${VOCES[0]}"
    fi
    mostrar_info "Usando $DI_DEFAULT como voz por defecto"
fi

# Backup
cp "$SHELL_CONFIG" "$SHELL_CONFIG.backup.$(date +%s)" 2>/dev/null

# Limpiar alias antiguos
sed -i '/# PIPER ALIAS/d' "$SHELL_CONFIG"
for a in Di Diar Dies Dimx Dius Diuk Difr Dide Diit Dipt Dibr Dica Diru Dija Dizh; do
    sed -i "/alias $a=/d" "$SHELL_CONFIG"
done

# Agregar nuevos alias
echo "" >> "$SHELL_CONFIG"
echo "# PIPER ALIAS - $(date)" >> "$SHELL_CONFIG"

# Primero, el alias Di con la voz seleccionada
echo "alias Di='$HOME/habla.sh $DI_DEFAULT'" >> "$SHELL_CONFIG"
mostrar_exito "Alias: Di → $(obtener_descripcion "$DI_DEFAULT") (elegida)"

# Para cada voz, crear su alias específico
declare -A ALIAS_CREADOS
for voz in "${VOCES[@]}"; do
    alias_name=$(obtener_alias_mayuscula "$voz")
    desc=$(obtener_descripcion "$voz")
    
    # Evitar duplicados
    count=1
    while grep -q "alias $alias_name=" "$SHELL_CONFIG"; do
        alias_name="${alias_name}$count"
        ((count++))
    done
    
    echo "alias $alias_name='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG"
    ALIAS_CREADOS["$alias_name"]="$desc"
    mostrar_exito "Alias: $alias_name → $desc"
done

# Para ZSH: evitar corrección
if [ "$SHELL_IS_ZSH" = true ]; then
    echo "CORRECT_IGNORE='Di|Diar|Dies|Dimx|Dius|Diuk|Difr|Dide|Diit|Dipt|Dibr|Dica|Diru|Dija|Dizh'" >> "$SHELL_CONFIG"
fi

mostrar_separador

# =============================================================================
# RESUMEN FINAL
# =============================================================================
echo -e "${VERDE}${NEGRITA}"
echo "╔════════════════════════════════════════════════════════════╗"
echo "║              🎉 INSTALACIÓN COMPLETADA 🎉                  ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  VOCES INSTALADAS: ${#VOCES[@]}"
for voz in "${VOCES[@]}"; do
    printf "║    • %-35s %s║\n" "$voz" "$(obtener_descripcion "$voz")"
done
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  ALIAS CREADOS:"
for alias in $(echo "${!ALIAS_CREADOS[@]}" | tr ' ' '\n' | sort); do
    printf "║    %-8s → %-45s ║\n" "$alias" "${ALIAS_CREADOS[$alias]}"
done
printf "║    %-8s → %-45s ║\n" "Di" "$(obtener_descripcion "$DI_DEFAULT") (por defecto)"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  📌 PARA EMPEZAR:"
echo "║    source $SHELL_CONFIG"
echo "║    Di \"Hola mundo\"        # Voz por defecto (elegida)"
echo "║    Diar \"Che boludo\"      # Voz Argentina"
echo "║    Dimx \"Qué onda wey\"     # Voz México"
echo "║    Dies \"Hola España\"      # Voz España"
echo "║    Dius \"Hello world\"      # Voz USA"
echo "╚════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

# =============================================================================
# PASO 8: Prueba final opcional
# =============================================================================
echo "¿Quieres hacer una prueba final?"
echo "1) Probar la voz por defecto (Di)"
echo "2) Probar todas las voces"
echo "3) No probar"
echo ""
read -p "Selecciona [1-3]: " prueba_final

case $prueba_final in
    1)
        echo ""
        mostrar_info "Probando voz por defecto: $DI_DEFAULT"
        probar_voz "$DI_DEFAULT"
        ;;
    2)
        echo ""
        mostrar_info "Probando TODAS las voces..."
        for voz in "${VOCES[@]}"; do
            echo -e "${CIAN}► $(obtener_descripcion "$voz"):${NC}"
            probar_voz "$voz"
            sleep 1
            echo ""
        done
        ;;
esac

echo ""
mostrar_exito "¡Todo listo! Disfruta tus voces configuradas a tu gusto"
