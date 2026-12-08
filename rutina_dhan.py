import os
import json
import subprocess
from datetime import datetime, timedelta
import fcntl
import time
import logging
import uuid
import hashlib
import threading

CONFIG_FILE = os.path.expanduser("~/.sentinel_config.json")

# Estado global para evitar múltiples ventanas y permitir comunicación entre hilos
INTERACCION_FINALIZADA = False
ACCION_GLOBAL = None  # Almacenará "DETENER" o "APLAZAR:X" si el usuario interactúa
MONITOR_UI_ACTIVO = False
STOP_AUDIO_FLAG = False
SKIP_SONG_FLAG = False

def get_hwid():
    mac = uuid.getnode()
    return hashlib.sha256(f"Sentinel_Lic_{mac}".encode()).hexdigest()

def check_license(config):
    saved_key = config.get("license_key", "")
    if saved_key and saved_key != get_hwid():
        logging.error("FALLO DE LICENCIA. EJECUCIÓN ABORTADA.")
        import sys
        sys.exit(1)

# Configuración de Logging
LOG_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sentinel.log")
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler(LOG_FILE, encoding='utf-8'),
        logging.StreamHandler()
    ]
)

def set_system_volume(force_if_active=False):
    """Configura el volumen del sistema al máximo (o 110%)."""
    try:
        uid = os.getuid()
        
        # Si hay sesión activa y no forzamos, no tocamos nada para no molestar al usuario
        if is_session_active() and not force_if_active:
            logging.info("Sesión activa detectada o guardada. No se forzará el volumen.")
            return

        env = os.environ.copy()
        env["XDG_RUNTIME_DIR"] = f"/run/user/{uid}"
        
        logging.info("Configurando volumen al máximo (110%)...")
        
        import shutil
        
        # ALSA hardware directo
        if shutil.which("amixer"):
            subprocess.run(["/usr/bin/amixer", "-c", "0", "sset", "Master", "100%", "unmute"], capture_output=True)
            subprocess.run(["/usr/bin/amixer", "-c", "0", "sset", "Speaker", "100%", "unmute"], capture_output=True)
            subprocess.run(["/usr/bin/amixer", "-c", "0", "sset", "Headphone", "100%", "unmute"], capture_output=True)
            subprocess.run(["/usr/bin/amixer", "-c", "0", "sset", "PCM", "100%", "unmute"], capture_output=True)
            # PulseAudio/PipeWire - Intentar subir de 100% (1.0) a 110% (1.1)
            subprocess.run(["/usr/bin/amixer", "-D", "pulse", "sset", "Master", "110%", "unmute"], capture_output=True, env=env)
        
        if shutil.which("wpctl"):
            subprocess.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "1.1"], capture_output=True, env=env)
        
        if shutil.which("pactl"):
            # Para sistemas que usan pactl
            subprocess.run(["pactl", "set-sink-volume", "@DEFAULT_SINK@", "110%"], capture_output=True, env=env)
            subprocess.run(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "0"], capture_output=True, env=env)
        
    except Exception as e:
        logging.warning("No se pudo configurar el volumen completamente: %s", e)

def load_config():
    if os.path.exists(CONFIG_FILE):
        with open(CONFIG_FILE, "r", encoding="utf-8") as f:
            return json.load(f)
    return {}

def is_session_active():
    """Verifica si el usuario tiene una sesión activa (ha iniciado sesión)."""
    uid = os.getuid()
    # 1. Si ya tenemos rastro de sesión gráfica en el entorno actual
    if os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY"):
        return True
        
    try:
        # 2. Usar loginctl de forma más permisiva (cualquier sesión del usuario)
        result = subprocess.run(
            ["loginctl", "list-sessions", "--no-legend"],
            capture_output=True, text=True
        )
        if str(uid) in result.stdout:
            return True # Si aparece el UID, es muy probable que haya session
            
        # 3. Fallback: Ver si existen sockets de servidor gráfico o procesos
        if os.path.exists(f"/run/user/{uid}/wayland-0") or os.path.exists(f"/run/user/{uid}/wayland-1"):
            return True
        if os.path.exists(f"/run/user/{uid}/systemd/"):
            # Si el directorio runtime existe, el usuario ha iniciado sesión
            return True
    except Exception:
        pass
        
    return False

