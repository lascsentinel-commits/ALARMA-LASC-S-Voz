#!/bin/bash
# =============================================================================
# PIPER: INSTALADOR COMPLETO CON 41 VOCES Y AYUDA PARA JSON FALTANTE
# Versión: 13.0 - "El v178: Arreglos de alias y default"
# =============================================================================
# Características:
#   - 41 voces de diferentes idiomas
#   - Instalación por rangos (ej. 1-10, 5,7,9)
#   - Persistencia de voz predeterminada corregida
#   - Alias dinámicos con marcadores en el shell config
#   - habla.sh y habla_kali.sh mejorados y sincronizados
#   - Detección robusta del ejecutable de piper
# =============================================================================

set -u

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

# Base de datos de voces (35 idiomas/acentos)
declare -A VOCES
# Formato: VOCES[índice,nombre] = "nombre_del_archivo"
#          VOCES[índice,desc] = "Descripción del idioma"
#          VOCES[índice,band] = "bandera_emoji"

VOCES[1,nombre]="ar_JO-kareem-medium"; VOCES[1,desc]="Árabe (Jordania)"; VOCES[1,band]="🇯🇴"
VOCES[2,nombre]="ca_ES-upc-medium"; VOCES[2,desc]="Catalán"; VOCES[2,band]="🇨🇦"
VOCES[3,nombre]="cs_CZ-jirka-medium"; VOCES[3,desc]="Checo"; VOCES[3,band]="🇨🇿"
VOCES[4,nombre]="cy_GB-gwawr-medium"; VOCES[4,desc]="Galés"; VOCES[4,band]="🏴󠁧󠁢󠁷󠁬󠁳󠁿"
VOCES[5,nombre]="da_DK-talesyntese-medium"; VOCES[5,desc]="Danés"; VOCES[5,band]="🇩🇰"
VOCES[6,nombre]="de_DE-thorsten-medium"; VOCES[6,desc]="Alemán"; VOCES[6,band]="🇩🇪"
VOCES[7,nombre]="el_GR-rapunzelina-medium"; VOCES[7,desc]="Griego"; VOCES[7,band]="🇬🇷"
VOCES[8,nombre]="en_GB-alba-medium"; VOCES[8,desc]="Inglés Británico"; VOCES[8,band]="🇬🇧"
VOCES[9,nombre]="en_US-amy-medium"; VOCES[9,desc]="Inglés Americano"; VOCES[9,band]="🇺🇸"
VOCES[10,nombre]="es_ES-sharvard-medium"; VOCES[10,desc]="Español de España"; VOCES[10,band]="🇪🇸"
VOCES[11,nombre]="es_MX-claude-high"; VOCES[11,desc]="Español de México"; VOCES[11,band]="🇲🇽"
VOCES[12,nombre]="es_AR-daniela-high"; VOCES[12,desc]="Español de Argentina"; VOCES[12,band]="🇦🇷"
VOCES[13,nombre]="fa_IR-rana-medium"; VOCES[13,desc]="Persa"; VOCES[13,band]="🇮🇷"
VOCES[14,nombre]="fi_FI-harri-medium"; VOCES[14,desc]="Finés"; VOCES[14,band]="🇫🇮"
VOCES[15,nombre]="fr_FR-siwis-medium"; VOCES[15,desc]="Francés"; VOCES[15,band]="🇫🇷"
VOCES[16,nombre]="hi_IN-san-medium"; VOCES[16,desc]="Hindi"; VOCES[16,band]="🇮🇳"
VOCES[17,nombre]="hu_HU-anna-medium"; VOCES[17,desc]="Húngaro"; VOCES[17,band]="🇭🇺"
VOCES[18,nombre]="is_IS-ugla-medium"; VOCES[18,desc]="Islandés"; VOCES[18,band]="🇮🇸"
VOCES[19,nombre]="it_IT-riccardo-medium"; VOCES[19,desc]="Italiano"; VOCES[19,band]="🇮🇹"
VOCES[20,nombre]="ka_GE-natia-medium"; VOCES[20,desc]="Georgiano"; VOCES[20,band]="🇬🇪"
VOCES[21,nombre]="kk_KZ-iseke-medium"; VOCES[21,desc]="Kazajo"; VOCES[21,band]="🇰🇿"
VOCES[22,nombre]="lb_LU-marylu-medium"; VOCES[22,desc]="Luxemburgués"; VOCES[22,band]="🇱🇺"
VOCES[23,nombre]="lv_LV-everita-medium"; VOCES[23,desc]="Letón"; VOCES[23,band]="🇱🇻"
VOCES[24,nombre]="ml_IN-akhila-medium"; VOCES[24,desc]="Malayalam"; VOCES[24,band]="🇮🇳"
VOCES[25,nombre]="ne_NP-hemkanta-medium"; VOCES[25,desc]="Nepalí"; VOCES[25,band]="🇳🇵"
VOCES[26,nombre]="nl_NL-mls-medium"; VOCES[26,desc]="Holandés"; VOCES[26,band]="🇳🇱"
VOCES[27,nombre]="no_NO-talesyntese-medium"; VOCES[27,desc]="Noruego"; VOCES[27,band]="🇳🇴"
VOCES[28,nombre]="pl_PL-mls-medium"; VOCES[28,desc]="Polaco"; VOCES[28,band]="🇵🇱"
VOCES[29,nombre]="pt_PT-tugao-medium"; VOCES[29,desc]="Portugués de Portugal"; VOCES[29,band]="🇵🇹"
VOCES[30,nombre]="pt_BR-edson-medium"; VOCES[30,desc]="Portugués de Brasil"; VOCES[30,band]="🇧🇷"
VOCES[31,nombre]="ro_RO-mihai-medium"; VOCES[31,desc]="Rumano"; VOCES[31,band]="🇷🇴"
VOCES[32,nombre]="ru_RU-irina-medium"; VOCES[32,desc]="Ruso"; VOCES[32,band]="🇷🇺"
VOCES[33,nombre]="sk_SK-lili-medium"; VOCES[33,desc]="Eslovaco"; VOCES[33,band]="🇸🇰"
VOCES[34,nombre]="sl_SI-artur-medium"; VOCES[34,desc]="Esloveno"; VOCES[34,band]="🇸🇮"
VOCES[35,nombre]="sr_RS-serbian-medium"; VOCES[35,desc]="Serbio"; VOCES[35,band]="🇷🇸"
VOCES[36,nombre]="sv_SE-talesyntese-medium"; VOCES[36,desc]="Sueco"; VOCES[36,band]="🇸🇪"
VOCES[37,nombre]="sw_CD-femispeaker-medium"; VOCES[37,desc]="Suajili"; VOCES[37,band]="🇨🇩"
VOCES[38,nombre]="tr_TR-dfki-medium"; VOCES[38,desc]="Turco"; VOCES[38,band]="🇹🇷"
VOCES[39,nombre]="uk_UA-ukrainian-medium"; VOCES[39,desc]="Ucraniano"; VOCES[39,band]="🇺🇦"
VOCES[40,nombre]="vi_VT-ngoc-medium"; VOCES[40,desc]="Vietnamita"; VOCES[40,band]="🇻🇳"
VOCES[41,nombre]="zh_CN-huayan-medium"; VOCES[41,desc]="Chino"; VOCES[41,band]="🇨🇳"

