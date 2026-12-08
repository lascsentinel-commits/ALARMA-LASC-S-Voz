import os
import json
import subprocess
import logging
import readline
import glob
import sys
import time
from datetime import datetime, timedelta
import uuid
import hashlib

def get_hwid():
    mac = uuid.getnode()
    return hashlib.sha256(f"Sentinel_Lic_{mac}".encode()).hexdigest()

def check_license(config):
    saved_key = config.get("license_key", "")
    hwid = get_hwid()
    if saved_key != hwid:
        print("\n" + "="*50)
        print("  ❌ ERROR DE LICENCIA DE SENTINEL")
        print("  Este software no está autorizado o registrado")
        print("  para ejecutarse en este equipo físico.")
        print(f"  > Su HWID: {hwid}")
        print("="*50 + "\n")
        if not saved_key:
            reg = input("¿Desea registrar este equipo AHORA como el oficial? (S/n): ").strip().upper()
            if reg in ("S", "SI", ""):
                config["license_key"] = hwid
                save_config(config)
                return
        sys.exit(1)

# Determinar base_dir (especialmente para Nuitka Onefile)
if "__compiled__" in globals():
    # Si es Nuitka onefile, os.path.abspath(__file__) apunta a /tmp/
    # Usamos sys.argv[0] para obtener la ruta real del ejecutable
    BASE_DIR = os.path.dirname(os.path.abspath(sys.argv[0]))
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))

# Configuración de Logging
LOG_FILE = os.path.join(BASE_DIR, "sentinel.log")
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(LOG_FILE, encoding='utf-8'),
        logging.StreamHandler()
    ]
)

CONFIG_FILE = os.path.expanduser("~/.sentinel_config.json")

# Autocompletado de rutas
def path_completer(text, state):
    """Completa rutas de archivos al presionar Tab."""
    line = readline.get_line_buffer().split()
    return [x for x in glob.glob(text + '*')][state]

readline.set_completer_delims(' \t\n;')
readline.parse_and_bind("tab: complete")
readline.set_completer(path_completer)

def load_config():
    default_music = os.path.join(os.path.expanduser("~"), "Música", "Black-betty-ram-jam.mp3")
    if os.path.exists(CONFIG_FILE):
        with open(CONFIG_FILE, "r", encoding="utf-8") as f:
            return json.load(f)
    return {
        "default_time": "07:02",
        "default_song": default_music,
        "piper_exe": "",
        "piper_model": "",
        "dias": {
            "1": "Buen día Dhani. Hoy es lunes. Tienes Tecnologías de Virtualización a las 19:01.",
            "2": "Hola Dhani. Hoy es martes. Toca Ética Profesional a las 19:01.",
            "3": "Arriba. Hoy es miércoles. Diseño de Soluciones de Infraestructura a las 7 de la tarde.",
            "4": "Atención. Jueves de Seguridad Informática a las 19:01.",
            "5": "Último esfuerzo, hoy cerramos con Inglés Técnico.",
            "6": "Día de combate, terminas con Ciberseguridad Ofensiva.",
            "7": "Domingo de descanso."
        },
        "misiones_especiales": [], # Lista de diccionarios {fecha: "DD-MM-YYYY", hora: "HH:MM", song: "", text: ""}
        "active_system": False
    }

def save_config(config):
    with open(CONFIG_FILE, "w", encoding="utf-8") as f:
        json.dump(config, f, indent=4)
    logging.info("Configuración guardada en %s", CONFIG_FILE)
    # Sincronizar el despertador físico cada vez que se guarda
    sync_rtc_wake(config)

def check_file_exists(path, description):
    if os.path.exists(path):
        logging.info("[OK] %s encontrado en: %s", description, path)
        return True
    else:
        logging.warning("[ERROR] %s NO encontrado en: %s", description, path)
        return False

def test_alarm_now():
    """Prueba la alarma inmediatamente."""
    logging.info("Iniciando prueba de alarma inmediata...")
    print("\n--- PRUEBA DE ALARMA ---")
    print("Ejecutando rutina de sonido y voz ahora mismo...")
    
    bin_path = os.path.join(BASE_DIR, "rutina_dhan")
    py_path = os.path.join(BASE_DIR, "rutina_dhan.py")
    
    try:
        dur = input("Duración de la canción en segundos [Enter para 2s (rápido), '0' para saltar]: ").strip()
        if not dur: dur = "2"
        
        logging.info("Ejecutando rutina en modo prueba (Duración: %ss)...", dur)
        if os.path.exists(bin_path):
            subprocess.run([bin_path, "--test", "--duration", dur])
        else:
            subprocess.run(["python3", py_path, "--test", "--duration", dur])
    except Exception as e:
        logging.error("Error en la prueba: %s", e)
    
    input("\nPresione Enter para volver al menú...")

def test_quick_voice():
    """Prueba rápida: solo reproduce la voz de recordatorio, luego espera 10s y repite UNA vez."""
    logging.info("Iniciando prueba rápida de voz (quick-test)...")
    print("\n--- PRUEBA RÁPIDA DE VOZ ---")
    print("Se reproducirá SOLO la voz de recordatorio.")
    print("Luego esperará 10 segundos y sonará UNA vez más.")
    print("(Esto simula el comportamiento cuando no inicias sesión)")
    print()
    
    bin_path = os.path.join(BASE_DIR, "rutina_dhan")
    py_path = os.path.join(BASE_DIR, "rutina_dhan.py")
    
    try:
        if os.path.exists(bin_path):
            subprocess.run([bin_path, "--quick-test", "--voice-only"])
        else:
            subprocess.run(["python3", py_path, "--quick-test", "--voice-only"])
    except Exception as e:
        logging.error("Error en la prueba rápida: %s", e)
    
    input("\nPresione Enter para volver al menú...")

def format_seconds(sec):
    """Formatea segundos en texto legible."""
    if sec < 60:
        return f"{sec}s"
    elif sec < 3600:
        m = sec / 60
        return f"{m:.0f}min" if m == int(m) else f"{m:.1f}min"
    else:
        h = sec / 3600
        return f"{h:.1f}h"

