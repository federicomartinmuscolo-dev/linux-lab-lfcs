# Átomo: systemd de usuario (crear un servicio, arreglar una unidad rota, un timer, leer el journal).
# Spoiler: contiene la solución. Usa la instancia de usuario (systemctl --user); las unidades de la
# sala se llaman rogue-*, y cada sala nueva saca las de la anterior.

ATOMO_ID="systemd"
ATOMO_TITULO="systemd: servicios, timers y el journal"
ATOMO_ACTO="IV"
ATOMO_COMANDOS="systemctl journalctl systemd-analyze"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="systemctl journalctl"
ATOMO_INSTALAR="(hace falta systemd: en WSL, systemd=true en /etc/wsl.conf)"

# expresión pedida|forma normalizada (el %s es la hora o el número)
_HORARIOS=("todos los días a las %s|*-*-* %s:00" "los viernes a las %s|Fri *-*-* %s:00"
           "los lunes a las %s|Mon *-*-* %s:00" "de lunes a viernes a las %s|Mon..Fri *-*-* %s:00")
_CADA=(5 10 15 20 30)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(servicio) ;;
        1) TAREAS=(servicio logs) ;;
        2) TAREAS=(arreglar timer) ;;
        *) pool=(servicio arreglar timer logs); tomar pool 2 TAREAS ;;
    esac
    ordenar_tareas servicio arreglar timer logs
    T_HABILITAR=$(( NIVEL >= 1 ? 1 : 0 ))
    T_SIEMPRE=$(( NIVEL >= 3 ? 1 : 0 ))
    # arreglar: qué está roto
    if (( NIVEL >= 3 )); then T_ROTO=ambos; else elegir ruta install; T_ROTO=$E; fi
    # timer
    local h m
    rnd_entre 0 23; h=$(printf '%02d' "$R"); rnd 12; m=$(printf '%02d' $(( R * 5 )))
    rnd 3
    if (( R == 0 )); then
        elegir "${_CADA[@]}"; T_CUANDO="cada $E minutos"; T_NORM="*-*-* *:00/$E:00"
    else
        elegir "${_HORARIOS[@]}"
        T_CUANDO=$(printf "$(_campo "$E" 0)" "$h:$m"); T_NORM=$(printf "$(_campo "$E" 1)" "$h:$m")
    fi
    # logs: una unidad con nombre propio y una clave
    rnd 65536; T_SUF=$(printf '%04x' "$R")
    rnd 900000; T_CLAVE="faro-$(( R + 100000 ))"
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · habilitar $T_HABILITAR · siempre $T_SIEMPRE · roto $T_ROTO · timer '$T_CUANDO' → $T_NORM · faro $T_SUF"
}

_u() { systemctl --user "$@" 2>/dev/null; }
_prop() { systemctl --user show "$1" -p "$2" --value 2>/dev/null; }
_ud() { printf '%s' "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"; }

