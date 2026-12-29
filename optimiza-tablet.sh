#!/usr/bin/env bash
# optimiza-tablet.sh
# Copyright (C) 2026 latchdrift
# Licencia GPL-3.0-or-later. Sin garantia. https://www.gnu.org/licenses/
BK="$HOME/.optimiza-tablet.bak"
DIAG="$HOME/diagnostico-tablet.txt"
VERSION=1.1.1
URL="https://raw.githubusercontent.com/latchdrift/optimiza-tablet/main/optimiza-tablet.sh"
BIN="${PREFIX:-/data/data/com.termux/files/usr}/bin"
WAIT=60
DESK="com.zui.desktoplauncher"
INV=273564678
PF="$HOME/.optimiza-tablet.perfil"
PFC="$HOME/storage/downloads/optimiza-perfil.txt"
OPENED=0
CONF=0
L11=" 2) Restaurar configuracion guardada"
MENU=(
  "# OPTIMIZACION AUTOMATICA"
  " 1) Consejo de rendimiento: analiza y aplica"
  "$L11"
  " 3) Guardar configuracion actual"
  "# MEJORAS MANUALES"
  " 4) Animaciones y efectos"
  " 5) Bajar resolucion"
  " 6) Tamano de textos y botones"
  " 7) Iconos del escritorio PC"
  " 8) Optimizar apps"
  "# INFORMACION"
  " 9) Diagnostico"
  "10) Medir ganancia real"
  "# SISTEMA"
  "11) Comando optimiza"
  "12) Reiniciar tablet"
  "13) Deshacer todo"
  "14) Buscar actualizacion del script"
  " 0) Salir"
)
PEND=0

die() { echo "ERROR: $*" >&2; exit 1; }
sh_() { adb -s "$SER" shell "$@" </dev/null 2>/dev/null | tr -d '\r'; }
yes_() { local r=""; read -r -p "$1 (s/n): " r; [[ "$r" =~ ^[sSyY] ]]; }

device() { adb devices 2>/dev/null | tr -d '\r' | awk 'NR>1 && $2=="device"{print $1; exit}'; }

local_set() { env -u LD_PRELOAD -u LD_LIBRARY_PATH "${SETTINGS_BIN:-/system/bin/settings}" "$@" 2>/dev/null </dev/null | tr -d '\r'; }

wifi_on() {
  [ "$(local_set get global adb_wifi_enabled)" = 1 ] && return 0
  local_set put global adb_wifi_enabled 1 >/dev/null
  local i
  for i in 1 2 3 4 5 6 7 8; do
    sleep 1
    [ "$(local_set get global adb_wifi_enabled)" = 1 ] && { OPENED=1; sleep 2; return 0; }
  done
  return 1
}

find_port() {
  local p
  SER=$(device); [ -z "$SER" ] || return 0
  echo "Buscando puerto..."
  for ((p=30000; p<61000; p++)); do
    { : >"/dev/tcp/127.0.0.1/$p"; } 2>/dev/null || continue
    timeout 6 adb connect "localhost:$p" >/dev/null 2>&1 </dev/null
    SER=$(device)
    [ -z "$SER" ] || return 0
    adb disconnect "localhost:$p" >/dev/null 2>&1 </dev/null
  done
  return 1
}

finish() {
  if [ "$OPENED" = 1 ] && [ "$PEND" = 0 ]; then
    timeout 6 adb disconnect >/dev/null 2>&1 </dev/null
    local_set put global adb_wifi_enabled 0 >/dev/null
    echo "Depuracion inalambrica apagada."
  fi
}

pair_() {
  local p
  echo "En Depuracion inalambrica toca 'Vincular dispositivo con codigo'."
  read -r -p "Puerto de esa ventana: " p
  [[ "$p" =~ ^[0-9]+$ ]] || die "puerto invalido"
  adb pair "localhost:$p" || die "no se pudo vincular"
  sleep 2
}

connect() {
  command -v adb >/dev/null || die "falta adb. Ejecuta: pkg install android-tools"
  adb start-server >/dev/null 2>&1
  SER=$(device)
  if [ -z "$SER" ]; then
    if ! wifi_on; then
      read -r -p "Enciende Depuracion inalambrica y pulsa Enter: " _
    fi
    if ! find_port; then
      if yes_ "No pude conectar. Vincular de nuevo?"; then pair_; find_port; fi
    fi
  fi
  [ -n "$SER" ] || die "sin conexion"
  MODEL=$(sh_ getprop ro.product.model)
  echo "Conectado: $MODEL"
  case "$MODEL" in
    TB361*) ;;
    *) yes_ "El modelo no es TB361. Continuar?" || exit 1 ;;
  esac
}

KEYS="window_animation_scale transition_animation_scale animator_duration_scale disable_window_blurs"

override() { sh_ wm "$1" | awk -F': ' '/Override/{print $2}'; }
physical() { sh_ wm "$1" | awk -F': ' '/Physical/{print $2}'; }

backup() {
  [ -s "$BK" ] && return
  local k v
  {
    for k in $KEYS; do v=$(sh_ settings get global "$k"); echo "$k=${v:-null}"; done
    echo "size=$(override size)"
    echo "density=$(override density)"
  } > "$BK.tmp" && mv "$BK.tmp" "$BK"
}
saved() { sed -n "s/^$1=//p" "$BK" 2>/dev/null; }

basics() {
  backup
  local k
  for k in window_animation_scale transition_animation_scale animator_duration_scale; do
    sh_ settings put global "$k" 0.5
  done
  sh_ settings put global disable_window_blurs 1
  if [ "$(sh_ settings get global low_power)" = "1" ]; then
    sh_ cmd power set-mode 0
    echo "Ahorro de energia desactivado."
  fi
  echo "Animaciones: $(sh_ settings get global window_animation_scale)"
  CONF=1
}

compile() {
  echo "Optimizando apps. Tarda varios minutos, no cierres Termux..."
  sh_ cmd package compile -m speed-profile -a | tail -n 1
  sh_ getprop ro.build.display.id > "$HOME/.optimiza-tablet.apps"
}

apply_() {
  local r="" tok="/data/local/tmp/opt_ok_$$_$RANDOM"
  sh_ "nohup sh -c 'sleep $WAIT; if [ -f $tok ]; then rm $tok; else $2; fi' >/dev/null 2>&1 &"
  PEND=1; CONF=0
  sh_ "$1" >/dev/null
  echo "Si no confirmas en $((WAIT-5)) segundos, vuelve sola a la anterior."
  read -r -t $((WAIT-5)) -p "Se ve bien? (s/n): " r
  if [[ "$r" =~ ^[sSyY] ]]; then
    sh_ touch "$tok"; CONF=1; echo "Guardado."
  else
    sh_ "$2" >/dev/null; sh_ touch "$tok"; echo; echo "Valor anterior restaurado."
  fi
  PEND=0
}

