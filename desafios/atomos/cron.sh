# Átomo: cron (escribir los cinco campos para horarios al azar, leer un crontab, escapar el %, el
# formato de /etc/cron.d y una instalación de verdad). El verificador expande cada campo al
# conjunto de valores, así acepta cualquier forma correcta (*/15 o 0,15,30,45; 1-5 o mon-fri).
# Spoiler: contiene la solución.

ATOMO_ID="cron"
ATOMO_TITULO="cron: los cinco campos y el crontab"
ATOMO_ACTO="II½"
ATOMO_COMANDOS="crontab"
ATOMO_TIEMPO_BASE=420
ATOMO_REQUIERE="crontab"
ATOMO_INSTALAR="sudo apt install cron"

_DIAS=(domingo lunes martes miércoles jueves viernes sábado)
_PROGS=(respaldo limpieza informe chequeo factura rotar sincro alerta)

plan() {
    local -a pool=() p
    case $NIVEL in
        0) TAREAS=(diaria) ;;
        1) TAREAS=(cada semanal) ;;
        2) TAREAS=(habiles mensual leer) ;;
        *) pool=(diaria cada semanal habiles mensual leer escapar sistema instalar); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas diaria cada semanal habiles mensual leer escapar sistema instalar
    tomar _PROGS 8 p
    T_PD=${p[0]}; T_PC=${p[1]}; T_PS=${p[2]}; T_PH=${p[3]}; T_PM=${p[4]}; T_PSIS=${p[5]}
    rnd_entre 0 23; T_DH=$R; rnd 12; T_DM=$(( R * 5 ))
    elegir 5 10 15 20 30; T_CADA=$E
    rnd 7; T_SD=$R; rnd_entre 1 22; T_SH=$R; rnd 4; T_SM=$(( R * 15 ))
    rnd_entre 6 20; T_HH=$R
    rnd_entre 1 28; T_MD=$R; rnd_entre 0 5; T_MH=$R
    rnd_entre 0 23; T_SISH=$R; elegir root www-data backup; T_SISU=$E
    # leer: cinco líneas, una sola corre el día y hora preguntados
    rnd 7; T_LD=$R; rnd_entre 1 22; T_LH=$R
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · diaria $T_DH:$T_DM · cada $T_CADA · ${_DIAS[T_SD]} $T_SH:$T_SM · hábiles $T_HH · día $T_MD a las $T_MH · leer ${_DIAS[T_LD]} $T_LH"
}

_hm() { printf '%02d:%02d' "$1" "$2"; }

generar() {
    printf '# tareas.cron: las líneas que te piden (no se instala)\n' > tareas.cron
    if tiene leer; then
        local o1=$(( (T_LD + 1) % 7 )) o2=$(( (T_LH + 3) % 24 ))
        {
            echo "# crontab de un servidor"
            echo "0 $T_LH * * $o1 /usr/local/bin/limpiar-cache.sh"
            echo "30 $T_LH * * $T_LD /usr/local/bin/subir-respaldo.sh"
            echo "0 $o2 * * $T_LD /usr/local/bin/rotar-logs.sh"
            echo "0 $T_LH 1 * * /usr/local/bin/facturar.sh"
            echo "*/20 * * * * /usr/local/bin/chequear-disco.sh"
        } > servidor.cron
    fi
    tiene escapar && printf '0 3 * * * tar czf /backup/web-$(date +%%F).tgz /var/www\n' > roto.cron
    if tiene instalar; then
        printf '*/5 * * * * /usr/bin/true # rogue-cron\n' > instalar.cron
        # una tarea 'de antes' en tu crontab (marcada): instalar no tiene que borrarla
        ( crontab -l 2>/dev/null | grep -v 'rogue-cron'; echo '0 0 1 1 * /usr/bin/true # rogue-previa # rogue-cron' ) | crontab -
    fi
    return 0
}