# saca las unidades rogue-* de salas anteriores
_limpiar_unidades() {
    local u d; d=$(_ud)
    for u in $(_u list-units --all --plain --no-legend 'rogue-*' | awk '{print $1}'); do _u stop "$u"; done
    for u in $(_u list-unit-files --no-legend 'rogue-*' | awk '{print $1}'); do _u disable "$u"; done
    rm -f "$d"/rogue-* "$d"/*.wants/rogue-* 2>/dev/null
    _u daemon-reload; _u reset-failed 'rogue-*'
    return 0
}

_script() {   # _script NOMBRE PALABRA → un script que escribe cada 5 s (y se corta a la hora)
    cat > "$1" <<EOF
#!/bin/bash
for (( i = 1; i <= 720; i++ )); do echo "$2 \$i"; sleep 5; done
EOF
    chmod +x "$1"
}

generar() {
    _limpiar_unidades
    local d; d=$(pwd -P)
    if tiene servicio; then _script vigia.sh ronda; fi
    if tiene arreglar; then
        _script roto.sh pulso
        {
            echo "[Unit]"; echo "Description=Un servicio que alguien escribió apurado"
            echo "[Service]"; echo "Type=simple"
            if [ "$T_ROTO" = install ]; then echo "ExecStart=$d/roto.sh"; else echo "ExecStart=roto.sh"; fi
            if [ "$T_ROTO" = ruta ]; then echo "[Install]"; echo "WantedBy=default.target"; fi
        } > rogue-roto.service
        _u link "$d/rogue-roto.service" >/dev/null
    fi
    if tiene timer; then
        printf '#!/bin/bash\ncd "${0%%/*}" && date "+%%F %%T" >> reloj.log\n' > reloj.sh; chmod +x reloj.sh
        printf '[Unit]\nDescription=Anota la hora\n[Service]\nType=oneshot\nExecStart=%s/reloj.sh\n' "$d" > rogue-reloj.service
    fi
    if tiene logs; then
        systemd-run --user --quiet --unit="rogue-faro-$T_SUF" -E CLAVE="$T_CLAVE" \
            bash -c 'for i in 1 2 3; do echo "faro: ronda $i, todo en orden"; done; echo "faro: la clave es $CLAVE"; for i in 4 5; do echo "faro: ronda $i, todo en orden"; done' >/dev/null 2>&1
        local k
        for (( k = 0; k < 50; k++ )); do
            journalctl --user -u "rogue-faro-$T_SUF" -o cat --no-pager 2>/dev/null | grep -q 'ronda 5' && break
            sleep 0.1
        done
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            servicio) echo "$k. Creá el servicio de usuario rogue-vigia, que corra vigia.sh (está en la sala). Tiene que quedar"
                      printf '   corriendo'
                      (( T_HABILITAR )) && printf ' y arrancar solo en cada sesión'
                      (( T_SIEMPRE )) && printf ', y systemd tiene que volver a levantarlo SIEMPRE que termine'
                      echo "." ;;
            arreglar) echo "$k. rogue-roto.service (en la sala, ya enlazado a tu systemd) no funciona. Arreglalo: tiene que"
                      echo "   quedar corriendo y habilitado para tu sesión." ;;
            timer)    echo "$k. rogue-reloj.service (en la sala) anota la hora. Creá rogue-reloj.timer para que lo corra $T_CUANDO,"
                      echo "   y dejalo andando." ;;
            logs)     echo "$k. Un servicio tuyo, rogue-faro-$T_SUF, ya corrió y terminó. En su registro dejó una clave: guardala"
                      echo "   en clave.txt." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t exe cal
    for t in "${TAREAS[@]}"; do
        case $t in
            servicio) inciso "rogue-vigia"
                      check_eq "rogue-vigia está corriendo" active "$(_u is-active rogue-vigia)"
                      exe=$(_prop rogue-vigia ExecStart | sed -n 's/.*path=\([^ ;]*\).*/\1/p')
                      check_eq "corre el vigia.sh de la sala" "$(pwd -P)/vigia.sh" "$(readlink -f "$exe" 2>/dev/null)"
                      (( T_HABILITAR )) && check_eq "rogue-vigia está habilitado" enabled "$(_u is-enabled rogue-vigia)"
                      (( T_SIEMPRE )) && check_eq "se vuelve a levantar siempre" always "$(_prop rogue-vigia Restart)" ;;
            arreglar) inciso "rogue-roto"
                      check_eq "rogue-roto está corriendo" active "$(_u is-active rogue-roto)"
                      check_eq "rogue-roto está habilitado" enabled "$(_u is-enabled rogue-roto)" ;;
            timer)    inciso "rogue-reloj.timer"
                      check_eq "rogue-reloj.timer está andando" active "$(_u is-active rogue-reloj.timer)"
                      cal=$(_prop rogue-reloj.timer TimersCalendar | sed -n 's/.*OnCalendar=\([^;]*\) ;.*/\1/p' | sed 's/[[:space:]]*$//')
                      check_eq "el horario es el pedido" "$T_NORM" "$cal" ;;
            logs)     inciso "clave.txt"
                      if [ -f clave.txt ]; then check_eq "clave.txt tiene la clave del faro" "$T_CLAVE" "$(head -n1 clave.txt | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
                      else fail "clave.txt tiene la clave del faro" "existe clave.txt" "no existe"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t d; d=$(pwd -P)
    for t in "${TAREAS[@]}"; do
        case $t in
            servicio) {
                          printf '[Unit]\nDescription=Vigia\n[Service]\nExecStart=%s/vigia.sh\n' "$d"
                          (( T_SIEMPRE )) && echo "Restart=always"
                          printf '[Install]\nWantedBy=default.target\n'
                      } > rogue-vigia.service
                      _u link "$d/rogue-vigia.service" >/dev/null
                      if [ "$roto" = servicio ]; then _u enable rogue-vigia >/dev/null; (( T_HABILITAR )) || _u stop rogue-vigia
                      else _u enable --now rogue-vigia >/dev/null; fi ;;
            arreglar) if [ "$roto" = arreglar ]; then _u start rogue-roto; _u enable rogue-roto >/dev/null
                      else
                          sed -i "s|^ExecStart=roto.sh|ExecStart=$d/roto.sh|" rogue-roto.service
                          grep -q '^\[Install\]' rogue-roto.service || printf '[Install]\nWantedBy=default.target\n' >> rogue-roto.service
                          _u daemon-reload; _u enable --now rogue-roto >/dev/null
                      fi ;;
            timer)    printf '[Timer]\nOnCalendar=%s\n[Install]\nWantedBy=timers.target\n' "$T_NORM" > rogue-reloj.timer
                      _u link "$d/rogue-reloj.service" "$d/rogue-reloj.timer" >/dev/null
                      [ "$roto" = timer ] || _u start rogue-reloj.timer ;;
            logs)     if [ "$roto" = logs ]; then echo "faro-000000" > clave.txt
                      else journalctl --user -u "rogue-faro-$T_SUF" -o cat --no-pager | sed -n 's/^faro: la clave es //p' > clave.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Todo esto es con TU systemd, la instancia de usuario: no hace falta root."
    tiene servicio && echo "¿Qué secciones tiene un .service, y cómo conoce systemd un archivo que está fuera de sus carpetas? ¿Arrancar es lo mismo que habilitar?"
    tiene arreglar && echo "¿Qué dicen status y el journal cuando no arranca? Y después de editar el archivo, ¿systemd se entera solo?"
    tiene timer && echo "¿Cómo se llama el timer de un servicio, y cómo se escribe ese horario? ¿Hay forma de probar la expresión antes?"
    tiene logs && echo "Lo que un servicio escribe, ¿adónde va? ¿Cómo lo leés para una sola unidad tuya?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene servicio || tiene arreglar; } && echo "  man systemd.service → /ExecStart=   /Restart=   ·   man systemctl → /link   /enable"
    tiene arreglar && echo "  man systemctl → /daemon-reload   ·   man systemd.unit → /\\[Install\\]"
    tiene timer && echo "  man systemd.timer → /OnCalendar=   ·   man systemd.time → /CALENDAR EVENTS"
    tiene logs && echo "  man journalctl → /--user   y   /-u"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene servicio || tiene arreglar; } && man_extracto systemd.service '^ +ExecStart=' '^ +ExecStartPre=' 14
    tiene servicio && man_extracto systemd.service '^ +Restart=' '^ +RestartMode=|^ +SuccessExitStatus=' 12
    tiene arreglar && man_extracto systemctl '^ +daemon-reload' '^ +daemon-reexec' 10
    tiene timer && man_extracto systemd.time '^CALENDAR EVENTS' '^COMPATIBILITY|^SEE ALSO' 24
    tiene logs && { man_opcion journalctl -u 10; man_opcion journalctl --user 6; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            servicio) echo "  printf '[Service]\\nExecStart=%s/vigia.sh\\n$( (( T_SIEMPRE )) && echo 'Restart=always\\n')[Install]\\nWantedBy=default.target\\n' \"\$PWD\" > rogue-vigia.service"
                      echo "  systemctl --user link \"\$PWD/rogue-vigia.service\""
                      echo "  systemctl --user $( (( T_HABILITAR )) && echo 'enable --now' || echo start) rogue-vigia" ;;
            arreglar) case $T_ROTO in
                          ruta)    echo "  # ExecStart sin ruta completa: corregirla" ;;
                          install) echo "  # sin [Install], enable no sabe dónde poner el enlace: agregarla" ;;
                          ambos)   echo "  # dos fallas: ExecStart sin ruta completa y sin [Install]" ;;
                      esac
                      echo "  (editar rogue-roto.service)"
                      echo "  systemctl --user daemon-reload && systemctl --user enable --now rogue-roto" ;;
            timer)    echo "  printf '[Timer]\\nOnCalendar=$T_NORM\\n[Install]\\nWantedBy=timers.target\\n' > rogue-reloj.timer"
                      echo "  systemctl --user link \"\$PWD/rogue-reloj.service\" \"\$PWD/rogue-reloj.timer\""
                      echo "  systemctl --user start rogue-reloj.timer      # (probá antes: systemd-analyze calendar '$T_NORM')" ;;
            logs)     echo "  journalctl --user -u rogue-faro-$T_SUF -o cat | grep clave" ;;
        esac
    done
    echo
    echo "La trampa: ruta completa en ExecStart; daemon-reload después de editar; start no es enable; se arranca el .timer."
}