def ask_repeat_config(target_dict, default_interval=None, default_max=None, default_text=None):
    """Pregunta al usuario la configuración de repetición y la guarda en target_dict.
    target_dict puede ser config global o una misión específica."""
    curr_sec = target_dict.get("repeat_interval_sec", default_interval or 180)
    curr_max = target_dict.get("repeat_max_count", default_max or 20)
    curr_text = target_dict.get("repeat_reminder_text", 
        default_text or "Atención. Aún no has iniciado sesión. Por favor, ingresa tu contraseña.")
    
    print(f"\n--- CONFIGURACIÓN DE REPETICIÓN (sin login) ---")
    print(f"  Actual: cada {curr_sec}s ({format_seconds(curr_sec)}), máx {curr_max} veces")
    print(f"  Mensaje: {curr_text}")
    print()
    
    # Intervalo en segundos
    print(f"Intervalo entre repeticiones en SEGUNDOS (actual: {curr_sec}s = {format_seconds(curr_sec)})")
    print("Sugerencias: 10, 30, 60, 120, 180, 300")
    try:
        nuevo = input(f"Nuevo valor en segundos (Enter para mantener {curr_sec}s): ").strip()
        if nuevo:
            val = int(nuevo)
            if val >= 5:
                target_dict["repeat_interval_sec"] = val
                print(f"✅ Intervalo: {val}s ({format_seconds(val)})")
            else:
                print("❌ Mínimo 5 segundos")
    except ValueError:
        print("❌ Valor inválido, se mantiene el actual")
    
    # Máximo de repeticiones
    try:
        nuevo = input(f"Máximo de repeticiones (actual: {curr_max}, Enter para mantener): ").strip()
        if nuevo:
            val = int(nuevo)
            if val >= 1:
                target_dict["repeat_max_count"] = val
                print(f"✅ Máximo: {val} repeticiones")
            else:
                print("❌ Mínimo 1")
    except ValueError:
        print("❌ Valor inválido, se mantiene el actual")
    
    # Mensaje de recordatorio
    nuevo = input(f"Mensaje de recordatorio (Enter para mantener actual): ").strip()
    if nuevo:
        target_dict["repeat_reminder_text"] = nuevo
        print("✅ Mensaje actualizado")
    
    # Mostrar resumen
    final_sec = target_dict.get("repeat_interval_sec", curr_sec)
    final_max = target_dict.get("repeat_max_count", curr_max)
    total_sec = final_sec * final_max
    print(f"\n📊 Resumen: cada {final_sec}s × {final_max} reps = {format_seconds(total_sec)} total")

def configure_repeat_interval(config):
    """Configura la repetición GLOBAL (en segundos) si no se inicia sesión."""
    os.system("clear")
    current_sec = config.get("repeat_interval_sec", 180)
    current_max = config.get("repeat_max_count", 20)
    current_text = config.get("repeat_reminder_text", 
        "Atención. Aún no has iniciado sesión. Por favor, ingresa tu contraseña.")
    
    total_sec = current_sec * current_max
    
    print("========================================")
    print("  ⏱️  REPETICIÓN GLOBAL (sin login)     ")
    print("  (Aplica a alarmas sin config propia)  ")
    print("========================================")
    print(f"\n  Intervalo actual: {current_sec} segundos ({format_seconds(current_sec)})")
    print(f"  Máximo de repeticiones: {current_max}")
    print(f"  Tiempo total máximo: {format_seconds(total_sec)}")
    print(f"  Mensaje de recordatorio: {current_text}")
    print()
    print("1. ⏱️  Cambiar Todo (intervalo, repeticiones, mensaje)")
    print("2. 🧪 Prueba Rápida (10 seg, solo voz)")
    print("0. 🔙 Volver")
    
    opc = input("\nSeleccione: ").strip()
    
    if opc == "1":
        ask_repeat_config(config)
        save_config(config)
    elif opc == "2":
        test_quick_voice()
        return
    
    time.sleep(1)

def find_piper_and_models():
    """Busca piper y modelos en rutas comunes y los devuelve."""
    home = os.path.expanduser("~")
    search_dirs = [
        os.path.join(home, "piper"),
        os.path.join(home, "piper", "piper"),
        os.path.join(home, "Documentos"),
        os.getcwd()
    ]
    
    found_piper = ""
    found_model = ""
    
    # 1. Buscar ejecutable piper
    for d in search_dirs:
        if not os.path.exists(d): continue
        for root, dirs, files in os.walk(d):
            if "piper" in files:
                p = os.path.join(root, "piper")
                if os.access(p, os.X_OK):
                    found_piper = p
                    break
        if found_piper: break

    # 2. Buscar modelos .onnx (priorizar es_AR, luego es_ES)
    all_models = []
    for d in search_dirs:
        if not os.path.exists(d): continue
        all_models.extend(glob.glob(os.path.join(d, "**", "*.onnx"), recursive=True))
    
    # Intentar leer el default del instalador de voces v178
    default_voice_v178 = os.path.join(home, "piper", ".default_voice")
    if os.path.exists(default_voice_v178):
        with open(default_voice_v178, "r") as f:
            v_name = f.read().strip()
            # Buscar este archivo en los modelos encontrados
            for m in all_models:
                if v_name in m:
                    found_model = m
                    break

    if not found_model and all_models:
        # Priorizar es_AR (Argentina)
        ar_models = [m for m in all_models if "es_AR" in m]
        if ar_models:
            found_model = ar_models[0]
        else:
            # Luego es_ES
            es_models = [m for m in all_models if "es_ES" in m]
            if es_models:
                found_model = es_models[0]
            else:
                found_model = all_models[0]
            
    return found_piper, found_model

def generate_voice(texto, piper_exe, piper_model, output_wav):
    if not os.path.exists(piper_exe) or not os.path.exists(piper_model):
        logging.error("Piper o el modelo no están configurados correctamente.")
        return False
    
    logging.info("Generando voz para: '%s'", texto)
    # --length_scale 1.35 para que hable más pausado y natural
    # --sentence_silence 0.4 para pausas más naturales entre frases
    command = f"echo '{texto}' | {piper_exe} --model {piper_model} --output_file {output_wav} --length_scale 1.35 --sentence_silence 0.4"
    subprocess.run(command, shell=True)
    return True

import termios
import tty

def get_char():
    """Captura una tecla presionada sin necesidad de Enter."""
    fd = sys.stdin.fileno()
    old_settings = termios.tcgetattr(fd)
    try:
        tty.setraw(sys.stdin.fileno())
        ch = sys.stdin.read(1)
        if ch == '\x1b': # Posible tecla de flecha
            ch += sys.stdin.read(2)
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old_settings)
    return ch