# Nota: Puedes agregar más voces si lo deseas, siguiendo el mismo formato.

# URLs de descarga (se generan automáticamente)
declare -A URL_ONNX
declare -A URL_JSON
total_voces=41  # Número total de voces definidas arriba
for i in $(seq 1 $total_voces); do
    nombre=${VOCES[$i,nombre]}
    # Extraer componentes: idioma, código de voz, calidad
    # Ejemplo: ar_JO-kareem-medium
    # Separar por guiones
    IFS='-' read -r codigo nombre_voz calidad <<< "$nombre"
    # El código es como ar_JO, entonces el idioma es ar, el país es JO
    IFS='_' read -r idioma pais <<< "$codigo"
    # Convertir país a minúsculas para la URL (aunque HuggingFace usa mayúsculas en la ruta)
    pais_url=$(echo "$pais" | tr '[:upper:]' '[:lower:]')
    # La URL base: https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/idioma/idioma_pais/nombre_voz/calidad/
    URL_ONNX[$i]="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/${idioma}/${codigo}/${nombre_voz}/${calidad}/${nombre}.onnx"
    URL_JSON[$i]="https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/${idioma}/${codigo}/${nombre_voz}/${calidad}/${nombre}.onnx.json"
done

# Frases de ejemplo (solo para algunos idiomas conocidos, el resto usará una genérica)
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
# Para el resto, se usará un mensaje genérico en inglés