consigna() {
    local t k=1
    echo "Las líneas van en tareas.cron (salvo que se diga otra cosa). Los programas están en /usr/local/bin/."
    for t in "${TAREAS[@]}"; do
        case $t in
            diaria)   echo "$k. $T_PD.sh todos los días a las $(_hm "$T_DH" "$T_DM")." ;;
            cada)     echo "$k. $T_PC.sh cada $T_CADA minutos." ;;
            semanal)  echo "$k. $T_PS.sh los ${_DIAS[T_SD]} a las $(_hm "$T_SH" "$T_SM")." ;;
            habiles)  echo "$k. $T_PH.sh de lunes a viernes a las $(_hm "$T_HH" 0)." ;;
            mensual)  echo "$k. $T_PM.sh el día $T_MD de cada mes a las $(_hm "$T_MH" 0)." ;;
            leer)     echo "$k. servidor.cron es el crontab de un servidor. ¿Qué script corre los ${_DIAS[T_LD]} a las $(_hm "$T_LH" 30)? Escribí"
                      echo "   su ruta completa en comando.txt." ;;
            escapar)  echo "$k. roto.cron tiene una línea que en la terminal anda, pero en cron se corta. Arreglala (sin cambiar lo que hace)." ;;
            sistema)  echo "$k. En sistema.cron, la línea que iría en /etc/cron.d/ para correr /usr/local/bin/$T_PSIS.sh como el usuario"
                      echo "   $T_SISU todos los días a las $(_hm "$T_SISH" 0)." ;;
            instalar) echo "$k. Instalá en TU crontab las tareas de instalar.cron, sin borrar lo que ya tengas en tu crontab." ;;
        esac
        k=$(( k + 1 ))
    done
}