def interactive_picker(fields, values):
    """
    Selector interactivo con flechas.
    fields: nombres (ej. ["Día", "Mes", "Año"])
    values: calores iniciales (ej. [22, 3, 2026])
    """
    idx = 0
    while True:
        os.system("clear")
        print("--- SELECTOR INTERACTIVO (Flechas: Mover/Cambiar, Enter: Confirmar) ---")
        display = ""
        for i in range(len(fields)):
            label = fields[i]
            val = str(values[i]).zfill(2)
            if i == idx:
                display += f" > [{val}] <  "
            else:
                display += f"   {val}    "
        print(f"\n{display}\n")
        print("Izquierda/Derecha: Cambiar campo | Arriba/Abajo: Subir/Bajar valor")
        
        c = get_char()
        if c == '\r' or c == '\n': break # Enter
        elif c == '\x1b[C': idx = (idx + 1) % len(fields) # Derecha
        elif c == '\x1b[D': idx = (idx - 1) % len(fields) # Izquierda
        elif c == '\x1b[A': # Arriba
            values[idx] += 1
            # Envoltura inteligente según el campo
            if fields[idx] == "Mes" and values[idx] > 12: values[idx] = 1
            elif fields[idx] == "Día" and values[idx] > 31: values[idx] = 1
            elif fields[idx] == "Hora" and values[idx] > 23: values[idx] = 0
            elif fields[idx] == "Min" and values[idx] > 59: values[idx] = 0
            elif fields[idx] == "Seg" and values[idx] > 59: values[idx] = 0
            
        elif c == '\x1b[B': # Abajo
            values[idx] -= 1
            # Envoltura inteligente inversa
            if fields[idx] == "Mes" and values[idx] < 1: values[idx] = 12
            elif fields[idx] == "Día" and values[idx] < 1: values[idx] = 31
            elif fields[idx] == "Hora" and values[idx] < 0: values[idx] = 23
            elif fields[idx] == "Min" and values[idx] < 0: values[idx] = 59
            elif fields[idx] == "Seg" and values[idx] < 0: values[idx] = 59
            elif fields[idx] == "Año" and values[idx] < 2024: values[idx] = 2024
            
    return values

def schedule_custom_mission(config):
    now = datetime.now()
    os.system("clear")
    print("--- REPETICIÓN DE MISIÓN ---")
    print("1. Solo Una Vez (Fecha Específica)")
    print("2. Todos los días (L-D)")
    print("3. Lunes a Viernes")
    print("4. Fines de Semana")
    print("5. Días Específicos (Ej. L, MI, V)")
    print("0. 🔙 Volver")
    
    rep = input("Seleccione tipo (0-5): ").strip()
    
    if rep == "0":
        return
        
    repeat_type = "UNA_VEZ"
    repeat_days = []
    fecha_str = ""
    
    if rep == "1":
        print("\nSeleccione la fecha de la misión:")
        # Sugerir 2 minutos al futuro por defecto
        suggested = now + timedelta(minutes=2)
        d, m, y = interactive_picker(["Día", "Mes", "Año"], [suggested.day, suggested.month, suggested.year])
        fecha_str = f"{d:02d}-{m:02d}-{y}"
    elif rep == "2":
        repeat_type = "DIARIOS"
        repeat_days = ["1", "2", "3", "4", "5", "6", "7"]
    elif rep == "3":
        repeat_type = "L_A_V"
        repeat_days = ["1", "2", "3", "4", "5"]
    elif rep == "4":
        repeat_type = "FIN_DE_SEMANA"
        repeat_days = ["6", "7"]
    elif rep == "5":
        repeat_type = "CUSTOM"
        ds = input("Escriba días separados por coma o espacios (L, MA, MI, J, V, S, D): ").replace(',', ' ').split()
        mapa = {
            "L": "1", "LUNES": "1", "LU": "1",
            "MA": "2", "MARTES": "2",
            "MI": "3", "MIERCOLES": "3", "MIÉRCOLES": "3",
            "J": "4", "JUEVES": "4", "JU": "4",
            "V": "5", "VIERNES": "5", "VI": "5",
            "S": "6", "SABADO": "6", "SÁBADO": "6", "SA": "6",
            "D": "7", "DOMINGO": "7", "DO": "7"
        }
        for day_key in ds:
            dx = day_key.strip().upper().replace('.', '')
            if dx in mapa:
                repeat_days.append(mapa[dx])
        repeat_days = list(set(repeat_days))
        if not repeat_days:
            print("❌ No se reconocieron días válidos.")
            return
    else:
        return
        
    print("\nSeleccione la hora:")
    # Usar la sugerencia de 2 minutos al futuro si no se definió antes
    if 'suggested' not in locals():
        suggested = now + timedelta(minutes=2)
        
    h, mn = interactive_picker(["Hora", "Min"], [suggested.hour, suggested.minute])
    hora_str = f"{h:02d}:{mn:02d}"
    
    # VALIDACIÓN: No permitir fechas pasadas para misiones de una vez
    if repeat_type == "UNA_VEZ":
        try:
            m_time = datetime(y, m, d, h, mn)
            if m_time <= now:
                print("\n❌ ERROR: No se puede programar una misión en el pasado.")
                print(f"   Elegido: {m_time.strftime('%d-%m-%Y %H:%M')}")
                print(f"   Actual:  {now.strftime('%d-%m-%Y %H:%M')}")
                input("\nPulse Enter para cancelar y volver a empezar...")
                return
        except ValueError as e:
            print(f"\n❌ ERROR: Fecha inválida ({e})")
            input("\nPulse Enter para volver...")
            return
    
    txt = input("\nMensaje (Opcional): ").strip()
    
    mision = {"fecha": fecha_str, "hora": hora_str, "text": txt, "active": True, 
              "repeat_type": repeat_type, "repeat_days": repeat_days}
    
    if input("¿Deseas cambiar canción/voz para esta misión? (s/n): ").lower() == 's':
        musica_dir = os.path.expanduser("~/Música")
        import glob
        canciones = glob.glob(os.path.join(musica_dir, "*.mp3")) + glob.glob(os.path.join(musica_dir, "*.wav"))
        print("\n--- SELECCIÓN DE CANCIÓN ---")
        print("S. SALTAR CANCIÓN (Solo Mensaje)")
        for i, c in enumerate(canciones): print(f"{i+1}. {os.path.basename(c)}")
        print("0. Mantener Predeterminada")
        opc = input("Opción: ").strip().upper()
        if opc == "S":
            mision["song"] = ""  
        elif opc.isdigit() and int(opc) > 0 and (int(opc)-1) < len(canciones):
            mision["song"] = canciones[int(opc)-1]
            
        p_dir = os.path.dirname(config.get("piper_model", "")) if config.get("piper_model") else os.path.expanduser("~/piper")
        voces = glob.glob(os.path.join(p_dir, "*.onnx"))
        print("\n--- SELECCIÓN DE VOZ ---")
        for i, v in enumerate(voces): print(f"{i+1}. {os.path.basename(v)}")
        print("0. Mantener Predeterminada")
        opc = input("Opción: ")
        if opc.isdigit() and int(opc) > 0 and (int(opc)-1) < len(voces):
            mision["model"] = voces[int(opc)-1]
    
    # Configuración de repetición para esta misión
    if input("¿Configurar repetición personalizada para esta misión? (s/n): ").lower() == 's':
        global_sec = config.get("repeat_interval_sec", 180)
        global_max = config.get("repeat_max_count", 20)
        ask_repeat_config(mision, default_interval=global_sec, default_max=global_max)
    else:
        print(f"  (Usará la config global: cada {config.get('repeat_interval_sec', 180)}s, máx {config.get('repeat_max_count', 20)} reps)")
    
    if "misiones_especiales" not in config: config["misiones_especiales"] = []
    config["misiones_especiales"].append(mision)
    save_config(config)
    print("¡Misión Programada!")
    import time; time.sleep(1)