# Alias predefinidos para las voces más comunes (opcional, si no se define, se genera automático)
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
# Para el resto, se generará automáticamente como Di_codigo (ej. ar_JO -> Di_ar_JO)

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
        else
            curl -L -k "$url_js" -o "$nombre.onnx.json" 2>/dev/null && ok "JSON descargado con curl" || warn "No se pudo descargar el JSON. La voz puede no funcionar correctamente sin él."
            # Mostrar instrucciones para descarga manual
            echo -e "${AMARILLO}   Para obtener el JSON manualmente:${NC}"
            echo "   1. Abre https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/"
            echo "   2. Navega a la carpeta: ${idioma}/${codigo}/${nombre_voz}/${calidad}/"
            echo "   3. Descarga el archivo ${nombre}.onnx.json"
            echo "   4. Colócalo en ~/piper/ junto al archivo .onnx"
        fi
        return 0
    else
        warn "Error al descargar $nombre. Posiblemente no exista en el repositorio."
        return 1
    fi
}

probar_una() {
    local nombre="$1"
    local cod="${nombre%%-*}"
    local frase="${FRASE[$cod]:-This is a test of the $cod voice.}"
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
echo "║     PIPER: INSTALADOR COMPLETO (41+ VOCES)                ║"
echo "║     ✓ Versión v178: Arreglos de Alias y Default          ║"
echo "║     ✓ Instalación por rangos                              ║"
echo "║     ✓ Detecta si falta el JSON y da instrucciones         ║"
echo "║     ✓ Persistencia de voz para 'Di'                       ║"
echo "║     ✓ habla_kali.sh corregido                             ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Detectar shells disponibles
SHELL_RCS=()
[ -f "$HOME/.bashrc" ] && SHELL_RCS+=("$HOME/.bashrc")
[ -f "$HOME/.zshrc" ] && SHELL_RCS+=("$HOME/.zshrc")

if [ ${#SHELL_RCS[@]} -eq 0 ]; then
    SHELL_RCS=("$HOME/.bashrc") 
fi
info "Archivos de configuración a actualizar: ${SHELL_RCS[*]}"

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

# Voces instaladas
mapfile -t INSTALADAS < <(obtener_instaladas)
echo ""
if [ ${#INSTALADAS[@]} -gt 0 ]; then
    ok "Voces que ya tienes instaladas:"
    for v in "${INSTALADAS[@]}"; do
        for i in $(seq 1 $total_voces); do
            if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                if tiene_json "$v"; then
                    echo "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                else
                    echo -e "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v) ${AMARILLO}(sin JSON)${NC}"
                fi
                break
            fi
        done
    done
else
    info "No tienes ninguna voz instalada aún."
fi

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
                    for i in $(seq 1 $total_voces); do
                        if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                            if tiene_json "$v"; then
                                echo "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v)"
                            else
                                echo -e "   ${VOCES[$i,band]} ${VOCES[$i,desc]} ($v) ${AMARILLO}(sin JSON)${NC}"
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
            echo "VOCES DISPONIBLES ($total_voces):"
            for i in $(seq 1 $total_voces); do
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
                if [ "$num" -lt 1 ] || [ "$num" -gt $total_voces ]; then
                    echo ""
                    warn "Número $num inválido, se omite."
                    continue
                fi
                nombre=${VOCES[$num,nombre]}
                if [[ " ${INSTALADAS[*]} " =~ " ${nombre} " ]]; then
                    echo ""
                    if tiene_json "$nombre"; then
                        warn "La voz $nombre ya está instalada."
                    else
                        echo -e "${AMARILLO}⚠️ La voz $nombre ya está instalada, pero sin JSON.${NC}"
                        # Repetir instrucciones si ya estaba pero sin JSON
                        echo -e "${AMARILLO}   Para obtener el JSON manualmente:${NC}"
                        echo "   1. Abre https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/"
                        echo "   2. Navega a la carpeta correspondiente (mismo idioma y voz)"
                        echo "   3. Descarga el archivo .onnx.json y colócalo en ~/piper/"
                    fi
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
                for idx in "${!INSTALADAS[@]}"; do
                    v="${INSTALADAS[$idx]}"
                    for i in $(seq 1 $total_voces); do
                        if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                            if tiene_json "$v"; then
                                printf "%d) %s %s (%s)\n" $((idx+1)) "${VOCES[$i,band]}" "${VOCES[$i,desc]}" "$v"
                            else
                                printf "%d) %s %s (%s) %b(sin JSON)%b\n" $((idx+1)) "${VOCES[$i,band]}" "${VOCES[$i,desc]}" "$v" "$AMARILLO" "$NC"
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
                    for i in $(seq 1 $total_voces); do
                        if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                            if tiene_json "$v"; then
                                printf "%d) %s %s (%s)\n" $((idx+1)) "${VOCES[$i,band]}" "${VOCES[$i,desc]}" "$v"
                            else
                                printf "%d) %s %s (%s) %b(sin JSON)%b\n" $((idx+1)) "${VOCES[$i,band]}" "${VOCES[$i,desc]}" "$v" "$AMARILLO" "$NC"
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
                    rm -f "$HOME/piper"/*.onnx "$HOME/piper"/*.onnx.json "$HOME/piper"/.default_voice
                    ok "Archivos de voz y configuración eliminados."
                    INSTALADAS=()
                    DEFAULT_VOZ=""
                    # Limpiar alias usando marcadores en todos los RCs
                    for rc in "${SHELL_RCS[@]}"; do
                        sed -i '/# --- PIPER ALIASES START ---/,/# --- PIPER ALIASES END ---/d' "$rc"
                        sed -i '/# PIPER ALIAS/d' "$rc"
                        sed -i '/alias Di=/d' "$rc"
                        sed -i '/alias Di_/d' "$rc"
                        for a in Diar Dimx Dies Dius Diuk Difr Dide Diit Dipt Dibr Dica Diru Dija Dizh; do
                            sed -i "/alias $a=/d" "$rc"
                        done
                    done
                    ok "Archivos de voz, configuración y alias eliminados."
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
# FINALIZACIÓN
# =============================================================================
if [ ${#INSTALADAS[@]} -eq 0 ]; then
    echo ""
    info "No hay voces instaladas. Saliendo."
    exit 0
fi

# --- CREACIÓN DE SCRIPTS DE HABLA ---
info "Configurando scripts de habla (habla.sh y habla_kali.sh)..."

# Definir el contenido del script una sola vez para evitar repetición
SCRIPT_HABLA_CONTENT='#!/bin/bash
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
fi'

# Escribir ambos scripts
echo "$SCRIPT_HABLA_CONTENT" > "$HOME/habla.sh"
chmod +x "$HOME/habla.sh"
echo "$SCRIPT_HABLA_CONTENT" > "$HOME/habla_kali.sh"
chmod +x "$HOME/habla_kali.sh"

ok "Scripts actualizados correctamente."

# Elegir voz por defecto si no se hizo o si cambió
DEFAULT_VOICE_FILE="$HOME/piper/.default_voice"
if [ ! -f "$DEFAULT_VOICE_FILE" ] && [ -z "$DEFAULT_VOZ" ]; then
    # Intentar con argentina si existe
    if [[ " ${INSTALADAS[*]} " =~ " es_AR-daniela-high " ]]; then
        DEFAULT_VOZ="es_AR-daniela-high"
        info "Usando voz argentina como predeterminada automática."
    else
        echo ""
        info "Selecciona tu voz favorita para el alias 'Di' (voz por defecto):"
        for idx in "${!INSTALADAS[@]}"; do
            v="${INSTALADAS[$idx]}"
            for i in $(seq 1 $total_voces); do
                if [ "${VOCES[$i,nombre]}" = "$v" ]; then
                    printf "%d) %s %s\n" $((idx+1)) "${VOCES[$i,band]}" "${VOCES[$i,desc]}"
                    break
                fi
            done
        done
        read -p "Opción: " opc
        if [ "$opc" -ge 1 ] && [ "$opc" -le "${#INSTALADAS[@]}" ]; then
            DEFAULT_VOZ="${INSTALADAS[$((opc-1))]}"
        else
            DEFAULT_VOZ="${INSTALADAS[0]}"
        fi
    fi
fi

# Guardar persistencia
if [ -n "$DEFAULT_VOZ" ]; then
    # Asegurarse que tenga .onnx
    DEFAULT_VOZ_NAME="${DEFAULT_VOZ%.onnx}.onnx"
    echo "$DEFAULT_VOZ_NAME" > "$DEFAULT_VOICE_FILE"
    ok "Voz predeterminada guardada: $DEFAULT_VOZ_NAME"
fi

# Configurar alias con marcadores en todos los archivos RC detectados
for rc in "${SHELL_RCS[@]}"; do
    cp "$rc" "$rc.backup.$(date +%s)" 2>/dev/null
    # Eliminar bloque antiguo si existe y alias sueltos
    sed -i '/# --- PIPER ALIASES START ---/,/# --- PIPER ALIASES END ---/d' "$rc"
    sed -i '/# PIPER ALIAS/d' "$rc"
    sed -i '/alias Di=/d' "$rc"
    sed -i '/alias Di_/d' "$rc"
    for a in Diar Dimx Dies Dius Diuk Difr Dide Diit Dipt Dibr Dica Diru Dija Dizh; do
        sed -i "/alias $a=/d" "$rc"
    done

    {
        echo "# --- PIPER ALIASES START ---"
        echo "# Generado por Piper Installer v178 - $(date)"
        # Generar alias para las 41 voces (instaladas o no)
        for i in $(seq 1 $total_voces); do
            v="${VOCES[$i,nombre]}"
            cod="${v%%-*}"  # ej. es_AR
            if [ -n "${ALIAS_POR_CODIGO[$cod]-}" ]; then
                alias_name="${ALIAS_POR_CODIGO[$cod]}"
            else
                alias_name="Di_${cod//_/}"
            fi
            echo "alias $alias_name='$HOME/habla.sh $v'"
        done
        echo "alias Di='$HOME/habla.sh'"
        echo "# --- PIPER ALIASES END ---"
    } >> "$rc"
done

ok "Se han configurado los 41 alias exitosamente en: ${SHELL_RCS[*]}"

# Tabla resumen
echo ""
echo -e "${VERDE}${NEGRITA}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${VERDE}${NEGRITA}   TABLA DE ALIAS DISPONIBLES (${total_voces} VOCES)${NC}"
echo -e "${VERDE}${NEGRITA}═══════════════════════════════════════════════════════════════${NC}"
printf "%-4s %-15s %-35s %s\n" "No." "Alias" "País/Idioma" "Estado"
echo "--------------------------------------------------------------------"
for i in $(seq 1 $total_voces); do
    nombre="${VOCES[$i,nombre]}"
    desc="${VOCES[$i,desc]}"
    band="${VOCES[$i,band]}"
    cod="${nombre%%-*}"
    if [ -n "${ALIAS_POR_CODIGO[$cod]-}" ]; then
        alias="${ALIAS_POR_CODIGO[$cod]}"
    else
        alias="Di_${cod//_/}"
    fi
    if [[ " ${INSTALADAS[*]} " =~ " ${nombre} " ]]; then
        if tiene_json "$nombre"; then
            estado="${VERDE}Instalada${NC}"
        else
            estado="${AMARILLO}Sin JSON${NC}"
        fi
    else
        estado="${ROJO}No instalada${NC}"
    fi
    printf "%-4s %-15s %s %-31s %b\n" "$i" "$alias" "$band" "$desc" "$estado"
done
echo "--------------------------------------------------------------------"

# Voz por defecto con detalles
def_band=""
def_desc=""
def_json=""
for i in $(seq 1 $total_voces); do
    if [ "${VOCES[$i,nombre]}" = "$DEFAULT_VOZ" ]; then
        def_band="${VOCES[$i,band]}"
        def_desc="${VOCES[$i,desc]}"
        if tiene_json "$DEFAULT_VOZ"; then
            def_json=""
        else
            def_json=" ${AMARILLO}(sin JSON)${NC}"
        fi
        break
    fi
done
echo -e "${CIAN}Voz por defecto (Di):${NC} $def_band $def_desc$def_json"

# Mensaje final
echo ""
echo -e "${VERDE}${NEGRITA}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${VERDE}${NEGRITA}║              🎉 INSTALACIÓN COMPLETADA 🎉                  ║${NC}"
echo -e "${VERDE}${NEGRITA}╠════════════════════════════════════════════════════════════╣${NC}"
echo -e "${VERDE}${NEGRITA}║  Para usar las voces, recarga tu terminal:               ║${NC}"
echo -e "${VERDE}${NEGRITA}║    source ~/.bashrc   o   source ~/.zshrc                 ║${NC}"
echo -e "${VERDE}${NEGRITA}║                                                           ║${NC}"
echo -e "${VERDE}${NEGRITA}║  Luego prueba con(then test with):                        ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Di \"hello\"                                             ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Diar \"che boludo\" (si instalaste argentina)           ║${NC}"
echo -e "${VERDE}${NEGRITA}║    Dimx \"qué onda\" (si instalaste méxico)                ║${NC}"
echo -e "${VERDE}${NEGRITA}║    ... y los alias de la tabla...                          ║${NC}"
echo -e "${VERDE}${NEGRITA}╚════════════════════════════════════════════════════════════╝${NC}"

# Prueba final
echo ""
read -p "¿Quieres probar la voz por defecto ahora? (s/n): " probar
if [[ "$probar" =~ ^[Ss]$ ]]; then
    probar_una "$DEFAULT_VOZ"
fi

ok "¡Todo listo! Disfruta tus voces."