# expande un campo de cron a la lista de valores (ordenada), entre LO y HI
_expandir() {
    awk -v f="$1" -v lo="$2" -v hi="$3" 'BEGIN {
        f = tolower(f)
        split("sun mon tue wed thu fri sat", dn, " "); for (i = 1; i <= 7; i++) dia[dn[i]] = i - 1
        split("jan feb mar apr may jun jul aug sep oct nov dec", mn, " "); for (i = 1; i <= 12; i++) mes[mn[i]] = i
        n = split(f, partes, ",")
        for (p = 1; p <= n; p++) {
            x = partes[p]; paso = 1
            if (index(x, "/")) { split(x, q, "/"); x = q[1]; paso = q[2] + 0 }
            if (x == "*") { a = lo; b = hi }
            else if (index(x, "-")) { split(x, r, "-"); a = r[1]; b = r[2] }
            else { a = x; b = (paso > 1 ? hi : x) }
            if (a in dia) a = dia[a]; if (b in dia) b = dia[b]; if (a in mes) a = mes[a]; if (b in mes) b = mes[b]
            if (a !~ /^[0-9]+$/ || b !~ /^[0-9]+$/) { print "MAL"; exit }
            for (v = a + 0; v <= b + 0; v += paso) { w = v; if (hi == 7 && w == 7) w = 0; ok[w] = 1 }
        }
        s = ""; for (v = lo; v <= hi; v++) if (v in ok) s = s v ","; print s }'
}
# _hay ARCHIVO TEXTO MIN HORA DIA MES SEM [usuario] → ¿hay una línea que corra TEXTO con esos campos?
_hay() {
    local arch=$1 txt=$2 m h d me s u=${8:-} l
    m=$(_expandir "$3" 0 59); h=$(_expandir "$4" 0 23); d=$(_expandir "$5" 1 31); me=$(_expandir "$6" 1 12); s=$(_expandir "$7" 0 7)
    while read -r l; do
        [[ $l == \#* || -z $l ]] && continue
        [[ $l == *"$txt"* ]] || continue
        local -a c; read -r -a c <<< "$l"
        [ "$(_expandir "${c[0]}" 0 59)" = "$m" ] && [ "$(_expandir "${c[1]}" 0 23)" = "$h" ] && [ "$(_expandir "${c[2]}" 1 31)" = "$d" ] \
            && [ "$(_expandir "${c[3]}" 1 12)" = "$me" ] && [ "$(_expandir "${c[4]}" 0 7)" = "$s" ] || continue
        [ -z "$u" ] || [ "${c[5]-}" = "$u" ] || continue
        return 0
    done < "$arch"
    return 1
}
_leer() { [ -f "$1" ] && head -n1 "$1" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'; }
_chk() { if _hay "$@"; then pass "la línea de $2"; else fail "la línea de $2" "una línea con el horario pedido" "no hay ninguna que coincida"; fi; }

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            diaria)   inciso "$T_PD.sh"; _chk tareas.cron "$T_PD.sh" "$T_DM" "$T_DH" '*' '*' '*' ;;
            cada)     inciso "$T_PC.sh"; _chk tareas.cron "$T_PC.sh" "*/$T_CADA" '*' '*' '*' '*' ;;
            semanal)  inciso "$T_PS.sh"; _chk tareas.cron "$T_PS.sh" "$T_SM" "$T_SH" '*' '*' "$T_SD" ;;
            habiles)  inciso "$T_PH.sh"; _chk tareas.cron "$T_PH.sh" 0 "$T_HH" '*' '*' 1-5 ;;
            mensual)  inciso "$T_PM.sh"; _chk tareas.cron "$T_PM.sh" 0 "$T_MH" "$T_MD" '*' '*' ;;
            leer)     inciso "comando.txt"; check_eq "comando.txt tiene el script que corre ese día y hora" /usr/local/bin/subir-respaldo.sh "$(_leer comando.txt)" ;;
            escapar)  inciso "roto.cron"
                      if grep -qE '\\%F' roto.cron 2>/dev/null && ! grep -qE '(^|[^\\])%' roto.cron 2>/dev/null; then pass "el % está escapado"
                      else fail "el % está escapado" "date +\\%F (sin % sueltos)" "$(grep -o 'date [^)]*' roto.cron 2>/dev/null)"; fi
                      if grep -q 'tar czf /backup/web-' roto.cron && grep -q '/var/www' roto.cron && grep -qE '^0 3 \* \* \*' roto.cron; then pass "hace lo mismo que antes"
                      else fail "hace lo mismo que antes" "la misma línea, solo con el % escapado" "cambió"; fi ;;
            sistema)  inciso "sistema.cron"
                      if [ -f sistema.cron ] && _hay sistema.cron "$T_PSIS.sh" 0 "$T_SISH" '*' '*' '*' "$T_SISU"; then pass "la línea con usuario para /etc/cron.d"
                      else fail "la línea con usuario para /etc/cron.d" "MIN HORA * * * $T_SISU /usr/local/bin/$T_PSIS.sh" "no hay una así"; fi ;;
            instalar) inciso "tu crontab"
                      if crontab -l 2>/dev/null | grep -q '/usr/bin/true # rogue-cron'; then pass "las tareas de instalar.cron están en tu crontab"
                      else fail "las tareas de instalar.cron están en tu crontab" "la línea de instalar.cron" "no está"; fi
                      if ! crontab -l 2>/dev/null | grep -q 'rogue-previa'; then fail "lo que ya tenías sigue" "tu crontab de antes, más lo nuevo" "se borró"; else pass "lo que ya tenías sigue"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            diaria)   if [ "$roto" = diaria ]; then echo "* $T_DH * * * /usr/local/bin/$T_PD.sh"; else echo "$T_DM $T_DH * * * /usr/local/bin/$T_PD.sh"; fi >> tareas.cron ;;
            cada)     if [ "$roto" = cada ]; then echo "$T_CADA * * * * /usr/local/bin/$T_PC.sh"; else echo "*/$T_CADA * * * * /usr/local/bin/$T_PC.sh"; fi >> tareas.cron ;;
            semanal)  if [ "$roto" = semanal ]; then echo "$T_SM $T_SH * * $(( T_SD + 1 )) /usr/local/bin/$T_PS.sh"; else echo "$T_SM $T_SH * * $T_SD /usr/local/bin/$T_PS.sh"; fi >> tareas.cron ;;
            habiles)  if [ "$roto" = habiles ]; then echo "0 $T_HH * * 0-4 /usr/local/bin/$T_PH.sh"; else echo "0 $T_HH * * 1-5 /usr/local/bin/$T_PH.sh"; fi >> tareas.cron ;;
            mensual)  if [ "$roto" = mensual ]; then echo "0 $T_MH * $T_MD * /usr/local/bin/$T_PM.sh"; else echo "0 $T_MH $T_MD * * /usr/local/bin/$T_PM.sh"; fi >> tareas.cron ;;
            leer)     if [ "$roto" = leer ]; then echo /usr/local/bin/limpiar-cache.sh > comando.txt; else echo /usr/local/bin/subir-respaldo.sh > comando.txt; fi ;;
            escapar)  if [ "$roto" = escapar ]; then sed -i 's/%F/%Y/' roto.cron; else sed -i 's/%/\\%/g' roto.cron; fi ;;
            sistema)  if [ "$roto" = sistema ]; then echo "0 $T_SISH * * * /usr/local/bin/$T_PSIS.sh"; else echo "0 $T_SISH * * * $T_SISU /usr/local/bin/$T_PSIS.sh"; fi > sistema.cron ;;
            instalar) if [ "$roto" = instalar ]; then crontab instalar.cron; else ( crontab -l 2>/dev/null; cat instalar.cron ) | crontab -; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() {
    _resolver_impl "${TAREAS[0]}"
}
limpiar() { crontab -l 2>/dev/null | grep -q 'rogue-cron' && { crontab -l 2>/dev/null | grep -v 'rogue-cron' | crontab -; }; return 0; }