def setup_piper_step(config):
    p, m = find_piper_and_models()
    if p: print(f"Sugerencia Piper: {p}")
    if m: print(f"Sugerencia Modelo: {m}")
    exe = input("\nRuta al ejecutable 'piper' (Enter para sugerencia): ").strip()
    if not exe and p: exe = p
    exe = os.path.expanduser(exe)
    if os.path.isfile(exe):
        config["piper_exe"] = os.path.abspath(exe)
        model = input("Ruta al modelo '.onnx' (Enter para sugerencia): ").strip()
        if not model and m: model = m
        if os.path.isfile(os.path.expanduser(model)):
            config["piper_model"] = os.path.abspath(os.path.expanduser(model))
            save_config(config)
        else: print("Error: Modelo no válido.")
    input("Enter...")

def reset_config(config):
    if "original_config" in config:
        config.update(config["original_config"])
        save_config(config)
        print("Restablecido.")
    input("Enter...")

def show_config_submenu(config):
    while True:
        os.system("clear")
        print("========================================")
        print("  🚀 DASHBOARD SENTINEL - CONFIGURACIÓN ")
        print("========================================")
        print(f"1. ⏰ Hora Predeterminada ({config['default_time']})")
        print(f"2. 🎵 Canción Predeterminada ({os.path.basename(config['default_song']) if config['default_song'] else 'SALTEADA'})")
        print(f"3. 🗣️  Voz/Modelo ({os.path.basename(config['piper_model'])})")
        print("0. 🔙 Volver")
        opc = input("\nSeleccione: ")
        if opc == "0": break
        if opc in ["1", "2", "3"]:
            print("\n¿A qué periodo aplicar?")
            print("1. Solo para la PRÓXIMA Alarma (Hoy o Mañana)")
            print("2. Periodo Temporal (Desde hoy por X días)")
            print("3. Un Día y Fecha Específicos")
            print("4. Para Siempre (Predeterminado)")
            print("0. Cancelar")
            mode = input("Seleccione: ")
            if mode == "0": continue
            
            date_target = None
            if mode == "3":
                now = datetime.now()
                d, m, y = interactive_picker(["Día", "Mes", "Año"], [now.day, now.month, now.year])
                date_target = f"{d:02d}-{m:02d}-{y}"
                mode = "1" # Misión puntual
            
            if opc == "1":
                h, m = interactive_picker(["Hora", "Min"], [int(t) for t in config['default_time'].split(':')])
                val = f"{h:02d}:{m:02d}"
                if date_target: schedule_change(config, date_target, "default_time", val)
                else: process_change(config, "default_time", val, mode)
            elif opc == "2": 
                select_song(config, mode, date_override=date_target)
            elif opc == "3": 
                select_voice(config, mode, date_override=date_target)
            sync_system_settings(config)

def select_song(config, apply_to="4", date_override=None):
    musica_dir = os.path.expanduser("~/Música")
    canciones = glob.glob(os.path.join(musica_dir, "*.mp3")) + glob.glob(os.path.join(musica_dir, "*.wav"))
    
    print("\n--- SELECCIÓN DE CANCIÓN ---")
    print("S. SALTAR CANCIÓN (Solo Mensaje)")
    for i, c in enumerate(canciones): print(f"{i+1}. {os.path.basename(c)}")
    print("M. Ruta Manual")
    print("0. Cancelar")
    
    opc = input("Opción: ").strip().upper()
    if opc == "0": return
    
    val = ""
    if opc == "S":
        val = "" # Vacío para saltar
    elif opc == "M":
        readline.set_completer(path_completer)
        val = input("Ruta completa: ").strip()
        val = os.path.abspath(os.path.expanduser(val))
    elif opc.isdigit():
        idx = int(opc) - 1
        if 0 <= idx < len(canciones): val = canciones[idx]
        else: return
    else: return
    
    if date_override: schedule_change(config, date_override, "default_song", val)
    else: process_change(config, "default_song", val, apply_to)

def select_voice(config, apply_to="4", date_override=None):
    p_dir = os.path.dirname(config["piper_model"]) if config.get("piper_model") else os.path.expanduser("~/piper")
    voces = glob.glob(os.path.join(p_dir, "*.onnx"))
    print("\n--- SELECCIÓN DE VOZ ---")
    for i, v in enumerate(voces): print(f"{i+1}. {os.path.basename(v)}")
    print("0. Cancelar")
    opc = input("Opción: ")
    if opc == "0": return
    if opc.isdigit():
        idx = int(opc) - 1
        if 0 <= idx < len(voces):
            val = voces[idx]
            if date_override: schedule_change(config, date_override, "piper_model", val)
            else: process_change(config, "piper_model", val, apply_to)

def process_change(config, key, value, mode):
    now = datetime.now()
    # Determinar si la alarma de "hoy" ya pasó (sin margen de 5 min)
    h_conf, m_conf = map(int, config.get("default_time", "07:00").split(':'))
    target_today = now.replace(hour=h_conf, minute=m_conf, second=0, microsecond=0)
    
    # Lógica estricta: si aún no llega la hora de hoy, empezamos hoy.
    start_date = now if now < target_today else now + timedelta(days=1)

    if mode == "1": # Próxima Alarma
        schedule_change(config, start_date.strftime("%d-%m-%Y"), key, value)
    elif mode == "2": # Periodo Temporal
        dias = int(input("¿Por cuántos días?: ") or "1")
        for i in range(dias):
            current = start_date + timedelta(days=i)
            schedule_change(config, current.strftime("%d-%m-%Y"), key, value)
    elif mode == "4": # Siempre
        config[key] = value
        save_config(config)