icon_now() {
  local out
  out=$(sh_ dumpsys platform_compat | grep -F "$DESK=true")
  echo "$out" | grep -q "ChangeId($INV;" || { echo 100; return; }
  out=$(echo "$out" | sed -n 's/.*name=DOWNSCALE_\([0-9]*\);.*/\1/p' | sort -n | tail -n 1)
  echo "${out:-100}"
}

icon_cmd() {
  local id
  case "$1" in
    90) id=182811243 ;; 80) id=176926753 ;; 70) id=176926829 ;; 60) id=176926771 ;;
    *) echo "am compat reset-all $DESK"; return ;;
  esac
  echo "am compat reset-all --no-kill $DESK; am compat enable --no-kill $id $DESK; am compat enable $INV $DESK"
}

icons() {
  local cur t o
  [ -n "$(sh_ pm path $DESK)" ] || { echo "No esta el escritorio del modo PC."; return; }
  while true; do
    cur=$(icon_now)
    echo
    echo "Iconos del escritorio PC: $cur%"
    echo "a) Original"
    echo "b) 90%"
    echo "c) 80%"
    echo "d) 70%"
    echo "e) 60%"
    echo "v) Volver"
    read -r -p "Tamano: " o || return
    case "$o" in
      a) t=100 ;; b) t=90 ;; c) t=80 ;; d) t=70 ;; e) t=60 ;;
      v) return ;;
      *) echo "Opcion invalida"; continue ;;
    esac
    [ "$t" != "$cur" ] || { echo "Ya esta en $t%."; continue; }
    apply_ "$(icon_cmd "$t")" "$(icon_cmd "$cur")"; keep
  done
}

state() {
  local k
  for k in $KEYS; do echo "$k=$(sh_ settings get global "$k")"; done
  echo "size=$(override size)"
  echo "density=$(override density)"
  echo "icons=$(icon_now)"
}

valid_profile() {
  [ -s "$1" ] || return 1
  ! grep -qvE '^((window_animation_scale|transition_animation_scale|animator_duration_scale)=(null|[0-9]+(\.[0-9]+)?)|disable_window_blurs=(null|0|1)|size=([0-9]{3,4}x[0-9]{3,4})?|density=([0-9]{2,3})?|icons=(100|90|80|70|60)|build=[A-Za-z0-9._ -]*)$' "$1" &&
    [ "$(cut -d= -f1 "$1" | sort -u | wc -l)" = 8 ]
}

save_profile() {
  { state; echo "build=$(sh_ getprop ro.build.display.id)"; } > "$PF.tmp"
  valid_profile "$PF.tmp" || { rm -f "$PF.tmp"; echo "No pude guardar la configuracion."; return 1; }
  mv "$PF.tmp" "$PF"; rm -f "$PF.off"
  [ -d "$HOME/storage/downloads" ] && cp "$PF" "$PFC" 2>/dev/null
  return 0
}

show_profile() {
  local v
  v=$(sed -n 's/^size=//p' "$1"); echo "  Resolucion: ${v:-original}"
  v=$(sed -n 's/^density=//p' "$1"); echo "  Densidad: ${v:-original}"
  echo "  Iconos del escritorio PC: $(sed -n 's/^icons=//p' "$1")%"
  echo "  Animaciones: $(sed -n 's/^window_animation_scale=//p' "$1")"
}

screen_cmd() {
  echo "wm size ${1:-reset}; wm density ${2:-reset}"
}

restore() {
  local f="$1" now k v c cmd undo ws wd wi cs cd ci
  now=$(state)
  if [ "$now" = "$(grep -v '^build=' "$f")" ]; then echo "Todo esta como lo guardaste."; return 0; fi
  backup
  echo "Restaurando tu configuracion:"; show_profile "$f"
  for k in $KEYS; do
    v=$(sed -n "s/^$k=//p" "$f"); c=$(echo "$now" | sed -n "s/^$k=//p")
    [ "$v" = "$c" ] && continue
    if [ "$v" = null ]; then sh_ settings delete global "$k" >/dev/null; else sh_ settings put global "$k" "$v"; fi
  done
  ws=$(sed -n 's/^size=//p' "$f"); wd=$(sed -n 's/^density=//p' "$f"); wi=$(sed -n 's/^icons=//p' "$f")
  cs=$(echo "$now" | sed -n 's/^size=//p'); cd=$(echo "$now" | sed -n 's/^density=//p'); ci=$(echo "$now" | sed -n 's/^icons=//p')
  cmd=""; undo=""
  if [ "$ws/$wd" != "$cs/$cd" ]; then cmd=$(screen_cmd "$ws" "$wd"); undo=$(screen_cmd "$cs" "$cd"); fi
  if [ "$wi" != "$ci" ]; then cmd="${cmd:+$cmd; }$(icon_cmd "$wi")"; undo="${undo:+$undo; }$(icon_cmd "$ci")"; fi
  if [ -n "$cmd" ]; then
    apply_ "$cmd" "$undo"
    [ "$CONF" = 1 ] || return 1
  fi
  if [ "$(state)" = "$(grep -v '^build=' "$f")" ]; then echo "Todo quedo como lo guardaste."; return 0; fi
  echo "Ojo: la tablet no acepto alguno de los ajustes. Usa la opcion 9 para revisar."
  return 1
}

check_profile() {
  local old new
  [ ! -f "$PF.off" ] || { echo "Configuracion guardada en pausa. Opcion 2 para restaurarla."; return; }
  if ! valid_profile "$PF" && valid_profile "$PFC"; then
    if yes_ "Encontre una copia de tu configuracion en Descargas. Usarla?"; then cp "$PFC" "$PF"; fi
  fi
  if ! valid_profile "$PF"; then
    if [ -n "$(override size)" ]; then
      save_profile && { echo "Configuracion actual guardada:"; show_profile "$PF"; }
    fi
    return
  fi
  old=$(sed -n 's/^build=//p' "$PF"); new=$(sh_ getprop ro.build.display.id)
  [ "$old" = "$new" ] || echo "Android se actualizo: $new"
  if restore "$PF" && [ "$old" != "$new" ]; then
    save_profile
    if yes_ "Optimizar apps ahora? Tarda varios minutos"; then compile; fi
  fi
}

saved_file() {
  if valid_profile "$PF"; then echo "$PF"; elif valid_profile "$PF.off"; then echo "$PF.off"; fi
}