pista1() {
    echo "Cinco campos: minuto, hora, día del mes, mes y día de la semana. * es 'cualquiera'."
    tiene diaria && echo "Para 'una vez por día', ¿qué tiene que valer el campo de los minutos? ¿Puede ser *?"
    tiene cada && echo "¿Cómo se dice 'cada N' en un campo?"
    { tiene semanal || tiene habiles; } && echo "¿Qué número es cada día en el quinto campo? ¿Empieza en lunes o en domingo?"
    tiene mensual && echo "¿Cuál de los cinco campos es el día del mes, y cuál el mes?"
    tiene leer && echo "Leé cada línea campo por campo: ¿cuál coincide en minuto, hora Y día de la semana?"
    tiene escapar && echo "¿Qué significa el % para cron?"
    tiene sistema && echo "¿Qué campo de más tiene una línea de /etc/cron.d, y dónde va?"
    tiene instalar && echo "crontab ARCHIVO reemplaza todo. ¿Cómo juntás lo que tenías con lo nuevo?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man 5 crontab → /^ +The time and date fields   (los campos, los rangos, el /, los nombres)"
    tiene escapar && echo "  man 5 crontab → /percent"
    tiene sistema && echo "  man 5 crontab → /user name   (los crontab del sistema llevan el usuario)"
    tiene instalar && echo "  man crontab → /-l   y el uso de crontab con un archivo o con -"
    return 0
}

pista3() {
    echo "Del manual (man 5 crontab):"
    echo
    man_extracto crontab.5 '^ +The time and date fields are' '^ +A field may contain' 22
    man_extracto crontab.5 '^ +A field may contain' '^ +Names can also' 12
    tiene escapar && man_extracto crontab.5 'The +.command.' 'Note: The day' 10
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            diaria)   echo "  $T_DM $T_DH * * * /usr/local/bin/$T_PD.sh            # con * en el minuto, corría 60 veces" ;;
            cada)     echo "  */$T_CADA * * * * /usr/local/bin/$T_PC.sh" ;;
            semanal)  echo "  $T_SM $T_SH * * $T_SD /usr/local/bin/$T_PS.sh            # 0 es domingo, 1 lunes…" ;;
            habiles)  echo "  0 $T_HH * * 1-5 /usr/local/bin/$T_PH.sh" ;;
            mensual)  echo "  0 $T_MH $T_MD * * /usr/local/bin/$T_PM.sh" ;;
            leer)     echo "  /usr/local/bin/subir-respaldo.sh   (30 $T_LH * * $T_LD)" ;;
            escapar)  echo "  sed -i 's/%/\\\\%/g' roto.cron       # date +\\%F" ;;
            sistema)  echo "  0 $T_SISH * * * $T_SISU /usr/local/bin/$T_PSIS.sh      # el usuario va antes del comando" ;;
            instalar) echo "  ( crontab -l; cat instalar.cron ) | crontab -      # crontab instalar.cron borraba lo tuyo" ;;
        esac
    done
    echo
    echo "La trampa: * en el minuto es cada minuto; 0 es domingo; % se escapa; crontab ARCHIVO reemplaza todo."
}

despues() {
    cat <<EOF
- MIN HORA DÍA MES DÍASEM comando · * , - / · 0 y 7 domingo · @reboot @daily @weekly @monthly.
- El entorno de cron es mínimo: rutas completas, SHELL=/bin/bash si hace falta, >> log 2>&1, \\%.
- crontab -l / -e / ARCHIVO / - (de la entrada) · -r borra todo. /etc/cron.d y /etc/crontab llevan usuario.
- ¿Corrió? journalctl -u cron (o /var/log/syslog).
Para explorar: /etc/cron.daily, run-parts --test, anacron, /etc/cron.allow.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué * 2 * * * no es "una vez a las 2"?
¿Por qué una tarea que anda en la terminal puede fallar en cron?
¿Qué hace el % en una línea de crontab?
¿Qué diferencia hay entre crontab instalar.cron y ( crontab -l; cat instalar.cron ) | crontab -?
EOF
}