def schedule_change(config, date_str, key, value):
    if "misiones_especiales" not in config: config["misiones_especiales"] = []
    mision = next((m for m in config["misiones_especiales"] if m["fecha"] == date_str), None)
    if not mision:
        mision = {"fecha": date_str, "hora": config["default_time"], "active": True}
        config["misiones_especiales"].append(mision)
    
    if key == "default_time": mision["hora"] = value
    elif key == "default_song": mision["song"] = value
    elif key == "piper_model": mision["model"] = value
    save_config(config)

def sync_system_settings(config):
    subprocess.run(["sudo", "-p", "[SUDO] Contraseña para habilitar el servicio Systemd: ", "systemctl", "enable", "despertador.service"])
    sync_rtc_wake(config)

def get_next_recurrent(mision, start_time):
    try:
        h, mn = map(int, mision.get("hora", "07:00").split(':'))
    except:
        return None
    
    repeat_days = mision.get("repeat_days", [])
    if not repeat_days:
        return None
        
    for i in range(8):
        test_date = start_time + timedelta(days=i)
        test_time = test_date.replace(hour=h, minute=mn, second=0, microsecond=0)
        
        # Avoid picking a time in the past for today
        if i == 0 and test_time <= start_time:
            continue
            
        if str(test_time.isoweekday()) in repeat_days:
            return test_time
            
    return None

def sync_rtc_wake(config):
    """Sincroniza el despertador físico (RTC) con la próxima misión o alarma diaria."""
    if not config.get("active_system", False):
        subprocess.run("for j in $(atq | cut -f1); do at -c $j | grep -q 'rutina_dhan.py' && atrm $j; done", shell=True, capture_output=True)
        return None
    
    now = datetime.now()
    next_event = None

    # 1. Buscar misiones especiales activas
    misiones = config.get("misiones_especiales", [])
    for m in misiones:
        if m.get("active"):
            if m.get("repeat_type") and m.get("repeat_type") != "UNA_VEZ":
                m_time = get_next_recurrent(m, datetime.now())
            else:
                try:
                    m_time = datetime.strptime(f"{m.get('fecha','')} {m['hora']}", "%d-%m-%Y %H:%M")
                except:
                    m_time = None
            
            if m_time and m_time > now:
                if next_event is None or m_time < next_event:
                    next_event = m_time
    
    # 2. Si no hay misión especial próxima, usar la alarma diaria (default_time)
    if next_event is None:
        default_time = config.get("default_time")
        if default_time and ":" in default_time:
            try:
                h, mn = map(int, default_time.split(':'))
                target = now.replace(hour=h, minute=mn, second=0, microsecond=0)
                if target <= now:
                    target += timedelta(days=1)
                next_event = target
            except Exception as e:
                logging.warning("Error procesando default_time '%s': %s", default_time, e)

    if next_event:
        timestamp = int(next_event.timestamp())
        logging.info("Sincronizando encendido físico para: %s", next_event.strftime("%Y-%m-%d %H:%M:%S"))
        
        # 3. Sincronización para WAKE UP (si está apagado)
        try:
            result = subprocess.run(
                ["sudo", "-n", "rtcwake", "-m", "no", "-t", str(timestamp)],
                capture_output=True, text=True, timeout=30
            )
            if result.returncode != 0:
                logging.warning("rtcwake falló (código %d): %s", result.returncode, result.stderr.strip())
        except Exception as e:
            logging.warning("No se pudo programar encendido RTC (continuando de todas formas): %s", e)
        
        # 3b. Crear flag para el servicio systemd (backup si 'at' no funciona)
        flag_path = os.path.expanduser("~/.toca_alarma")
        with open(flag_path, "w") as f:
            f.write(next_event.strftime("%Y-%m-%d %H:%M"))
        logging.info("Flag .toca_alarma creado para servicio systemd")
        
        # 4. Sincronización para ON-TIME (si está encendido) usando 'at'
        # Limpiar TODOS los jobs existentes de rutina_dhan (tanto .py como binario)
        subprocess.run("for j in $(atq | cut -f1); do at -c $j | grep -q 'rutina_dhan' && atrm $j; done", shell=True, capture_output=True)
        
        at_time = next_event.strftime("%H:%M %d.%m.%Y")
        bin_path = os.path.join(BASE_DIR, 'rutina_dhan')
        py_path = os.path.join(BASE_DIR, 'rutina_dhan.py')
        if os.path.exists(bin_path) and os.access(bin_path, os.X_OK):
            exe_call = bin_path
        else:
            exe_call = f"python3 {py_path}"
            
        at_cmd = f"echo 'export DISPLAY=:0 XDG_RUNTIME_DIR=/run/user/$(id -u) DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus && {exe_call}' | at {at_time}"
        subprocess.run(at_cmd, shell=True, capture_output=True)
        logging.info("Alarma programada con 'at' para las %s", at_time)
        
        return next_event
    return None