def has_pulse_or_pipewire():
    """Verifica si PulseAudio o PipeWire están disponibles."""
    uid = os.getuid()
    pulse_pid = f"/run/user/{uid}/pulse/pid"
    pipewire = f"/run/user/{uid}/pipewire-0"
    return os.path.exists(pulse_pid) or os.path.exists(pipewire)

def wait_for_alsa_ready(max_wait=30):
    """Espera a que ALSA esté listo para reproducir audio (importante en boot)."""
    for i in range(max_wait // 2):
        try:
            result = subprocess.run(
                ["/usr/bin/amixer", "-c", "0", "sget", "Master"],
                capture_output=True, text=True, timeout=5
            )
            if result.returncode == 0 and "Playback" in result.stdout:
                logging.info("ALSA listo después de %d segundos", i * 2)
                return True
        except Exception:
            pass
        time.sleep(2)
    logging.warning("ALSA no respondió después de %d segundos", max_wait)
    return False

def show_stop_window():
    """Muestra una ventana para detener o aplazar la alarma."""
    uid = os.getuid()
    env = os.environ.copy()
    
    # Asegurar XDG_RUNTIME_DIR
    if "XDG_RUNTIME_DIR" not in env:
        env["XDG_RUNTIME_DIR"] = f"/run/user/{uid}"

    # Intentar detectar DISPLAY de forma más robusta
    if not env.get("DISPLAY") and not env.get("WAYLAND_DISPLAY"):
        if is_session_active():
            # Intentar buscar el display de la sesión activa del usuario
            try:
                session_list = subprocess.run(["loginctl", "list-sessions", "--no-legend"], capture_output=True, text=True).stdout
                for line in session_list.strip().split('\n'):
                    if str(uid) in line:
                        sid = line.split()[0]
                        display_info = subprocess.run(["loginctl", "show-session", sid, "-p", "Display"], capture_output=True, text=True).stdout
                        if "Display=" in display_info:
                            d = display_info.split("=")[1].strip()
                            if d: env["DISPLAY"] = d
                            break
            except:
                pass
            
            if not env.get("DISPLAY"):
                env["DISPLAY"] = ":0"
            
            # También necesitamos XAUTHORITY a veces
            if "XAUTHORITY" not in env:
                xauth = os.path.expanduser("~/.Xauthority")
                if os.path.exists(xauth):
                    env["XAUTHORITY"] = xauth
                    
            # Importante para el tema y comunicación de sesión
            if "DBUS_SESSION_BUS_ADDRESS" not in env:
                bus = f"/run/user/{uid}/bus"
                if os.path.exists(bus):
                    env["DBUS_SESSION_BUS_ADDRESS"] = f"unix:path={bus}"
        else:
            return None
            
    try:
        # Forzar tema oscuro en GTK (XFCE usa GTK mayoritariamente)
        env["GTK_THEME"] = "Adwaita-dark"
        env["GTK3_THEME"] = "Adwaita-dark"
        env["GTK_APPLICATION_PREFER_DARK_THEME"] = "1"
        env["XDG_CURRENT_DESKTOP"] = "XFCE"
        env["GDK_BACKEND"] = "x11,wayland" 
        env["QT_QPA_PLATFORMTHEME"] = "gtk3" 
        
        logging.info("Lanzando ventana de control (XFCE Dark + Premium)...")
        cmd = [
            "zenity", "--list",
            "--title=Sentinel - Alarma Activa",
            "--text=<span size='xx-large' weight='bold' foreground='#3498db'>🔔 ALARMA SENTINEL ACTIVA</span>\n\n<span size='large'>¡Buen día Dhani! Elige una acción para continuar:</span>",
            "--column=Acción",
            "🛑 DETENER - Apagar todo por hoy",
            "💤 APLAZAR - Silenciar unos minutos",
            "⏩ SALTAR CANCIÓN - Ir directo a los audios",
            "🔔 CONTINUAR - Seguir sonando"
        ]
        
        # Ajustar dimensiones (750x600 para que se vea imponente)
        cmd.extend(["--width=750", "--height=600", "--hide-header"])
        
        result = subprocess.run(cmd, env=env, capture_output=True, text=True)
        
        if result.returncode != 0:
            # Si se cierra la ventana o falla, asumimos que sigue sonando
            return "CONTINUAR"
            
        choice = result.stdout.strip()
        if "DETENER" in choice:
            return "DETENER"
        elif "SALTAR CANCIÓN" in choice:
            return "SALTAR"
        elif "APLAZAR" in choice:
            res_min = subprocess.run(
                ["zenity", "--entry", "--title=Aplazar Alarma", 
                 "--text=¿En cuántos minutos desea recibir el próximo recordatorio?",
                 "--entry-text=10"],
                env=env, capture_output=True, text=True
            )
            if res_min.returncode == 0:
                try:
                    return f"APLAZAR:{int(res_min.stdout.strip())}"
                except:
                    return "APLAZAR:5"
            return "CONTINUAR"
        else:
            return "CONTINUAR"
            
    except Exception as e:
        logging.warning("Error mostrando ventana de parada: %s", e)
        return None

def play_audio(file_path, duration=None, is_test_mode=False):
    """Reproduce audio de forma no bloqueante para monitorear sesión."""
    global ACCION_GLOBAL, STOP_AUDIO_FLAG, SKIP_SONG_FLAG
    
    if not os.path.exists(file_path):
        logging.error("No se encontró el archivo de audio: %s", file_path)
        return None
    
    logging.info("Reproduciendo: %s", file_path)
    
    is_prelogin = not has_pulse_or_pipewire()
    
    # Construir comando mpv
    cmd = ["/usr/bin/mpv", "--no-video", "--really-quiet", "--volume=130", "--speed=1.0"]
    
    # Obtener el target de la configuración si existe
    config = load_config()
    audio_target = config.get("audio_target", "")
    
    if is_prelogin:
        cmd.extend(["--ao=alsa"])
        if audio_target:
            cmd.extend([f"--audio-device={audio_target}"])
        logging.info("Usando salida ALSA (pre-login) en dispositivo: %s", audio_target or "default")
        wait_for_alsa_ready()
    
    if duration:
        cmd.append(f"--length={duration}")
    cmd.append(file_path)
    
    env = os.environ.copy()
    uid = os.getuid()
    env["XDG_RUNTIME_DIR"] = f"/run/user/{uid}"

    process = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, env=env)
    
    # Bucle de espera inteligente
    while process.poll() is None:
        # Si el monitor de UI detectó una acción de parada, matamos el audio inmediatamente
        if ACCION_GLOBAL in ["DETENER"] or (ACCION_GLOBAL and "APLAZAR" in ACCION_GLOBAL) or STOP_AUDIO_FLAG:
            logging.info("Parando audio por requerimiento del usuario (STOP/APLAZAR).")
            process.terminate()
            return ACCION_GLOBAL
            
        if SKIP_SONG_FLAG:
            logging.info("Saltando audio actual por requerimiento del usuario (SKIP).")
            process.terminate()
            return "SKIP"
        
        time.sleep(0.5)
        
    return None