despues() {
    cat <<EOF
- Unidades de usuario en ~/.config/systemd/user (o enlazadas con systemctl --user link); las del sistema en
  /etc/systemd/system, con sudo y sin --user. Son las mismas reglas.
- [Unit] Description/After · [Service] Type, ExecStart (ruta completa), Restart · [Install] WantedBy.
- start/stop = ahora; enable/disable = próximo arranque (un enlace en TARGET.wants/); enable --now = las dos.
- daemon-reload después de editar un archivo cargado. status y journalctl -u para ver por qué falla.
- X.timer arranca X.service. OnCalendar: DíaSemana Año-Mes-Día H:M:S (systemd-analyze calendar para probar).
- journalctl [--user] -u X -n -f --since -p err -o cat.
Para explorar: systemctl --user list-timers, systemctl mask, systemctl edit (drop-ins), systemd-run.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Qué diferencia hay entre start y enable? ¿Qué crea enable en el disco?
¿Por qué después de editar una unidad hay que hacer daemon-reload?
¿Por qué ExecStart necesita la ruta completa del programa?
¿Qué ventaja tiene un timer de systemd sobre una línea de cron?
EOF
}

# lo que la sala deja fuera de ella: el motor lo llama al cerrar la sala
limpiar() { _limpiar_unidades; }