def test_scheduled_boot(config):
    now = datetime.now()
    test_time = now + timedelta(minutes=1)
    fecha_str = test_time.strftime("%d-%m-%Y")
    hora_str = test_time.strftime("%H:%M")
    
    os.system("clear")
    print("="*50)
    print("   🚀 CONFIGURANDO PRUEBA DE ARRANQUE (1 MIN)")
    print("="*50)
    print(f"1. Se creará una misión para HOY a las {hora_str}")
    print("2. El equipo se apagará o reiniciará en 10 segundos.")
    print("3. Al encenderse SOLO, Sentinel dirá el mensaje en el login.")
    print("-" * 50)
    print("NOTA: El equipo iniciará automáticamente si está apagado.\n")
    
    # Mensaje un poco más largo para que se escuche bien y se note la voz
    msg_largo = (
        "¡Hola Dhani! Esta es una prueba extendida del sistema Sentinel. "
        "El equipo se ha encendido correctamente y el script se activó al inicio de la sesión. "
        "Si escuchas esto con claridad, significa que la configuración de sonido y voz está perfecta. "
        "Estamos usando la voz de Argentina. ¡Viste que funciona espectacular, che boludo! "
        "El sistema está listo para tus misiones diarias."
    )
    
    mision_test = {
        "fecha": fecha_str, 
        "hora": hora_str, 
        "text": msg_largo,
        "active": True
    }
    if "misiones_especiales" not in config: config["misiones_especiales"] = []
    config["misiones_especiales"].append(mision_test)
    save_config(config)
    
    print("Misión de prueba PROGRAMADA.")
    print("\n¿Qué desea hacer ahora?")
    print("1. 🔌 APAGAR (Recomendado para ver si se enciende solo)")
    print("2. 🔄 REINICIAR")
    print("0. 🔙 Solo guardar y volver (No apagar)")
    
    opc = input("\nSeleccione: ")
    if opc == "1":
        print("\n[!] El equipo se APAGARÁ en 10 segundos. No toque nada.")
        time.sleep(10)
        subprocess.run(["sudo", "rtcwake", "-m", "off", "-s", "60"])
    elif opc == "2":
        print("\n[!] El equipo se REINICIARÁ en 10 segundos...")
        time.sleep(10)
        subprocess.run(["sudo", "rtcwake", "-m", "reboot", "-s", "60"])
    else:
        print("Sincronizando RTC y regresando...")
        sync_rtc_wake(config)
        time.sleep(1)