def monitor_ui_loop(is_test_mode):
    """Hilo secundario para monitorear sesión y mostrar ventana sin bloquear audio."""
    global ACCION_GLOBAL, INTERACCION_FINALIZADA, MONITOR_UI_ACTIVO, STOP_AUDIO_FLAG, SKIP_SONG_FLAG
    
    logging.info("Monitor de UI iniciado.")
    while MONITOR_UI_ACTIVO:
        # Siempre verificar si hay sesión para mostrar la ventana si no se interactuó
        if is_session_active() and not INTERACCION_FINALIZADA:
            accion = show_stop_window()
            if accion == "DETENER":
                ACCION_GLOBAL = "DETENER"
                STOP_AUDIO_FLAG = True
                MONITOR_UI_ACTIVO = False
                break
            elif accion == "SALTAR":
                SKIP_SONG_FLAG = True
                # No marcamos INTERACCION_FINALIZADA para que la ventana pueda reaparecer en los audios
                # Pero damos un pequeño margen para que el audio actual se detenga
                time.sleep(1)
            elif accion and accion.startswith("APLAZAR:"):
                ACCION_GLOBAL = accion
                STOP_AUDIO_FLAG = True
                MONITOR_UI_ACTIVO = False
                break
            elif accion == "CONTINUAR":
                INTERACCION_FINALIZADA = True
                # La ventana se cierra y el flag permite que el audio siga
                logging.info("Usuario eligió CONTINUAR. Audio sigue en curso.")
        
        # Polling mucho más frecuente para que aparezca "instante" al detectar login
        time.sleep(0.3)