save_ask() {
  local f
  f=$(saved_file)
  if [ -n "$f" ]; then
    if [ "$(state)" = "$(grep -v '^build=' "$f")" ]; then
      save_profile && echo "La configuracion actual ya es la que tienes guardada."
      return
    fi
    echo "ATENCION: ya hay una configuracion guardada ($(date -r "$f" '+%d/%m/%Y %H:%M')):"
    show_profile "$f"
    echo "La actual es:"
    state > "$PF.now"; show_profile "$PF.now"; rm -f "$PF.now"
    yes_ "Seguro que quieres reemplazar la guardada?" || { echo "No se cambio nada."; return; }
  fi
  save_profile && { echo "Configuracion guardada:"; show_profile "$PF"; }
}

keep() {
  if [ "$CONF" = 1 ] && [ ! -f "$PF.off" ]; then
    if ! valid_profile "$PF"; then save_profile
    elif [ "$(state)" != "$(grep -v '^build=' "$PF")" ]; then
      if yes_ "Actualizar tu configuracion guardada con este cambio?"; then save_profile
      else echo "Sigue la guardada. La proxima vez que abras optimiza se restaura."; fi
    fi
  fi
  CONF=0
}

ver_of() { sed -n 's/^VERSION=\([0-9.]*\)$/\1/p' "$1" 2>/dev/null | head -n 1; }

newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n 1)" = "$1" ]; }

cmd_status() {
  if [ ! -x "$BIN/optimiza" ]; then echo "(no instalado: elige 11)"
  elif ! cmp -s <(tail -n +2 "$0") <(tail -n +2 "$BIN/optimiza"); then echo "(hay otra version instalada: elige 11)"
  else echo "(instalado: solo escribe optimiza)"; fi
}

install_cmd() {
  { echo "#!$BIN/bash"; tail -n +2 "$1"; } > "$BIN/optimiza.tmp" && chmod 700 "$BIN/optimiza.tmp" && mv "$BIN/optimiza.tmp" "$BIN/optimiza"
}

update() {
  local tmp="$HOME/.optimiza-nueva.sh" new r=""
  command -v curl >/dev/null || { echo "Falta curl. Ejecuta: pkg install curl"; return; }
  echo "Version actual: $VERSION. Buscando..."
  if ! curl -fsSL --proto '=https' --max-time 30 -o "$tmp" "$URL"; then
    rm -f "$tmp"; echo "No pude descargar la ultima version. Revisa el internet o si el proyecto esta publicado."; return
  fi
  new=$(ver_of "$tmp")
  if [ -z "$new" ] || [ "$(sed -n 2p "$tmp")" != "# optimiza-tablet.sh" ] || ! bash -n "$tmp" 2>/dev/null; then
    rm -f "$tmp"; echo "La descarga no es valida. No se cambio nada."; return
  fi
  if ! newer "$new" "$VERSION"; then rm -f "$tmp"; echo "Ya tienes la ultima version."; return; fi
  echo "Hay una version nueva: $new"
  if yes_ "Instalarla?"; then
    [ -f "$BIN/optimiza" ] && cp "$BIN/optimiza" "$HOME/.optimiza-anterior.sh"
    if install_cmd "$tmp"; then
      rm -f "$tmp"; echo "Version $new instalada. Escribe: optimiza"; exit 0
    fi
    echo "No se pudo instalar."
  fi
  rm -f "$tmp"
}

FACE=(
  "              \033[0;38;5;229m8888\033[0;38;5;172m::::::::\033[0m"
  "         \033[0;38;5;229m888888888888\033[0;38;5;220m8888\033[0;38;5;172m::::::\033[0m"
  "      \033[0;38;5;229m88888888888888888\033[0;38;5;220m8888888\033[0;38;5;172m::::\033[0m"
  "    \033[0;38;5;229m88888888888888888888\033[0;38;5;220m88888888\033[0;38;5;214mo\033[0;38;5;172m:::\033[0m"
  "   \033[0;38;5;229m888888888888888888888\033[0;38;5;220m88888888\033[0;38;5;214moo\033[0;38;5;172m:::\033[0m"
  "  \033[0;38;5;229m8888888888888888888888\033[0;38;5;220m88888888\033[0;38;5;214moooo\033[0;38;5;172m::\033[0m"
  "\033[0;38;5;240m@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@\033[0m"
  "\033[0;38;5;172m:::\033[0;38;5;220m8\033[0;38;5;229m8\033[0;38;5;240m@@@@\033[0;1;97m///\033[0;38;5;240m@@@@@@@\033[0;38;5;229m88\033[0;38;5;240m@@@@@\033[0;1;97m//\033[0;38;5;240m@@@@@@@\033[0;38;5;214moo\033[0;38;5;172m:::\033[0m"
  "\033[0;38;5;172m::\033[0;38;5;220m888\033[0;38;5;240m@@@\033[0;1;97m//\033[0;38;5;240m@@@@@@@@\033[0;38;5;229m888\033[0;38;5;220m8\033[0;38;5;240m@@\033[0;1;97m///\033[0;38;5;240m@@@@@@@@\033[0;38;5;214mooo\033[0;38;5;172m::\033[0m"
  "\033[0;38;5;172m::\033[0;38;5;220m8888\033[0;1;97m//\033[0;38;5;240m@@@@@@@@@\033[0;38;5;220m888888\033[0;1;97m//\033[0;38;5;240m@@@@@@@@@\033[0;38;5;214mooo\033[0;38;5;172m:::\033[0m"
  "\033[0;38;5;172m:::\033[0;38;5;220m888888888888888888888888\033[0;38;5;214mooooooooo\033[0;38;5;172m::::\033[0m"
  " \033[0;38;5;172m::\033[0;38;5;220m8888888888888888888888\033[0;38;5;214moooooooooo\033[0;38;5;172m::::\033[0m"
  "  \033[0;38;5;172m::\033[0;38;5;220m88888\033[0;38;5;94m###\033[0;38;5;220m8888888888\033[0;38;5;214moooooo\033[0;38;5;94m###\033[0;38;5;214moo\033[0;38;5;172m:::::\033[0m"
  "   \033[0;38;5;172m:::\033[0;38;5;214mooooo\033[0;38;5;94m###\033[0;38;5;220m88\033[0;38;5;214moooooooooo\033[0;38;5;94m###\033[0;38;5;214moo\033[0;38;5;172m::::::\033[0m"
  "    \033[0;38;5;172m:::\033[0;38;5;214mooooooo\033[0;38;5;94m############\033[0;38;5;214mooo\033[0;38;5;172m:::::::\033[0m"
  "      \033[0;38;5;172m::::\033[0;38;5;214mooooooooooooooo\033[0;38;5;172m:::::::::\033[0m"
  "         \033[0;38;5;172m:::::\033[0;38;5;214mooooo\033[0;38;5;172m::::::::::::\033[0m"
  "             \033[0;38;5;172m::::::::::::::\033[0m"
)
FACE_S=(
  "        \033[0;38;5;229m88888\033[0;38;5;172m:::::::\033[0m"
  "     \033[0;38;5;229m88888888888\033[0;38;5;220m8888\033[0;38;5;172m:::\033[0m"
  "   \033[0;38;5;229m88888888888888\033[0;38;5;220m88888\033[0;38;5;214mo\033[0;38;5;172m::\033[0m"
  " \033[0;38;5;229m8888888888888888\033[0;38;5;220m88888\033[0;38;5;214mooo\033[0;38;5;172m::\033[0m"
  "\033[0;38;5;240m@@@@@@@\033[0;1;97m/\033[0;38;5;240m@@@@@@@@@@@\033[0;1;97m/\033[0;38;5;240m@@@@@@@@\033[0m"
  "\033[0;38;5;172m::\033[0;38;5;220m8\033[0;38;5;240m@@@\033[0;1;97m/\033[0;38;5;240m@@@@@@\033[0;38;5;229m88\033[0;38;5;240m@@\033[0;1;97m//\033[0;38;5;240m@@@@@@\033[0;38;5;214mo\033[0;38;5;172m::\033[0m"
  "\033[0;38;5;172m::\033[0;38;5;220m888\033[0;1;97m/\033[0;38;5;240m@@@@@@\033[0;38;5;220m8888\033[0;1;97m/\033[0;38;5;240m@@@@@@@\033[0;38;5;214moo\033[0;38;5;172m::\033[0m"
  "\033[0;38;5;172m::\033[0;38;5;220m8888888888888888\033[0;38;5;214mooooooo\033[0;38;5;172m:::\033[0m"
  " \033[0;38;5;172m::\033[0;38;5;220m888\033[0;38;5;94m###\033[0;38;5;220m888888\033[0;38;5;214moooo\033[0;38;5;94m##\033[0;38;5;214moo\033[0;38;5;172m::::\033[0m"
  "   \033[0;38;5;172m::\033[0;38;5;214moooo\033[0;38;5;94m####\033[0;38;5;214moo\033[0;38;5;94m####\033[0;38;5;214moo\033[0;38;5;172m::::\033[0m"
  "     \033[0;38;5;172m::\033[0;38;5;214moooooooooo\033[0;38;5;172m::::::\033[0m"
  "        \033[0;38;5;172m::::::::::::\033[0m"
)

