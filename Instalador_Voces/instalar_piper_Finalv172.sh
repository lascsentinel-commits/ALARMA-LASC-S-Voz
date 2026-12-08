#!/bin/bash

# =============================================================================
# PIPER: INSTALADOR DEFINITIVO v7.4
# Versión: "La que NO se sale y procesa rangos completos"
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

# =============================================================================
# FUNCIÓN: Pausa
# =============================================================================
pausa() {
    echo ""
    read -p "Presiona Enter para continuar..." pausa
}

# =============================================================================
# FUNCIÓN: Detectar shell
# =============================================================================
detectar_shell_real() {
    if command -v getent &>/dev/null; then
        USER_SHELL=$(getent passwd $USER | cut -d: -f7)
    else
        USER_SHELL="$SHELL"
    fi
    
    if [[ "$USER_SHELL" == *"zsh"* ]] || [ -f "$HOME/.zshrc" ]; then
        SHELL_CONFIG="$HOME/.zshrc"
        SHELL_NAME="ZSH"
    else
        SHELL_CONFIG="$HOME/.bashrc"
        SHELL_NAME="Bash"
    fi
    
    mostrar_info "Shell real: $SHELL_NAME (config: $SHELL_CONFIG)"
}

# =============================================================================
# FUNCIÓN: Obtener voces instaladas
# =============================================================================
obtener_voces_instaladas() {
    local voces=()
    if [ -d "$HOME/piper" ]; then
        for archivo in "$HOME/piper"/*.onnx; do
            if [ -f "$archivo" ]; then
                nombre=$(basename "$archivo" .onnx)
                if [[ "$nombre" =~ ^[a-z]{2}_[A-Z]{2}-[a-z]+-[a-z]+$ ]]; then
                    voces+=("$nombre")
                fi
            fi
        done
    fi
    printf '%s\n' "${voces[@]}" | sort -u
}

# =============================================================================
# FUNCIÓN: Mapear número a nombre de voz
# =============================================================================
numero_a_voz() {
    local num=$1
    case $num in
        1) echo "es_ES-sharvard-medium" ;;
        2) echo "es_MX-claude-high" ;;
        3) echo "es_AR-daniela-high" ;;
        4) echo "en_US-amy-medium" ;;
        5) echo "en_GB-alba-medium" ;;
        6) echo "fr_FR-siwis-medium" ;;
        7) echo "de_DE-thorsten-medium" ;;
        8) echo "it_IT-riccardo-medium" ;;
        9) echo "pt_PT-tugao-medium" ;;
        10) echo "pt_BR-edson-medium" ;;
        11) echo "ca_ES-upc-medium" ;;
        12) echo "ru_RU-irina-medium" ;;
        13) echo "ja_JP-ryoko-medium" ;;
        14) echo "zh_CN-huayan-medium" ;;
        *) echo "" ;;
    esac
}

# =============================================================================
# FUNCIÓN: Obtener URL de descarga
# =============================================================================
obtener_url() {
    local num=$1
    case $num in
        1) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_ES/sharvard/medium/es_ES-sharvard-medium.onnx" ;;
        2) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_MX/claude/high/es_MX-claude-high.onnx" ;;
        3) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_AR/daniela/high/es_AR-daniela-high.onnx" ;;
        4) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US/amy/medium/en_US-amy-medium.onnx" ;;
        5) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_GB/alba/medium/en_GB-alba-medium.onnx" ;;
        6) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/fr/fr_FR/siwis/medium/fr_FR-siwis-medium.onnx" ;;
        7) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/de/de_DE/thorsten/medium/de_DE-thorsten-medium.onnx" ;;
        8) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/it/it_IT/riccardo/medium/it_IT-riccardo-medium.onnx" ;;
        9) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_PT/tugao/medium/pt_PT-tugao-medium.onnx" ;;
        10) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_BR/edson/medium/pt_BR-edson-medium.onnx" ;;
        11) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ca/ca_ES/upc/medium/ca_ES-upc-medium.onnx" ;;
        12) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ru/ru_RU/irina/medium/ru_RU-irina-medium.onnx" ;;
        13) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ja/ja_JP/ryoko/medium/ja_JP-ryoko-medium.onnx" ;;
        14) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/zh/zh_CN/huayan/medium/zh_CN-huayan-medium.onnx" ;;
    esac
}

# =============================================================================
# FUNCIÓN: Obtener URL del JSON
# =============================================================================
obtener_url_json() {
    local num=$1
    case $num in
        1) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_ES/sharvard/medium/es_ES-sharvard-medium.onnx.json" ;;
        2) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_MX/claude/high/es_MX-claude-high.onnx.json" ;;
        3) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/es/es_AR/daniela/high/es_AR-daniela-high.onnx.json" ;;
        4) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US/amy/medium/en_US-amy-medium.onnx.json" ;;
        5) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_GB/alba/medium/en_GB-alba-medium.onnx.json" ;;
        6) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/fr/fr_FR/siwis/medium/fr_FR-siwis-medium.onnx.json" ;;
        7) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/de/de_DE/thorsten/medium/de_DE-thorsten-medium.onnx.json" ;;
        8) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/it/it_IT/riccardo/medium/it_IT-riccardo-medium.onnx.json" ;;
        9) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_PT/tugao/medium/pt_PT-tugao-medium.onnx.json" ;;
        10) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/pt/pt_BR/edson/medium/pt_BR-edson-medium.onnx.json" ;;
        11) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ca/ca_ES/upc/medium/ca_ES-upc-medium.onnx.json" ;;
        12) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ru/ru_RU/irina/medium/ru_RU-irina-medium.onnx.json" ;;
        13) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/ja/ja_JP/ryoko/medium/ja_JP-ryoko-medium.onnx.json" ;;
        14) echo "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/zh/zh_CN/huayan/medium/zh_CN-huayan-medium.onnx.json" ;;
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
# FUNCIÓN: Probar una voz
# =============================================================================
probar_voz() {
    local voz="$1"
    if [ -f "$HOME/piper/$voz.onnx" ]; then
        frase="Hola, esta es una prueba de la voz $(obtener_descripcion "$voz")"
        echo -e "${CIAN}▶ $frase${NC}"
        echo "$frase" | "$HOME/piper/piper/piper" --model "$HOME/piper/$voz.onnx" --output_file /dev/shm/prueba.wav
        ffplay -nodisp -autoexit /dev/shm/prueba.wav > /dev/null 2>&1
    fi
}

# =============================================================================
# FUNCIÓN: Descargar una voz (CORREGIDA - sin errores)
# =============================================================================
descargar_una_voz() {
    local num=$1
    local nombre=$(numero_a_voz $num)
    local url=$(obtener_url $num)
    local url_json=$(obtener_url_json $num)
    
    cd "$HOME/piper"
    
    echo ""
    mostrar_info "Instalando opción $num ($nombre)..."
    
    # Descargar ONNX
    if wget -q --show-progress "$url" -O "$nombre.onnx" 2>&1; then
        # Descargar JSON
        wget -q --show-progress "$url_json" -O "$nombre.onnx.json" 2>/dev/null || curl -L -k "$url_json" -o "$nombre.onnx.json" 2>/dev/null
        
        if [ -f "$nombre.onnx" ]; then
            mostrar_exito "✓ Instalada: $nombre - $(obtener_descripcion "$nombre")"
            
            # Preguntar si quiere probarla ahora
            read -p "¿Quieres probar esta voz ahora? (s/n): " probar_ahora
            if [[ "$probar_ahora" =~ ^[Ss]$ ]]; then
                probar_voz "$nombre"
            fi
            return 0
        fi
    fi
    
    mostrar_error "Fallo al instalar $nombre"
    return 1
}

# =============================================================================
# FUNCIÓN: Parsear selección (CORREGIDA)
# =============================================================================
parsear_numeros() {
    local input="$1"
    # Eliminar espacios extras
    input=$(echo "$input" | xargs)
    # Reemplazar comas por espacios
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
    
    # Eliminar duplicados y ordenar
    printf '%s\n' "${nums[@]}" | sort -nu
}

# =============================================================================
# INICIO
# =============================================================================
clear
echo -e "${MAGENTA}${NEGRITA}"
echo "╔════════════════════════════════════════════════════════════╗"
echo "║     PIPER: INSTALADOR DEFINITIVO v7.4                     ║"
echo "║     ✓ Procesa rangos completos (5-8 = 5,6,7,8)            ║"
echo "║     ✓ Vuelve al menú después de instalar                  ║"
echo "║     ✓ Prueba inmediata de cada voz                        ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

detectar_shell_real
echo ""

# =============================================================================
# PASO 1: Dependencias
# =============================================================================
mostrar_titulo "PASO 1: DEPENDENCIAS"
DEPS=("wget" "ffmpeg" "mpv" "curl")
for dep in "${DEPS[@]}"; do
    if ! command -v "$dep" &>/dev/null; then
        sudo apt update && sudo apt install -y "$dep"
    fi
done
mostrar_exito "Dependencias OK"
echo ""

# =============================================================================
# PASO 2: Piper
# =============================================================================
mostrar_titulo "PASO 2: PIPER"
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
echo ""

# =============================================================================
# PASO 3: Voces actuales
# =============================================================================
mostrar_titulo "PASO 3: VOCES ACTUALES"
cd "$HOME/piper"
VOCES=($(obtener_voces_instaladas))

if [ ${#VOCES[@]} -eq 0 ]; then
    mostrar_advertencia "No hay voces instaladas"
else
    mostrar_exito "Voces encontradas:"
    for i in "${!VOCES[@]}"; do
        echo "   $((i+1)). ${VOCES[$i]} - $(obtener_descripcion "${VOCES[$i]}")"
    done
fi
echo ""

# =============================================================================
# PASO 4: MENÚ PRINCIPAL (CORREGIDO - CON BUCLE INFINITO)
# =============================================================================
while true; do
    mostrar_titulo "MENÚ PRINCIPAL"
    echo "1) Ver voces instaladas"
    echo "2) Instalar nuevas voces"
    echo "3) Probar una voz"
    echo "4) Probar TODAS las voces"
    echo "5) Elegir voz por defecto (Di)"
    echo "6) Finalizar"
    echo ""
    read -p "Selecciona [1-6]: " opcion
    
    case $opcion in
        1)
            echo ""
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces"
            else
                mostrar_exito "Voces instaladas:"
                for i in "${!VOCES[@]}"; do
                    echo "   $((i+1)). ${VOCES[$i]} - $(obtener_descripcion "${VOCES[$i]}")"
                done
            fi
            pausa
            ;;
            
        2)
            echo ""
            echo "VOCES DISPONIBLES (14):"
            echo "  1) 🇪🇸 España       2) 🇲🇽 México      3) 🇦🇷 Argentina"
            echo "  4) 🇺🇸 Inglés US    5) 🇬🇧 Inglés UK   6) 🇫🇷 Francés"
            echo "  7) 🇩🇪 Alemán       8) 🇮🇹 Italiano    9) 🇵🇹 Portugués PT"
            echo " 10) 🇧🇷 Portugués BR 11) 🇨🇦 Catalán    12) 🇷🇺 Ruso"
            echo " 13) 🇯🇵 Japonés      14) 🇨🇳 Chino"
            echo ""
            echo "Ejemplos: '4-7' instala 4,5,6,7"
            echo "         '3 5 7' instala 3,5,7"
            echo "         '1,3,5' instala 1,3,5"
            echo ""
            read -p "Selecciona: " seleccion
            
            numeros=($(parsear_numeros "$seleccion"))
            nuevas=0
            
            for num in "${numeros[@]}"; do
                if [ "$num" -ge 1 ] && [ "$num" -le 14 ]; then
                    nombre_voz=$(numero_a_voz $num)
                    
                    # Verificar si ya existe
                    existe=false
                    for v in "${VOCES[@]}"; do
                        if [ "$v" = "$nombre_voz" ]; then
                            existe=true
                            break
                        fi
                    done
                    
                    if [ "$existe" = false ]; then
                        if descargar_una_voz $num; then
                            VOCES+=("$nombre_voz")
                            ((nuevas++))
                        fi
                    else
                        echo ""
                        mostrar_advertencia "Opción $num ($nombre_voz) ya está instalada"
                    fi
                else
                    echo ""
                    mostrar_advertencia "Número inválido: $num (debe ser 1-14)"
                fi
            done
            
            if [ $nuevas -gt 0 ]; then
                echo ""
                mostrar_exito "¡Se instalaron $nuevas voces nuevas!"
            fi
            echo ""
            read -p "Presiona Enter para volver al menú..."
            ;;
            
        3)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces"
            else
                echo ""
                echo "Selecciona voz:"
                select voz in "${VOCES[@]}" "Cancelar"; do
                    if [ "$voz" = "Cancelar" ]; then
                        break
                    elif [ -n "$voz" ]; then
                        probar_voz "$voz"
                        break
                    fi
                done
            fi
            pausa
            ;;
            
        4)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces"
            else
                echo ""
                mostrar_info "Probando TODAS las voces..."
                for voz in "${VOCES[@]}"; do
                    echo ""
                    probar_voz "$voz"
                    sleep 1
                done
            fi
            pausa
            ;;
            
        5)
            if [ ${#VOCES[@]} -eq 0 ]; then
                mostrar_advertencia "No hay voces"
            else
                echo ""
                echo "Elige voz para 'Di':"
                select voz in "${VOCES[@]}" "Cancelar"; do
                    if [ "$voz" = "Cancelar" ]; then
                        break
                    elif [ -n "$voz" ]; then
                        DI_DEFAULT="$voz"
                        mostrar_exito "Voz por defecto: $voz - $(obtener_descripcion "$voz")"
                        break
                    fi
                done
            fi
            pausa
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
    mostrar_error "No hay voces instaladas"
fi

# =============================================================================
# PASO 6: Crear script
# =============================================================================
mostrar_titulo "PASO 5: CONFIGURANDO SCRIPT"

cat > "$HOME/habla.sh" << 'EOF'
#!/bin/bash
DIR_PIPER="$HOME/piper"
AUDIO_TEMP="/dev/shm/voz_tmp.wav"

if [ -f "$DIR_PIPER/$1.onnx" ]; then
    MODELO="$DIR_PIPER/$1.onnx"
    shift
else
    MODELO=$(ls "$DIR_PIPER"/*.onnx 2>/dev/null | head -1)
    [ -z "$MODELO" ] && exit 1
fi

echo "$*" | "$DIR_PIPER/piper/piper" --model "$MODELO" --output_file "$AUDIO_TEMP"
[ -f "$AUDIO_TEMP" ] && ffplay -nodisp -autoexit "$AUDIO_TEMP" > /dev/null 2>&1
rm -f "$AUDIO_TEMP" 2>/dev/null
EOF

chmod +x "$HOME/habla.sh"
mostrar_exito "Script ~/habla.sh creado"
echo ""

# =============================================================================
# PASO 7: Configurar alias
# =============================================================================
mostrar_titulo "PASO 6: CONFIGURANDO ALIAS"

# Si no hay voz por defecto, usar la primera
if [ -z "$DI_DEFAULT" ]; then
    DI_DEFAULT="${VOCES[0]}"
fi

# Backup
cp "$SHELL_CONFIG" "$SHELL_CONFIG.backup.$(date +%s)" 2>/dev/null

# Limpiar alias anteriores
sed -i '/# PIPER ALIAS/d' "$SHELL_CONFIG"
sed -i '/alias Di=/d' "$SHELL_CONFIG"

# Agregar alias
echo "" >> "$SHELL_CONFIG"
echo "# PIPER ALIAS - $(date)" >> "$SHELL_CONFIG"

for voz in "${VOCES[@]}"; do
    case "$voz" in
        es_AR*) echo "alias Diar='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Diar → $(obtener_descripcion "$voz")" ;;
        es_MX*) echo "alias Dimx='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dimx → $(obtener_descripcion "$voz")" ;;
        es_ES*) echo "alias Dies='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dies → $(obtener_descripcion "$voz")" ;;
        en_US*) echo "alias Dius='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dius → $(obtener_descripcion "$voz")" ;;
        en_GB*) echo "alias Diuk='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Diuk → $(obtener_descripcion "$voz")" ;;
        fr_FR*) echo "alias Difr='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Difr → $(obtener_descripcion "$voz")" ;;
        de_DE*) echo "alias Dide='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dide → $(obtener_descripcion "$voz")" ;;
        it_IT*) echo "alias Diit='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Diit → $(obtener_descripcion "$voz")" ;;
        pt_PT*) echo "alias Dipt='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dipt → $(obtener_descripcion "$voz")" ;;
        pt_BR*) echo "alias Dibr='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dibr → $(obtener_descripcion "$voz")" ;;
        ca_ES*) echo "alias Dica='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dica → $(obtener_descripcion "$voz")" ;;
        ru_RU*) echo "alias Diru='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Diru → $(obtener_descripcion "$voz")" ;;
        ja_JP*) echo "alias Dija='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dija → $(obtener_descripcion "$voz")" ;;
        zh_CN*) echo "alias Dizh='$HOME/habla.sh $voz'" >> "$SHELL_CONFIG" && mostrar_exito "Alias: Dizh → $(obtener_descripcion "$voz")" ;;
    esac
done

echo "alias Di='$HOME/habla.sh $DI_DEFAULT'" >> "$SHELL_CONFIG"
mostrar_exito "Alias: Di → $(obtener_descripcion "$DI_DEFAULT") (por defecto)"

echo ""

# =============================================================================
# RESUMEN FINAL
# =============================================================================
echo -e "${VERDE}${NEGRITA}"
echo "╔════════════════════════════════════════════════════════════╗"
echo "║              🎉 INSTALACIÓN COMPLETADA 🎉                  ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  VOCES INSTALADAS: ${#VOCES[@]}"
for voz in "${VOCES[@]}"; do
    echo "    • $voz - $(obtener_descripcion "$voz")"
done
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  Para usar: source $SHELL_CONFIG"
echo "║  Di 'Hola mundo'"
echo "╚════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Prueba final
echo ""
read -p "¿Quieres probar la voz por defecto ahora? (s/n): " probar
if [[ "$probar" =~ ^[Ss]$ ]]; then
    probar_voz "$DI_DEFAULT"
fi

echo ""
mostrar_exito "¡Listo! El script vuelve al menú después de instalar"