def get_playlist(song_path):
    """Si song_path es un directorio, devuelve lista de archivos de audio ordenados.
    Si es un archivo, devuelve [song_path]. Si está vacío, devuelve []."""
    if not song_path or not isinstance(song_path, str) or not song_path.strip():
        return []
    if os.path.isdir(song_path):
        audio_exts = ('.mp3', '.wav', '.flac', '.ogg', '.m4a', '.aac', '.wma')
        files = sorted(
            os.path.join(song_path, f) for f in os.listdir(song_path)
            if f.lower().endswith(audio_exts)
        )
        logging.info("Playlist desde carpeta %s: %d canciones", song_path, len(files))
        return files
    if os.path.isfile(song_path):
        return [song_path]
    return []

def generate_voice(texto, piper_exe, piper_model, output_wav):
    if not texto or not isinstance(texto, str) or not texto.strip():
        logging.info("Texto vacío ignorado para generación de voz.")
        return False
    if not os.path.exists(piper_exe) or not os.path.exists(piper_model):
        logging.error("Piper o el modelo no están configurados correctamente.")
        return False
    
    logging.info("Generando voz para: '%s'", texto)
    # Forma más segura de pasar el texto sin shell=True
    try:
        cmd = [piper_exe, "--model", piper_model, "--output_file", output_wav, "--length_scale", "1.35", "--sentence_silence", "0.4"]
        subprocess.run(cmd, input=texto.encode('utf-8'), capture_output=True, check=True)
        return True
    except subprocess.CalledProcessError as e:
        logging.error("Error ejecutando Piper: %s", e.stderr.decode() if e.stderr else str(e))
        return False
    except Exception as e:
        logging.error("Error inesperado generando voz: %s", e)
        return False

def run_alarm(config, intro_song, textos, piper_exe, piper_model, msg_wav, is_test=False, allow_zenity=True, force_volume=True):
    """Ejecuta una iteración completa de la alarma. Retorna la acción del usuario si interactuó."""
    if force_volume:
        set_system_volume(force_if_active=True) 
    
    # Iniciar monitor de UI en segundo plano si no está ya activo
    global MONITOR_UI_ACTIVO, ACCION_GLOBAL, STOP_AUDIO_FLAG, SKIP_SONG_FLAG
    if not MONITOR_UI_ACTIVO:
        MONITOR_UI_ACTIVO = True
        STOP_AUDIO_FLAG = False
        SKIP_SONG_FLAG = False
        ui_thread = threading.Thread(target=monitor_ui_loop, args=(is_test,), daemon=True)
        ui_thread.start()

    # Reproducir canción(es) - soporta archivo individual o carpeta con playlist
    playlist = get_playlist(intro_song)
    for song in playlist:
        if ACCION_GLOBAL or STOP_AUDIO_FLAG:
            return ACCION_GLOBAL
        logging.info("Iniciando reproducción: %s", song)
        SKIP_SONG_FLAG = False 
        duracion = 8 if is_test else None
        res = play_audio(song, duration=duracion, is_test_mode=is_test)
        
        if res == "SKIP":
            logging.info("Canción saltada, procediendo a la siguiente.")
            SKIP_SONG_FLAG = False
            continue
        elif res or ACCION_GLOBAL or STOP_AUDIO_FLAG: 
            return res or ACCION_GLOBAL
        
        time.sleep(1)
    
    # Asegurar que textos sea una lista
    textos_lista = textos if isinstance(textos, list) else ([textos] if textos else [])

    # Generar y reproducir voz(es)
    for i, texto in enumerate(textos_lista):
        if ACCION_GLOBAL or STOP_AUDIO_FLAG: return ACCION_GLOBAL
        # Si se activó SKIP durante un mensaje anterior, lo reseteamos para el siguiente
        # o lo mantenemos si el usuario quiere saltar TODOS los audios? 
        # Por ahora, SKIP en un audio salta el actual.
        SKIP_SONG_FLAG = False 
        
        logging.info("Mensaje %d/%d: '%s'", i+1, len(textos_lista), texto)
        if generate_voice(texto, piper_exe, piper_model, msg_wav):
            res = play_audio(msg_wav, is_test_mode=is_test)
            if res == "SKIP":
                continue # Saltar al siguiente mensaje
            if res or ACCION_GLOBAL or STOP_AUDIO_FLAG: return res or ACCION_GLOBAL
            time.sleep(0.5)
            
    return None