show_face() {
  local l rows cols pad="    "
  [ -t 1 ] || return
  read -r rows cols < <(stty size 2>/dev/null)
  num "$rows" && num "$cols" && [ "$cols" -ge 46 ] || return
  echo
  if [ "$rows" -ge 46 ]; then for l in "${FACE[@]}"; do printf '%b\n' "$pad$l"; done
  else for l in "${FACE_S[@]}"; do printf '%b\n' "$pad      $l"; done; fi
  echo
}

pause() {
  [ -t 0 ] && [ -t 1 ] || return
  read -r -p "Pulsa Enter para volver al menu " _
  printf '\033[H\033[2J'
}

show_menu() {
  local l
  for l in "${MENU[@]}"; do
    [ "$l" = "11) Comando optimiza" ] && l="$l $(cmd_status)"
    if [ "${l:0:1}" = "#" ]; then
      if [ -t 1 ]; then printf '\033[1;36m%s\033[0m\n' "${l:2}"; else echo "${l:2}"; fi
    else echo "$l"; fi
  done
}

ask_option() {
  local on=1 n up=0 rows cols
  for ((n=0; n<${#MENU[@]}; n++)); do [ "${MENU[$n]}" = "$L11" ] && up=$((${#MENU[@]}-n)); done
  o=""
  if [ -z "$(saved_file)" ] || [ ! -t 0 ] || [ ! -t 1 ]; then read -r -p "Opcion: " o; return; fi
  printf 'Opcion: '
  for ((n=0; n<200; n++)); do
    read -r rows cols < <(stty size 2>/dev/null)
    if num "$rows" && num "$cols" && [ "$rows" -gt "$((up+1))" ] && [ "$cols" -ge 62 ]; then
      if [ "$on" = 1 ]; then printf '\0337\033[%dA\r\033[1;7;32m%s\033[0m\0338' "$up" "$L11"
      else printf '\0337\033[%dA\r\033[1;32m%s\033[0m\0338' "$up" "$L11"; fi
    fi
    on=$((1-on))
    read -r -t 0.6 o && return 0
    [ $? -gt 128 ] || return 1
  done
  read -r o
}

reminder() {
  local rc="$HOME/.bashrc"
  touch "$rc"
  sed -i '/^# optimiza inicio$/,/^# optimiza fin$/d' "$rc"
  cat >> "$rc" <<'RC'
# optimiza inicio
if [ -f "$HOME/.optimiza-tablet.perfil" ]; then
  if [ "$(sed -n 's/^build=//p' "$HOME/.optimiza-tablet.perfil")" != "$(getprop ro.build.display.id 2>/dev/null)" ]; then
    printf '\n*** Android se actualizo. Escribe: optimiza ***\n\n'
  else
    printf '\nEscribe optimiza para dejar la tablet como la configuraste.\nEscribe optimiza consejo para analizar el rendimiento.\n\n'
  fi
fi
# optimiza fin
RC
}

scale() {
  backup
  local ps px pw ph ov pd od cur orig sd o t nd
  ps=$(physical size); ov=$(override size); ov=${ov:-$ps}
  pw=${ps%x*}; ph=${ps#*x}
  pd=$(physical density); od=$(override density); od=${od:-$pd}
  sd=$(saved density); sd=${sd:-$pd}
  [[ "$ov" =~ ^[0-9]+x[0-9]+$ && "$ps" =~ ^[0-9]+x[0-9]+$ && "$od" =~ ^[0-9]+$ && "$sd" =~ ^[0-9]+$ ]] || die "no pude leer la pantalla"
  [ "$pw" -le "$ph" ] || pw=$ph
  px=${ov%x*}; [ "$px" -le "${ov#*x}" ] || px=${ov#*x}
  cur=$((px*160/od)); orig=$((pw*160/sd))
  while true; do
    echo
    echo "Ancho actual: $cur dp (mas alto = todo mas pequeno)"
    echo "a) Original ($orig)"
    echo "b) Un poco mas pequeno ($((orig*100/94)))"
    echo "c) Pequeno ($((orig*100/89)))"
    echo "d) Mas pequeno ($((orig*100/83)))"
    echo "e) Muy pequeno ($((orig*100/78)))"
    echo "f) Escribir un valor"
    echo "v) Volver"
    read -r -p "Tamano: " o || return
    case "$o" in
      a) t=$orig ;;
      b) t=$((orig*100/94)) ;;
      c) t=$((orig*100/89)) ;;
      d) t=$((orig*100/83)) ;;
      e) t=$((orig*100/78)) ;;
      f) read -r -p "Valor (600 a 1400): " t
         if ! [[ "$t" =~ ^[1-9][0-9]{2,3}$ ]] || [ "$t" -lt 600 ] || [ "$t" -gt 1400 ]; then echo "Valor invalido"; continue; fi ;;
      v) return ;;
      *) echo "Opcion invalida"; continue ;;
    esac
    nd=$(((px*160+t/2)/t))
    apply_ "wm density $nd" "wm density $od"; keep
    od=$(override density); od=${od:-$pd}
    cur=$((px*160/od))
  done
}