def manage_missions_menu(config):
    while True:
        os.system("clear")
        print("========================================")
        print("   📅 GESTIÓN E HISTORIAL DE MISIONES   ")
        print("========================================")
        
        now = datetime.now()
        dia_str = { "1":"Lunes", "2":"Martes", "3":"Miércoles", "4":"Jueves", "5":"Viernes", "6":"Sábado", "7":"Domingo"}
        txt_daily = config.get("dias", {}).get(str(now.isoweekday()), "Buen día")
        has_music_daily = bool(config.get('default_song'))
        music_icon_daily = "🎵" if has_music_daily else "🔇"
        
        time_str = config.get('default_time')
        if time_str:
            print(f"0. [PERMANENTE] {time_str} - (Diaria) {music_icon_daily}")
        else:
            print(f"0. [PERMANENTE] DESACTIVADA - {music_icon_daily}")
        print(f"   📝 Mensaje hoy ({dia_str[str(now.isoweekday())]}): {txt_daily}")
        print("-" * 40)
        
        all_missions = config.get("misiones_especiales", [])
        if not all_missions:
            print("No hay misiones especiales en el historial.")
        else:
            for i, ev in enumerate(all_missions):
                estado = "[ACTIVA]" if ev.get("active") else "[HISTORIAL]"
                s = ev.get('song')
                has_music = bool(config.get('default_song')) if s is None else bool(s.strip())
                music_icon = "🎵" if has_music else "🔇"
                
                tipo = ev.get('repeat_type', 'UNA_VEZ')
                if tipo != 'UNA_VEZ':
                    fech_disp = f"[RECURRENTE: {tipo}]"
                else:
                    fech_disp = f"{ev.get('fecha')}"
                
                # Info de repetición
                r_sec = ev.get('repeat_interval_sec')
                r_max = ev.get('repeat_max_count')
                if r_sec or r_max:
                    rep_info = f" ⏱️{r_sec or '?'}s×{r_max or '?'}"
                else:
                    rep_info = ""  # Usa global
                    
                print(f"{i+1}. {fech_disp} a las {ev.get('hora')} - {estado} {music_icon}{rep_info}")
                print(f"   📝 Mensaje: {ev.get('text', 'Sin mensaje')}")
        
        print("\nOpciones:")
        print("R [num] - Probar mensaje AHORA")
        print("E [num] - Editar texto del mensaje")
        print("A [num] - Activar/Editar Periodo y Hora")
        print("P [num] - Configurar Repetición (segundos)")
        print("D [num] - Eliminar misión")
        print("0 - Volver")
        
        opc = input("\nSeleccione: ").strip().upper()
        if opc == "0": break
        
        try:
            if opc.startswith("R "):
                idx = int(opc[2:]) - 1
                if idx == -1: txt = config.get("dias", {}).get(str(now.isoweekday()), "")
                elif 0 <= idx < len(all_missions): txt = all_missions[idx].get('text', '')
                else: continue
                
                print(f"\nEjecutando mensaje...")
                bin_path = os.path.join(BASE_DIR, "rutina_dhan")
                py_path = os.path.join(BASE_DIR, "rutina_dhan.py")
                if os.path.exists(bin_path):
                    subprocess.run([bin_path, "--test-text", txt])
                else:
                    subprocess.run(["python3", py_path, "--test-text", txt])
                input("\nPresione Enter para continuar...")
                
            elif opc.startswith("E "):
                idx = int(opc[2:]) - 1
                if idx == -1:
                    print(f"\nMensaje actual: {config.get('dias', {}).get(str(now.isoweekday()), '')}")
                    nuevo_txt = input("Nuevo mensaje: ").strip()
                    if nuevo_txt:
                        if "dias" not in config: config["dias"] = {}
                        config["dias"][str(now.isoweekday())] = nuevo_txt
                        save_config(config)
                        print("Mensaje de hoy actualizado.")
                elif 0 <= idx < len(all_missions):
                    ev = all_missions[idx]
                    print(f"\nMensaje actual: {ev.get('text', '')}")
                    nuevo_txt = input("Nuevo mensaje: ").strip()
                    if nuevo_txt:
                        ev['text'] = nuevo_txt
                        save_config(config)
                        print("Mensaje actualizado.")
                input("\nPulse Enter...")
                
            elif opc.startswith("A "):
                idx = int(opc[2:]) - 1
                if 0 <= idx < len(all_missions):
                    ev = all_missions[idx]
                    print("\n--- CAMBIAR PERIODO DE LA MISIÓN ---")
                    print("1. Solo Una Vez (Fecha Específica)")
                    print("2. Todos los días (L-D)")
                    print("3. Lunes a Viernes")
                    print("4. Fines de Semana")
                    print("5. Días Específicos (Ej. L, MI, V)")
                    print("0. 🔙 Cancelar / Volver")
                    
                    rep = input("Seleccione tipo (0-5) [Enter para mantener actual]: ").strip()
                    
                    if rep == "0":
                        print("Edición cancelada.")
                        time.sleep(1)
                        continue
                    
                    if rep == "1":
                        ev['repeat_type'] = "UNA_VEZ"
                        ev['repeat_days'] = []
                        print("\nNueva Fecha:")
                        suggested_edit = now + timedelta(minutes=2)
                        d, m, y = interactive_picker(["Día", "Mes", "Año"], [suggested_edit.day, suggested_edit.month, suggested_edit.year])
                        ev['fecha'] = f"{d:02d}-{m:02d}-{y}"
                    elif rep == "2":
                        ev['repeat_type'] = "DIARIOS"
                        ev['repeat_days'] = ["1", "2", "3", "4", "5", "6", "7"]
                    elif rep == "3":
                        ev['repeat_type'] = "L_A_V"
                        ev['repeat_days'] = ["1", "2", "3", "4", "5"]
                    elif rep == "4":
                        ev['repeat_type'] = "FIN_DE_SEMANA"
                        ev['repeat_days'] = ["6", "7"]
                    elif rep == "5":
                        ev['repeat_type'] = "CUSTOM"
                        ds = input("Escriba iniciales separadas por coma (L, MA, MI, J, V, S, D): ").split(',')
                        mapa = {"L":"1", "MA":"2", "MI":"3", "J":"4", "V":"5", "S":"6", "D":"7"}
                        dias_lista = []
                        for d in ds:
                            dx = d.strip().upper()
                            if dx in mapa:
                                dias_lista.append(mapa[dx])
                        ev['repeat_days'] = list(set(dias_lista))
                    
                    print("\nEditar Hora:")
                    try:
                        curr_h, curr_m = map(int, ev.get('hora', f"{now.hour}:{now.minute}").split(':'))
                    except:
                        curr_h, curr_m = now.hour, now.minute
                    h, mn = interactive_picker(["Hora", "Min"], [curr_h, curr_m])
                    
                    # Validación de fecha/hora futura para misiones de una vez
                    if ev.get('repeat_type') == "UNA_VEZ":
                        try:
                            # Re-extraer fecha si se cambió arriba o mantener la de la misión
                            d_ev, m_ev, y_ev = map(int, ev['fecha'].split('-'))
                            m_time = datetime(y_ev, m_ev, d_ev, h, mn)
                            if m_time <= now:
                                print("\n❌ ERROR: La misión no puede estar en el pasado.")
                                input("\nPulse Enter para cancelar la edición...")
                                continue
                        except Exception as e:
                            print(f"\n❌ Error de validación: {e}")
                            input("\nPulse Enter...")
                            continue

                    ev['hora'] = f"{h:02d}:{mn:02d}"
                    
                    if input("¿Deseas cambiar canción/voz para esta misión? (s/n): ").lower() == 's':
                        musica_dir = os.path.expanduser("~/Música")
                        import glob
                        canciones = glob.glob(os.path.join(musica_dir, "*.mp3")) + glob.glob(os.path.join(musica_dir, "*.wav"))
                        print("\n--- SELECCIÓN DE CANCIÓN ---")
                        print("S. SALTAR CANCIÓN (Solo Mensaje)")
                        for i, c in enumerate(canciones): print(f"{i+1}. {os.path.basename(c)}")
                        print("0. Mantener Predeterminada")
                        opc_s = input("Opción: ").strip().upper()
                        if opc_s == "S":
                            ev["song"] = ""  
                        elif opc_s.isdigit() and int(opc_s) > 0 and (int(opc_s)-1) < len(canciones):
                            ev["song"] = canciones[int(opc_s)-1]
                            
                        p_dir = os.path.dirname(config.get("piper_model", "")) if config.get("piper_model") else os.path.expanduser("~/piper")
                        voces = glob.glob(os.path.join(p_dir, "*.onnx"))
                        print("\n--- SELECCIÓN DE VOZ ---")
                        for i, v in enumerate(voces): print(f"{i+1}. {os.path.basename(v)}")
                        print("0. Mantener Predeterminada")
                        opc_v = input("Opción: ")
                        if opc_v.isdigit() and int(opc_v) > 0 and (int(opc_v)-1) < len(voces):
                            ev["model"] = voces[int(opc_v)-1]
                    
                    # Configuración de repetición
                    if input("¿Configurar repetición personalizada? (s/n): ").lower() == 's':
                        global_sec = config.get("repeat_interval_sec", 180)
                        global_max = config.get("repeat_max_count", 20)
                        ask_repeat_config(ev, default_interval=global_sec, default_max=global_max)
                            
                    ev['active'] = True
                    save_config(config)
                    print("¡Misión reactivada/modificada con éxito!")
                    input("\nPulse Enter...")
                else:
                    if idx == -1: 
                        print("\nLa alarma permanente será REACTIVADA.")
                        h, mn = interactive_picker(["Hora", "Min"], [7, 2])
                        config["default_time"] = f"{h:02d}:{mn:02d}"
                        save_config(config)
                        print("Alarma permanente configurada con éxito.")
                    time.sleep(1)
                    
            elif opc.startswith("P "):
                idx = int(opc[2:]) - 1
                if 0 <= idx < len(all_missions):
                    ev = all_missions[idx]
                    print(f"\n--- REPETICIÓN PARA MISIÓN {idx+1} ---")
                    r_sec = ev.get('repeat_interval_sec')
                    r_max = ev.get('repeat_max_count')
                    r_txt = ev.get('repeat_reminder_text')
                    if r_sec or r_max or r_txt:
                        print(f"  Config propia: {r_sec or '(global)'}s, máx {r_max or '(global)'} reps")
                        if r_txt:
                            print(f"  Mensaje propio: {r_txt}")
                    else:
                        print(f"  (Usa config global: {config.get('repeat_interval_sec', 180)}s, máx {config.get('repeat_max_count', 20)} reps)")
                    
                    global_sec = config.get("repeat_interval_sec", 180)
                    global_max = config.get("repeat_max_count", 20)
                    ask_repeat_config(ev, default_interval=global_sec, default_max=global_max)
                    save_config(config)
                    print("✅ Repetición de misión actualizada.")
                elif idx == -1:
                    print("\nEditar repetición GLOBAL (para alarma permanente).")
                    ask_repeat_config(config)
                    save_config(config)
                input("\nPulse Enter...")
                
            elif opc.startswith("D "):
                idx = int(opc[2:]) - 1
                if 0 <= idx < len(all_missions):
                    all_missions.pop(idx)
                    save_config(config)
                    print("Misión eliminada del historial.")
                else:
                    if idx == -1: 
                        print("\n¿Estás seguro que deseas ELIMINAR/DESACTIVAR la alarma permanente?")
                        if input("Confirmar (s/n): ").lower() == 's':
                            config["default_time"] = ""
                            save_config(config)
                            print("Alarma permanente desactivada.")
                        time.sleep(1)
                input("\nPulse Enter...")
        except Exception as e:
            print(f"Error: {e}")
            time.sleep(2)