def main():
    import sys
    is_test = "--test" in sys.argv
    is_quick_test = "--quick-test" in sys.argv
    is_voice_only = "--voice-only" in sys.argv
    test_text_idx = sys.argv.index("--test-text") + 1 if "--test-text" in sys.argv else -1
    custom_test_text = sys.argv[test_text_idx] if test_text_idx > 0 and test_text_idx < len(sys.argv) else None
    
    if is_test or custom_test_text or is_quick_test:
        logging.info("=== MODO PRUEBA ACTIVADO ===")
        
    # === PREVENIR DOBLE EJECUCIÓN ===
    lock_file = os.path.expanduser("~/.sentinel_lock")
    lock_fp = open(lock_file, 'w')
    try:
        fcntl.lockf(lock_fp, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except IOError:
        if not (is_test or custom_test_text or is_quick_test):
            logging.info("Otra instancia de Sentinel ya está corriendo. Saliendo para evitar doble ejecución.")
            sys.exit(0)
        else:
            logging.info("Otra instancia corriendo, pero permitiendo ejecución de prueba.")
            
    logging.info("=== INICIANDO RUTINA SENTINEL ===")
    
    config = load_config()
    check_license(config)
    
    now_real = datetime.now()
    # Si faltan unos segundos para el minuto completo (ej. 20:34:59), redondear al siguiente
    if now_real.second > 45:
        now = now_real + timedelta(seconds=(60 - now_real.second))
    else:
        now = now_real
        
    dia_semana = str(now.isoweekday())
    fecha_hoy_corta = now.strftime("%d-%m")
    fecha_hoy_larga = now.strftime("%d-%m-%Y")

    msg_wav = os.path.expanduser("~/Música/mensaje_despertador.wav")
    
    textos_semana = config.get("dias", {})
    texto_final = textos_semana.get(dia_semana, "Buen día Dhani, a romperla hoy.")
    
    if is_test:
        texto_final = "Esta es una prueba del sistema Sentinel. El sonido y la voz están funcionando correctamente. ¡Che boludo, que tengas un gran día!"
    
    if custom_test_text:
        texto_final = custom_test_text
    
    intro_song = config.get("default_song", "")
    piper_exe = config.get("piper_exe", "")
    piper_model = config.get("piper_model", "")
    mision_activa = None

    # Revisar Misiones Especiales (solo si no es prueba)
    if not (is_test or custom_test_text or is_quick_test):
        misiones = config.get("misiones_especiales", [])
        mision_encontrada = False
        hora_hoy = now.strftime("%H:%M")
        
        # Margen de tolerancia para ejecuciones de booteo o retrasos de cron
        horas_aceptables = [(now + timedelta(minutes=d)).strftime("%H:%M") for d in range(-2, 3)]
        
        for mision in misiones:
            if isinstance(mision, dict) and mision.get("active"):
                m_hora = mision.get("hora", "")
                match = False
                
                if mision.get("repeat_type") and mision.get("repeat_type") != "UNA_VEZ":
                    if str(now.isoweekday()) in mision.get("repeat_days", []) and (not m_hora or m_hora in horas_aceptables):
                        match = True
                else:
                    if mision.get("fecha") == fecha_hoy_larga and (not m_hora or m_hora in horas_aceptables):
                        match = True
                
                if match:
                    logging.info("¡Misión especial coincidente detectada!")
                    # Si la misión tiene texto propio y no está vacío, usarlo; si no, mantener texto del día
                    if mision.get("text", "").strip():
                        texto_final = mision["text"]
                    else:
                        logging.info("Misión sin texto propio, usando texto del día.")
                    if "song" in mision:
                        # Si la misión tiene su propiedad 'song', se usa. Si es vacía, significa saltar canción.
                        intro_song = mision["song"].strip()
                    if "model" in mision: piper_model = mision["model"]
                    
                    # Guardar referencia a la misión para leer sus repeat settings
                    mision_activa = mision
                    
                    if not mision.get("repeat_type") or mision.get("repeat_type") == "UNA_VEZ":
                        mision["active"] = False
                    
                    mision_encontrada = True
                    break
        if not mision_encontrada:
            mision_activa = None
            default_hora = config.get("default_time", "")
            if not default_hora or default_hora not in horas_aceptables:
                logging.info(f"Fuera de horario de alarmas. (Actual {hora_hoy}, Esperado {default_hora}). Saliendo para evitar falsa alarma en reinicios.")
                # Aun así, intentamos resincronizar por si acaso hubo un cambio
                manager_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sentinel_manager.py")
                subprocess.run(["python3", manager_path, "--sync"], capture_output=True)
                return
            
        if mision_encontrada:
            with open(CONFIG_FILE, "w", encoding="utf-8") as f:
                json.dump(config, f, indent=4)

    # ═══════════════════════════════════════════════════════════════
    # PRIMERA EJECUCIÓN (puede ser pre-login)
    # Armar lista de textos: texto principal + reminder (si tiene)
    # ═══════════════════════════════════════════════════════════════
    reminder_text = ""
    if mision_activa:
        reminder_text = mision_activa.get("repeat_reminder_text", "").strip()
    
    # Lista de textos para la primera ejecución: principal + reminder si no está vacío
    textos_primera = [t for t in [texto_final, reminder_text] if t]
    
    sesion_ya_activa = is_session_active()
    
    # Bandera para tests
    solo_prueba = (is_test or custom_test_text or is_quick_test)
    
    # Reset de bandera global para la primera ejecución
    global INTERACCION_FINALIZADA, ACCION_GLOBAL, STOP_AUDIO_FLAG
    INTERACCION_FINALIZADA = False
    ACCION_GLOBAL = None
    STOP_AUDIO_FLAG = False

    # Ejecutar Alarma
    intro_a_usar = "" if is_voice_only else intro_song
    usuario_accion = run_alarm(config, intro_a_usar, textos_primera, piper_exe, piper_model, msg_wav, 
                               is_test=solo_prueba, allow_zenity=True, force_volume=True)
    
    logging.info("=== RUTINA FINALIZADA (iteración 1) ===")
    
    if usuario_accion == "DETENER":
        logging.info("Usuario detuvo la alarma. Saliendo.")
        return
    elif usuario_accion and usuario_accion.startswith("APLAZAR:"):
        mins = int(usuario_accion.split(":")[1])
        logging.info("Alarma APLAZADA por %d minutos.", mins)
        time.sleep(mins * 60)
        # Continuamos al bucle, que volverá a sonar

    # En modo prueba (--test o --test-text), permitimos continuar al bucle si se desea
    # Si solo es una prueba rápida de audio de un solo paso, podrías usar un flag, 
    # pero aquí permitiremos que sigan si no se detiene explícitamente.
    # Eliminamos el 'return' inmediato para que puedan probar los intervalos.
    if (is_test or custom_test_text) and not is_quick_test:
        logging.info("Modo prueba detectado, continuando hacia el bucle de repeticiones...")
    
    
    # ═══════════════════════════════════════════════════════════════
    # BUCLE DE REPETICIÓN
    # Prioridad de config: misión activa > config global > default
    # --quick-test usa 10 segundos y máximo 2 repeticiones para prueba
    # Todo en SEGUNDOS
    # ═══════════════════════════════════════════════════════════════
    if is_quick_test:
        intervalo_segundos = 10
        MAX_REPETICIONES = 2
        logging.info("=== QUICK-TEST: intervalo=%ds, max_rep=%d ===", intervalo_segundos, MAX_REPETICIONES)
    else:
        # Leer de la misión activa si tiene valores propios, sino del config global
        if not is_test and mision_activa:
            intervalo_segundos = int(mision_activa.get("repeat_interval_sec", 
                                    config.get("repeat_interval_sec", 180)))
            MAX_REPETICIONES = int(mision_activa.get("repeat_max_count", 
                                  config.get("repeat_max_count", 20)))
        else:
            intervalo_segundos = int(config.get("repeat_interval_sec", 180))
            MAX_REPETICIONES = int(config.get("repeat_max_count", 20))
        logging.info("Intervalo de repetición: %d segundos, máx repeticiones: %d", intervalo_segundos, MAX_REPETICIONES)
    
    repeticion = 1
    
    while repeticion < MAX_REPETICIONES:
        # Reset de interacción para cada ciclo de repetición
        INTERACCION_FINALIZADA = False
        
        logging.info("Esperando %d segundos para repetir... (rep %d/%d)", 
                      intervalo_segundos, repeticion, MAX_REPETICIONES)
        
        # Bucle de espera que monitorea login
        espera_acumulada = 0
        while espera_acumulada < intervalo_segundos:
            # Si el usuario ya interactuó en el monitor de fondo
            if ACCION_GLOBAL == "DETENER":
                logging.info("Usuario detuvo la alarma durante la espera (monitor).")
                return
            elif ACCION_GLOBAL and ACCION_GLOBAL.startswith("APLAZAR:"):
                mins = int(ACCION_GLOBAL.split(":")[1])
                logging.info("Aplazando %d min (monitor).", mins)
                # Reiniciar estado para el próximo ciclo tras espera
                ACCION_GLOBAL = None
                STOP_AUDIO_FLAG = False
                time.sleep(mins * 60)
                espera_acumulada = 0
                continue
            
            time.sleep(1)
            espera_acumulada += 1
        
        repeticion += 1
        logging.info("=== REPITIENDO ALARMA (iteración %d) ===", repeticion)
        
        textos_repeticion = [t for t in [texto_final, reminder_text] if t]
        
        # Resetear flags para el nuevo ciclo de repetición
        # Si el usuario puso CONTINUAR, INTERACCION_FINALIZADA ya es True y no volverá a salir la ventana
        # Si queremos que SALGA en cada repetición si sigue ignorándolo, reseteamos INTERACCION_FINALIZADA.
        # El usuario pidió que la ventana aparezca "apenas detecte sesión", 
        # así que si ya la detectó y dijo CONTINUAR, a lo mejor no quiere verla cada 6 segundos.
        # Pero resetearemos ACCION_GLOBAL y STOP_AUDIO_FLAG para que suene.
        ACCION_GLOBAL = None
        STOP_AUDIO_FLAG = False
        
        # En repeticiones, forzar volumen siempre para asegurar que se escuche
        accion = run_alarm(config, intro_song, textos_repeticion, piper_exe, piper_model, msg_wav,
                  is_test=solo_prueba, allow_zenity=True, force_volume=True)
        
        if accion == "DETENER":
            logging.info("Usuario detuvo la alarma. Saliendo.")
            return
        elif accion and accion.startswith("APLAZAR:"):
            mins = int(accion.split(":")[1])
            logging.info("Alarma APLAZADA por %d minutos.", mins)
            time.sleep(mins * 60)
            continue

    logging.info("=== Se alcanzó el máximo de repeticiones (%d). Fin de la alarma. ===", MAX_REPETICIONES)
    
    # === RE-PROGRAMAR PRÓXIMA ALARMA ===
    # Llamamos al manager con --sync para que calcule y programe el siguiente encendido
    if not (is_test or custom_test_text or is_quick_test):
        logging.info("Resincronizando despertador para la próxima misión...")
        manager_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sentinel_manager.py")
        subprocess.run(["python3", manager_path, "--sync"], capture_output=True)

if __name__ == "__main__":
    main()