resolution() {
  backup
  local ps w h d nw nh nd os od
  ps=$(physical size); w=${ps%x*}; h=${ps#*x}
  os=$(override size); od=$(override density)
  d=${od:-$(physical density)}
  [[ "$w" =~ ^[0-9]+$ && "$h" =~ ^[0-9]+$ && "$d" =~ ^[0-9]+$ ]] || die "no pude leer la pantalla"
  nw=$((w*3/4)); nh=$((h*3/4)); nd=$((d*3/4))
  if [ "$os" = "${nw}x${nh}" ]; then echo "Ya esta en $os."; return; fi
  [ -z "$os" ] || die "ya hay otra resolucion ajustada ($os). Usa la opcion 13 primero"
  echo "Pantalla: $ps a ${nw}x${nh}, densidad $d a $nd"
  yes_ "Aplicar?" || return
  apply_ "wm size ${nw}x${nh}; wm density $nd" "wm size reset; wm density ${od:-reset}"
}

diag() {
  {
    echo "== Equipo"; sh_ getprop ro.product.model; sh_ getprop ro.build.version.release; sh_ getprop ro.build.display.id
    echo "== Pantalla"; sh_ wm size; sh_ wm density
    echo "== Memoria"; sh_ cat /proc/meminfo | grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree'
    echo "== Disco"; sh_ df -h /data
    echo "== Temperatura (decimas de grado)"; sh_ dumpsys battery | grep -i temperature
    echo "== CPU"; sh_ top -b -n 1 -m 15
    echo "== RAM por proceso"; sh_ dumpsys meminfo | sed -n '/Total PSS by process/,/^$/p' | head -n 25
    echo "== Escritorio PC"; sh_ dumpsys platform_compat | grep -F "$DESK"
    sh_ dumpsys activity "$DESK" | grep -iE 'icon.*(size|px)|cell.*px|numColumns|numRows|density|dpi' | head -n 40
    echo "== Apps instaladas"; sh_ pm list packages -3 | sort
  } > "$DIAG"
  sed -n '1,/== CPU/p' "$DIAG" | sed '$d'
  if [ -d "$HOME/storage/downloads" ]; then
    cp "$DIAG" "$HOME/storage/downloads/" && echo "Guardado en Descargas: diagnostico-tablet.txt"
  else
    echo "Guardado en $DIAG"
  fi
}

revert() {
  [ -s "$BK" ] || die "no hay respaldo"
  local k v
  for k in $KEYS; do
    v=$(saved "$k")
    if [ "$v" = "null" ]; then sh_ settings delete global "$k" >/dev/null
    else sh_ settings put global "$k" "$v"; fi
  done
  v=$(saved size); sh_ wm size "${v:-reset}"
  v=$(saved density); sh_ wm density "${v:-reset}"
  [ "$(icon_now)" = 100 ] || sh_ "$(icon_cmd 100)" >/dev/null
  rm -f "$BK"
  if [ -f "$PF" ]; then mv "$PF" "$PF.off"; echo "Tu configuracion guardada queda en pausa (opcion 2 para volver)."; fi
  echo "Valores originales restaurados."
}

quick() {
  if [ "$(readlink -f "$0")" != "$(readlink -f "$BIN/optimiza" 2>/dev/null)" ]; then
    install_cmd "$0" || { echo "No se pudo crear el comando."; return; }
  fi
  reminder
  save_ask
  echo "Comando optimiza instalado. Desde ahora solo escribe: optimiza"
  echo "Termux puede encender y apagar la depuracion inalambrica si le das"
  echo "permiso para cambiar ajustes del sistema (WRITE_SECURE_SETTINGS)."
  if yes_ "Dar el permiso?"; then
    sh_ pm grant com.termux android.permission.WRITE_SECURE_SETTINGS
    if sh_ dumpsys package com.termux | grep -q 'WRITE_SECURE_SETTINGS: granted=true'; then
      echo "Permiso activo."
    else
      echo "La tablet no acepto el permiso."
    fi
  else
    sh_ pm revoke com.termux android.permission.WRITE_SECURE_SETTINGS
    echo "Sin permiso: tendras que encenderla a mano."
  fi
}

num() { [[ "$1" =~ ^[0-9]+$ ]]; }
gt() { awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>b)}'; }
rec() { RECS="$RECS $1 "; TREC="$TREC  [$2] $3"$'\n'; }
tip() { TTIP="$TTIP  - $1"$'\n'; }
ok() { TOK="$TOK  - $1"$'\n'; }
has() { [[ "$RECS" == *" $1 "* ]]; }