def menu():
    config = load_config()
    check_license(config)
    
    # Guardar copia de la configuración inicial si no existe
    if "original_config" not in config:
        config["original_config"] = dict(config)
    while True:
        os.system("clear")
        piper_ok = os.path.isfile(config.get("piper_exe", ""))
        model_ok = os.path.isfile(config.get("piper_model", ""))
        
        print("========================================")
        print("   🚀 DASHBOARD SENTINEL - GESTIÓN      ")
        print("========================================")
        
        if piper_ok and model_ok:
            estado_str = "🟢 ACTIVADO" if config.get("active_system", False) else "🔴 DESACTIVADO (No programará el PC)"
            print(f"ESTADO DEL SISTEMA: {estado_str} | HORA BASE: {config.get('default_time') or 'DESACTIVADA'}")
            
            # --- DASHBOARD DE EVENTOS PRÓXIMOS ---
            if config.get("active_system", False):
                print("\n--- PRÓXIMOS EVENTOS ---")
                events = []
                now = datetime.now()
                
                # 1. Alarma Diaria (Permanente)
                if config.get("default_time"):
                    try:
                        h, mn = map(int, config["default_time"].split(':'))
                        daily = now.replace(hour=h, minute=mn, second=0, microsecond=0)
                        if daily <= now: daily += timedelta(days=1)
                        dia_str = { "1":"Lunes", "2":"Martes", "3":"Miércoles", "4":"Jueves", "5":"Viernes", "6":"Sábado", "7":"Domingo"}
                        txt_daily = config.get("dias", {}).get(str(daily.isoweekday()), "Buen día")
                        events.append({
                            "time": daily,
                            "type": "PERMANENTE",
                            "label": f"Alarma Diaria ({dia_str[str(daily.isoweekday())]})",
                            "text": txt_daily[:30] + "..." if len(txt_daily) > 30 else txt_daily,
                            "original": None
                        })
                    except Exception:
                        pass
                
                                # 2. Misiones Especiales
                misiones = config.get("misiones_especiales", [])
                for m in misiones:
                    if m.get("active"):
                        if m.get("repeat_type") and m.get("repeat_type") != "UNA_VEZ":
                            m_time = get_next_recurrent(m, now)
                            if m_time:
                                label = f"MISIÓN RECURRENTE ({m.get('repeat_type')})"
                                txt_mision = m.get("text", "Sin mensaje")
                                events.append({
                                    "time": m_time,
                                    "type": "PERMANENTE",
                                    "label": label,
                                    "text": txt_mision[:30] + "..." if len(txt_mision) > 30 else txt_mision,
                                    "original": m
                                })
                        else:
                            try:
                                m_time = datetime.strptime(f"{m.get('fecha','')} {m['hora']}", "%d-%m-%Y %H:%M")
                                if m_time > now:
                                    label = "UNA SOLA VEZ" if not m.get("period") else "PERIODO TEMPORAL"
                                    txt_mision = m.get("text", "Sin mensaje")
                                    events.append({
                                        "time": m_time,
                                        "type": label,
                                        "label": f"Misión: {m['fecha']} {m['hora']}",
                                        "text": txt_mision[:30] + "..." if len(txt_mision) > 30 else txt_mision,
                                        "original": m
                                    })
                            except: pass
                
                # Ordenar por tiempo
                events.sort(key=lambda x: x["time"])
                
                for i, ev in enumerate(events[:4]): # Mostrar top 4
                    tag = f"[{ev['type']}]"
                    # Mostrar el ícono de música si va a sonar una canción
                    # Si es original, revisar 'song'. Si no, revisar default_song
                    has_music = False
                    if ev['original']:
                        s = ev['original'].get('song')
                        if s is None: # Si no tiene override, usa el default
                            has_music = bool(config.get('default_song'))
                        else:
                             has_music = bool(s.strip()) # Si tiene override, depende de si está vacío
                    else:
                        has_music = bool(config.get('default_song'))
                    
                    music_icon = "🎵" if has_music else "🔇"
                    print(f" {i+1}. {ev['time'].strftime('%d-%m %H:%M')} -> {ev['label']} {tag} {music_icon}")
                    print(f"    📝 {ev['text']}")
            else:
                print("\n[!] La alarma está pausada. Haga clic en la opción 7 para activarla.\n")
                
            # Mostrar info de repetición
            rep_sec = config.get('repeat_interval_sec', 180)
            rep_max = config.get('repeat_max_count', 20)
            print(f"  ⏱️  Repetición sin login: cada {rep_sec}s ({format_seconds(rep_sec)}), máx {rep_max} veces")
            print("-" * 40)
            print("1. 🔊 Probar Alarma AHORA")
            print("2. 📅 Gestionar / Correr Misiones")
            print("3. ➕ Nueva Misión Especial")
            print("4. ⚙️  Configuración y Periodos")
            print("5. 🔄 Restablecer")
            print("6. ⚠️  Prueba de Reinicio (1 min)")
            print("7. ⚡ ENCENDER / APAGAR SISTEMA")
            print("8. ⏱️  Configurar Repetición (sin login)")
            print("9. 🧪 Prueba Rápida (voz 10s)")
            print("0. ❌ Salir")
            print("========================================")
            
            opc = input("Seleccione: ")
            if opc == "1": test_alarm_now()
            elif opc == "2": manage_missions_menu(config)
            elif opc == "3": schedule_custom_mission(config)
            elif opc == "4": show_config_submenu(config)
            elif opc == "5": reset_config(config)
            elif opc == "6": test_scheduled_boot(config)
            elif opc == "7": 
                config["active_system"] = not config.get("active_system", False)
                save_config(config)
                print("Estado del sistema actualizado.")
                time.sleep(1)
            elif opc == "8": configure_repeat_interval(config)
            elif opc == "9": test_quick_voice()
            elif opc == "0": break
        else:
            print("1. Configurar Piper")
            print("0. Salir")
            if input(": ") == "1": setup_piper_step(config)
            else: break

if __name__ == "__main__":
    if "--sync" in sys.argv:
        config = load_config()
        # Sincronización silenciosa para background jobs
        next_ev = sync_rtc_wake(config)
        if next_ev:
            sys.exit(0)
        else:
            sys.exit(1)
    else:
        menu()