jank_table() {
  sh_ dumpsys gfxinfo | awk '
    /Graphics info for pid/ { n=$0; sub(/.*\[/,"",n); sub(/\].*/,"",n); t=0; next }
    /^Total frames rendered:/ { t=$4; next }
    /^Janky frames:/ { j=$0; sub(/.*\(/,"",j); sub(/%.*/,"",j); next }
    /^90th percentile:/ { p=$3; sub(/ms.*/,"",p); if (t>=100 && !(n in seen)) { printf "%s %s %d %s\n", j, p, t, n; seen[n]=1 } t=0 }
  ' | sort -rn | head -n 6
}

analyze() {
  local ps os od k v mem tot av sw swf use temp th up hours apps dex tdex slow cmdl hogs jt bad pc ic low hz
  RECS=""; TREC=""; TTIP=""; TOK=""

  ps=$(physical size); os=$(override size); od=$(override density)
  pc=$(sh_ settings get system zui_pc_mode); ic=$(icon_now)
  JANK=$(jank_table)
  jt=$(echo "$JANK" | awk -v d="$DESK" '$4==d{print $1; exit}')
  if [ -z "$os" ] || [ "$os" = "$ps" ]; then
    rec pantalla ALTO "Pantalla a resolucion completa ($ps): bajarla quita 44% de pixeles a la GPU"
    if [ "$pc" = 1 ] && [ "$ic" = 100 ]; then rec iconos AJUSTE "Iconos del escritorio PC a 80%, para que no crezcan al bajar la resolucion"; fi
  else
    ok "Resolucion reducida: $os"
  fi
  if [ "$ic" = 60 ] || [ "$ic" = 70 ]; then
    v=178; [ "$ic" = 70 ] && v=104
    if [ -n "$jt" ] && ! gt "$jt" 5; then ok "Iconos del escritorio al $ic%: el escritorio va fluido, no hace falta cambiarlos"
    else tip "Iconos del escritorio al $ic%: ese escritorio se dibuja con $v% mas pixeles. Al 80% serian 56% (opcion 7)."; fi
  fi

  bad=0
  for k in window_animation_scale transition_animation_scale animator_duration_scale; do
    v=$(sh_ settings get global "$k"); [[ "$v" =~ ^[0-9.]+$ ]] || v=1
    gt "$v" 0.5 && bad=1
  done
  if [ "$bad" = 1 ]; then rec animaciones MEDIO "Animaciones lentas: a 0.5x todo se siente mas rapido"; else ok "Animaciones a 0.5x o menos"; fi
  if [ "$(sh_ settings get global disable_window_blurs)" = 1 ]; then ok "Desenfoques apagados"
  else rec desenfoque BAJO "Desenfoques encendidos: cargan la GPU"; fi

  low=$(sh_ settings get global low_power)
  if [ "$low" = 1 ]; then rec ahorro ALTO "Ahorro de energia activo: limita la CPU"; else ok "Ahorro de energia apagado"; fi

  mem=$(sh_ cat /proc/meminfo)
  tot=$(echo "$mem" | awk '/^MemTotal/{print $2}'); av=$(echo "$mem" | awk '/^MemAvailable/{print $2}')
  sw=$(echo "$mem" | awk '/^SwapTotal/{print $2}'); swf=$(echo "$mem" | awk '/^SwapFree/{print $2}')
  if num "$tot" && num "$av" && [ "$tot" -gt 0 ]; then
    v=$((av*100/tot))
    if [ "$v" -lt 25 ]; then rec memoria MEDIO "Poca RAM disponible ($v%): cerrar procesos en segundo plano"; else ok "RAM disponible: $v%"; fi
    if num "$sw" && num "$swf" && [ "$sw" -gt 0 ]; then
      v=$(((sw-swf)*100/sw)); [ "$v" -lt 60 ] || tip "Swap usada al $v%: reinicia la tablet."
      [ $((sw*100/tot)) -lt 80 ] || tip "La swap es muy grande: revisa si la extension de RAM esta activa y apagala."
    fi
  fi

  use=$(sh_ df /data | awk 'END{for(i=1;i<=NF;i++) if($i ~ /%$/){sub(/%/,"",$i); print $i; exit}}')
  if num "$use"; then
    if [ "$use" -ge 85 ]; then rec cache MEDIO "Disco al $use%: borrar cache de apps"; tip "Libera espacio: por encima de 85% todo se vuelve lento."; else ok "Disco usado: $use%"; fi
  fi

  temp=$(sh_ dumpsys battery | awk '/temperature:/{print $2; exit}')
  th=$(sh_ dumpsys thermalservice | awk -F': ' '/^Thermal Status/{print $2; exit}')
  if num "$th" && [ "$th" -gt 0 ]; then tip "La tablet esta reduciendo velocidad por calor (nivel $th). Dejala enfriar y quitale la funda."
  elif num "$temp" && [ "$temp" -ge 400 ]; then tip "Bateria a $((temp/10)) C: dejala enfriar."
  elif num "$temp"; then ok "Temperatura: $((temp/10)) C"; fi

  up=$(sh_ cat /proc/uptime | awk '{print int($1)}')
  if num "$up"; then hours=$((up/3600)); [ "$hours" -lt 168 ] || tip "Lleva $((hours/24)) dias sin reiniciar (opcion 12)."; fi

  dex=$(sh_ dumpsys package dexopt | grep -o '\[status=[^]]*\] \[reason=[^]]*\]')
  tdex=$(echo "$dex" | grep -c status=); slow=$(echo "$dex" | grep -cE 'status=(verify|extract|run-from-apk|assume-verified|error)'); cmdl=$(echo "$dex" | grep -c 'reason=cmdline')
  if [ "$(cat "$HOME/.optimiza-tablet.apps" 2>/dev/null)" = "$(sh_ getprop ro.build.display.id)" ] || { [ "$tdex" -gt 0 ] && [ $((cmdl*2)) -ge "$tdex" ]; }; then
    ok "Apps ya optimizadas en esta version de Android"
  elif [ "$tdex" -gt 0 ] && [ $((slow*100/tdex)) -lt 30 ]; then
    ok "Apps compiladas: $((100-slow*100/tdex))%"
  else
    v=""; [ "$tdex" -gt 0 ] && v=" ($((slow*100/tdex))% sin compilar)"
    rec apps MEDIO "Apps sin optimizar$v: abren mas lento. Tarda varios minutos"
  fi

  apps=$(sh_ pm list packages -3 | grep -c '^package:')
  [ "$apps" -lt 100 ] || tip "Tienes $apps apps instaladas: desinstala las que no uses, muchas despiertan en segundo plano."
  [ "$pc" = 1 ] && tip "Modo PC activo: cuantas menos ventanas abiertas, mas fluido."
  hz=$(sh_ settings get system peak_refresh_rate); [[ "$hz" =~ ^[0-9.]+$ ]] && ok "Refresco sin limitar (tope ${hz%.*} Hz)"

  hogs=$(sh_ top -b -n 2 -d 2 -m 25 -q -o '%CPU,ARGS' | awk '$1+0>=20 && $2 !~ /^(top|adb|com\.termux|bash|\[)/ {m[$2]=$1; c[$2]++} END{for(i in m) if(c[i]>1) print m[i], i}' | sort -rn | head -n 4)
  if [ -n "$hogs" ]; then while read -r v k; do tip "Gastando CPU ahora: $k ($v% de un nucleo)."; done <<<"$hogs"
  else ok "Ninguna app acapara la CPU ahora"; fi

  echo "== CONSEJO DE RENDIMIENTO  $(date '+%d/%m/%Y %H:%M')"
  echo
  if [ -n "$TREC" ]; then echo "SE PUEDE MEJORAR AHORA:"; printf '%s' "$TREC"; else echo "No hay ajustes pendientes: ya esta optimizada."; fi
  if [ -n "$TTIP" ]; then echo; echo "DEPENDE DE TI:"; printf '%s' "$TTIP"; fi
  if [ -n "$TOK" ]; then echo; echo "BIEN:"; printf '%s' "$TOK"; fi
  echo
  echo "FLUIDEZ (cuadros con tirones desde que se abrio cada app):"
  if [ -n "$JANK" ]; then
    while read -r j p t k; do
      v="fluida"; gt "$j" 5 && v="regular"; gt "$j" 15 && v="con tirones"
      echo "  - $k: $j% de $t ($v)"
    done <<<"$JANK"
  else
    echo "  Aun no hay datos suficientes. Usa la tablet un rato y repite."
  fi
}

apply_advice() {
  local k w h d os od ic cmd undo p
  backup; CONF=0
  if has animaciones; then for k in window_animation_scale transition_animation_scale animator_duration_scale; do
    p=$(sh_ settings get global "$k"); [[ "$p" =~ ^[0-9.]+$ ]] || p=1
    if gt "$p" 0.5; then sh_ settings put global "$k" 0.5; fi
  done; fi
  has desenfoque && sh_ settings put global disable_window_blurs 1
  has ahorro && sh_ cmd power set-mode 0 >/dev/null
  if has pantalla; then
    os=$(override size); od=$(override density); ic=$(icon_now)
    k=$(physical size); w=${k%x*}; h=${k#*x}; d=${od:-$(physical density)}
    if num "$w" && num "$h" && num "$d"; then
      cmd=$(screen_cmd "$((w*3/4))x$((h*3/4))" "$((d*3/4))"); undo=$(screen_cmd "$os" "$od")
      if has iconos; then cmd="$cmd; $(icon_cmd 80)"; undo="$undo; $(icon_cmd "$ic")"; fi
      apply_ "$cmd" "$undo"
    fi
  fi
  if has animaciones || has desenfoque || [ "$CONF" = 1 ]; then CONF=1; keep; fi
  has cache && { sh_ pm trim-caches 999G >/dev/null; echo "Cache de apps borrada."; }
  has memoria && { sh_ am kill-all >/dev/null; echo "Procesos en segundo plano cerrados."; }
  has apps && compile
  while read -r _ _ _ k; do [ -n "$k" ] && sh_ dumpsys gfxinfo "$k" reset >/dev/null; done <<<"$JANK"
  echo "Listo. Usa la tablet unos minutos y repite el consejo para comparar la fluidez."
}

advice() {
  local out="$HOME/consejo-tablet.txt"
  echo "Analizando, espera unos segundos..."
  analyze > "$out"
  echo; cat "$out"
  [ -d "$HOME/storage/downloads" ] && cp "$out" "$HOME/storage/downloads/" 2>/dev/null && { echo; echo "Copia en Descargas: consejo-tablet.txt"; }
  [ -n "$RECS" ] || return
  echo
  if yes_ "Aplicar todo lo de SE PUEDE MEJORAR AHORA?"; then apply_advice; else echo "No se cambio nada."; fi
}

MED="$HOME/.optimiza-tablet.medida"
BAPP="com.android.settings"

bench_parse() {
  awk '
    /^Total frames rendered:/ && !t { t=$4 }
    /^Janky frames:/ && !jd { j=$0; sub(/.*\(/,"",j); sub(/%.*/,"",j); jd=1 }
    /^HISTOGRAM:/ && !hd { hd=1; for(i=2;i<=NF;i++){ split($i,a,"="); ms=a[1]+0; if(ms<1000){ sum+=ms*a[2]; n+=a[2] } } }
    /^GPU HISTOGRAM:/ && !gd { gd=1; for(i=3;i<=NF;i++){ split($i,a,"="); ms=a[1]+0; if(ms<1000){ gs+=ms*a[2]; gn+=a[2] } } }
    END { if (t>=100 && n>0) printf "%.2f %s %s\n", sum/n, j, (gn>=100 ? sprintf("%.2f",gs/gn) : "-") }'
}

cpu_ticks() {
  sh_ cat /proc/stat | awk '/^cpu /{ t=0; for(i=2;i<=9;i++) t+=$i; print t-$5-$6, t; exit }'
}

graph_mem() {
  sh_ dumpsys meminfo | awk '
    /Total PSS by process/ { f=1; next }
    f && /^ *$/ { exit }
    f && /: (surfaceflinger|com\.android\.systemui|android\.hardware\.graphics\.composer[^ ]*) / { v=$1; gsub(/[^0-9]/,"",v); s+=v; n++ }
    END { if (n==3) printf "%d", s/1000; else printf "-" }'
}

bench_run() {
  local cur w h x y1 y2 c0 c1 cpu f
  sh_ am force-stop "$BAPP" >/dev/null
  sh_ am start -W --windowingMode 1 -a android.settings.SETTINGS >/dev/null
  sleep "${BWAIT:-3}"
  sh_ dumpsys window | grep mCurrentFocus | grep -q "$BAPP" || return 1
  cur=$(sh_ dumpsys window displays | grep -o 'cur=[0-9]*x[0-9]*' | head -n 1); cur=${cur#cur=}
  w=${cur%x*}; h=${cur#*x}; num "$w" && num "$h" || return 1
  x=$((w/4)); y1=$((h*3/4)); y2=$((h*3/10))
  sh_ dumpsys gfxinfo "$BAPP" reset >/dev/null
  c0=$(cpu_ticks)
  sh_ "for i in 1 2 3 4 5 6 7 8; do input swipe $x $y1 $x $y2 250; input swipe $x $y2 $x $y1 250; done" >/dev/null
  c1=$(cpu_ticks)
  f=$(sh_ dumpsys gfxinfo "$BAPP" | bench_parse)
  [ -n "$f" ] || return 1
  cpu=$(echo "$c0 $c1" | awk 'NF==4 && $4>$2 { printf "%.1f", ($3-$1)*100/($4-$2); ok=1 } END { if(!ok) printf "-" }')
  echo "$f $cpu $(graph_mem)"
}

benchmark() {
  local ps os od w h d opt orig back tok a1 a2 b k out="$HOME/medicion-tablet.txt"
  ps=$(physical size); os=$(override size); od=$(override density); d=${od:-$(physical density)}
  w=${ps%x*}; h=${ps#*x}
  num "$w" && num "$h" && num "$d" || { echo "No pude leer la pantalla."; return; }
  back=$(screen_cmd "$os" "$od")
  if [ -n "$os" ] && [ "$os" != "$ps" ]; then
    opt="$back"; orig=$(screen_cmd "$ps" "$((d*w/${os%x*}))")
  else
    orig=$(screen_cmd "$ps" "$d"); opt=$(screen_cmd "$((w*3/4))x$((h*3/4))" "$((d*3/4))")
  fi
  echo "Compara la resolucion original con la optimizada desplazando la"
  echo "pantalla de Ajustes. Dura entre 1 y 2 minutos y la imagen parpadea."
  yes_ "No toques la tablet mientras tanto. Empezar?" || return
  tok="/data/local/tmp/opt_med_$$_$RANDOM"
  sh_ "nohup sh -c 'sleep 300; if [ -f $tok ]; then rm $tok; else $back; fi' >/dev/null 2>&1 &"
  PEND=1
  sh_ "$opt" >/dev/null; sleep "${BWAIT:-3}"
  bench_run >/dev/null
  a1=$(bench_run)
  sh_ "$orig" >/dev/null; sleep "${BWAIT:-3}"
  b=$(bench_run)
  sh_ "$opt" >/dev/null; sleep "${BWAIT:-3}"
  a2=$(bench_run)
  sh_ "$back" >/dev/null; sh_ touch "$tok"; PEND=0
  sh_ am start -n com.termux/.app.TermuxActivity >/dev/null
  if [ -z "$a1" ] || [ -z "$a2" ] || [ -z "$b" ]; then echo "No se pudo medir. La pantalla quedo como estaba."; return; fi
  {
    echo "== MEDICION  $(date '+%d/%m/%Y %H:%M')"
    printf '%s\n%s\n%s\n' "$b" "$a1" "$a2" | awk '
      { for(i=1;i<=5;i++) v[NR,i]=$i }
      function abs(x) { return x<0 ? -x : x }
      function row(name,i,u,  o,p,q,m,d,ns,txt) {
        o=v[1,i]; p=v[2,i]; q=v[3,i]
        if (o !~ /^[0-9.]+$/ || p !~ /^[0-9.]+$/ || q !~ /^[0-9.]+$/ || o==0) { printf "%-22s sin datos\n", name; return }
        m=(p+q)/2; d=(o-m)*100/o; ns=abs(p-q)*100/o
        if (abs(d)<3 || abs(d)<=ns) txt="sin diferencia clara"
        else if (d>0) txt=sprintf("%d%% menos", d+0.5)
        else txt=sprintf("%d%% mas", -d+0.5)
        printf "%-22s %s%s -> %s%s  %s\n", name, o+0, u, sprintf("%.1f",m)+0, u, txt
        if (i==1) g=(txt ~ /menos$/) ? int(d+0.5) : 0
      }
      END {
        row("Tiempo por cuadro",1," ms"); row("Tiempo de GPU",3," ms")
        row("Uso de CPU",4,"%"); row("Memoria grafica",5," MB")
        printf "%-22s %s%% -> %s%%\n", "Cuadros con tirones", v[1,2]+0, sprintf("%.1f",(v[2,2]+v[3,2])/2)+0
        printf "GANANCIA=%d\n", g
      }'
  } > "$out.tmp"
  k=$(sed -n 's/^GANANCIA=//p' "$out.tmp"); grep -v '^GANANCIA=' "$out.tmp" > "$out"; rm -f "$out.tmp"
  echo; cat "$out"
  echo "(original -> optimizada; la CPU incluye la prueba misma)"
  echo "${k:-0} $(date '+%d/%m/%Y')" > "$MED"
  [ -d "$HOME/storage/downloads" ] && cp "$out" "$HOME/storage/downloads/" 2>/dev/null && echo "Copia en Descargas: medicion-tablet.txt"
}

headline() {
  local ps os k v pend=0 px=0 g="" dt=""
  ps=$(physical size); os=$(override size); os=${os:-$ps}
  [ -s "$MED" ] && read -r g dt < "$MED"
  num "$g" || g=""
  if [[ "$ps" =~ ^[0-9]+x[0-9]+$ && "$os" =~ ^[0-9]+x[0-9]+$ ]]; then
    px=$((100 - (${os%x*}*${os#*x}*100 + ${ps%x*}*${ps#*x}/2) / (${ps%x*}*${ps#*x})))
  fi
  for k in window_animation_scale transition_animation_scale animator_duration_scale; do
    v=$(sh_ settings get global "$k"); [[ "$v" =~ ^[0-9.]+$ ]] || v=1
    if gt "$v" 0.5; then pend=$((pend+1)); break; fi
  done
  [ "$(sh_ settings get global disable_window_blurs)" = 1 ] || pend=$((pend+1))
  [ "$(sh_ settings get global low_power)" = 1 ] && pend=$((pend+1))
  if [ -t 1 ]; then printf '\033[1;33m  OPTIMIZA TABLET\033[0m  version %s  \033[1;36mby latchdrift\033[0m\n' "$VERSION"
  else echo "OPTIMIZA TABLET version $VERSION by latchdrift"; fi
  if [ "$px" -le 0 ]; then
    if [ -n "$g" ] && [ "$g" -gt 0 ]; then
      echo " En este momento podrias mejorar $g% el tiempo de"
      echo " dibujo siguiendo el consejo (opcion 1)"
    else
      echo " En este momento podrias quitarle 44% de pixeles"
      echo " a la GPU siguiendo el consejo (opcion 1)"
    fi
  else
    echo " Resolucion optimizada: $px% menos pixeles para la GPU"
    if [ -n "$g" ] && [ "$g" -gt 0 ]; then echo " Ganancia medida: $g% menos tiempo por cuadro ($dt)"
    elif [ -z "$g" ]; then echo " Mide tu ganancia real con la opcion 10"; fi
  fi
  [ "$pend" -gt 0 ] && echo " Ajustes pendientes: $pend (opcion 1)"
  return 0
}

trap finish EXIT
if [ "${1:-}" = actualizar ]; then update; exit 0; fi
connect
check_profile
if [ "${1:-}" = consejo ]; then advice; exit 0; fi
while true; do
  echo
  headline
  show_face
  show_menu
  ask_option || exit 0
  case "$o" in
    9) diag ;;
    4) basics; keep ;;
    5) CONF=0; resolution; keep ;;
    8) compile ;;
    13) if yes_ "Volver todo a los valores originales?"; then revert; else echo "No se cambio nada."; fi ;;
    6) scale ;;
    7) icons ;;
    11) quick ;;
    1) advice ;;
    10) benchmark ;;
    3) save_ask ;;
    2) if [ -f "$PF.off" ]; then mv "$PF.off" "$PF"; fi
        if valid_profile "$PF"; then restore "$PF"; else echo "No hay configuracion guardada."; fi ;;
    12) if yes_ "Reiniciar ahora?"; then adb -s "$SER" reboot </dev/null; exit 0; fi ;;
    14) update ;;
    0) exit 0 ;;
    *) echo "Opcion invalida" ;;
  esac
  case "$o" in 6|7) [ -t 1 ] && printf '\033[H\033[2J' ;; *) pause ;; esac
done
