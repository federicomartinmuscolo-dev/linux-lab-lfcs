# Átomo: grep con texto fijo (-c contra el ancla de la estructura, -w, -i, -v, -n, -r -l).
# Las regex (. * [ ] ^ $ -E -o) están en el átomo grep-regex. Spoiler: contiene la solución.

ATOMO_ID="grep"
ATOMO_TITULO="grep: buscar, contar y no caer en falsos positivos"
ATOMO_ACTO="II"
ATOMO_COMANDOS="grep"
ATOMO_TIEMPO_BASE=420

_IPS=(10.0.0.5 10.0.0.17 10.0.1.9 192.168.1.20 192.168.1.33 172.16.0.4 10.0.0.50 192.168.1.2)
_USR=(- ana luis sofi)
_PATHS=(/ /login /api/datos /img/logo.png /item/12 /item/77 /buscar /contacto)
_TOKENS=("PermitRootLogin yes" "PasswordAuthentication yes" "ListenAddress 0.0.0.0" "X11Forwarding yes")
_CONFS=(ssh.conf web.conf app.conf base.conf red.conf copia.conf viejo.conf)

plan() {
    local n i; rnd_entre 25 40; n=$R
    L_IP=(); L_USR=(); L_PATH=(); L_CODE=(); L_BYTES=(); L_MET=()
    for (( i = 0; i < n; i++ )); do
        elegir "${_IPS[@]}"; L_IP[i]=$E
        elegir "${_USR[@]}"; L_USR[i]=$E
        elegir "${_PATHS[@]}"; L_PATH[i]=$E
        elegir 200 200 200 200 301 404 500; L_CODE[i]=$E
        elegir GET GET GET POST; L_MET[i]=$E
        rnd_entre 120 9800; L_BYTES[i]=$R
    done
    # garantías y trampas: 404 en rutas y en bytes con otro código
    L_CODE[0]=404; L_CODE[1]=404
    L_PATH[2]=/item/404;  L_CODE[2]=200
    L_BYTES[3]=404;       L_CODE[3]=301
    rnd_entre 5 $(( n - 1 )); T_ADMIN=$R; L_PATH[T_ADMIN]=/admin
    LOG=""; N404=0
    for (( i = 0; i < n; i++ )); do
        LOG+="${L_IP[i]} - ${L_USR[i]} [24/Nov/2026:1$(( i % 10 )):$(printf %02d $(( i * 7 % 60 ))):00 -0300] \"${L_MET[i]} ${L_PATH[i]} HTTP/1.1\" ${L_CODE[i]} ${L_BYTES[i]}"$'\n'
        [ "${L_CODE[i]}" = 404 ] && N404=$(( N404 + 1 ))
    done
    T_ADMIN=$(( T_ADMIN + 1 ))   # el número de línea, contando desde 1

    # usuarios: la palabra root como palabra completa, y cuáles no mencionan root en ninguna forma
    local -a ul=("root:x:0:0:root:/root:/bin/bash" "chrootuser:x:1001:1001::/srv/jail:/bin/sh"
                 "rootkit detectado en /tmp/.x" "sesión iniciada por root desde tty1" "groot:x:1002:1002::/home/groot:/bin/bash"
                 "el usuario ROOT no existe (mayúsculas)" "ana:x:1000:1000::/home/ana:/bin/bash" "sudo: root : TTY=pts/0"
                 "luis:x:1003:1003::/home/luis:/bin/bash" "sofi:x:1004:1004::/home/sofi:/bin/sh") x
    barajar ul
    USUARIOS=""; ROOT_L=""; SIN_ROOT=""
    for x in "${ul[@]}"; do
        USUARIOS+="$x"$'\n'
        [[ $x =~ (^|[^A-Za-z0-9_])root([^A-Za-z0-9_]|$) ]] && ROOT_L+="$x"$'\n'
        [[ ${x,,} == *root* ]] || SIN_ROOT+="$x"$'\n'
    done

    # configs: el token en 1 a 3 archivos de 5
    local -a c=("${_CONFS[@]}"); barajar c; T_CONFS=("${c[@]:0:5}")
    elegir "${_TOKENS[@]}"; T_TOKEN=$E
    rnd_entre 1 3; T_NCON=$R

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(palabra linea) ;;
        1) TAREAS=(contar invertir) ;;
        2) TAREAS=(contar palabra archivos) ;;
        *) pool=(contar palabra invertir linea archivos); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas contar palabra invertir linea archivos
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $n líneas de log, $N404 con 404 · /admin en la línea $T_ADMIN · '$T_TOKEN' en $T_NCON archivos"
}

generar() {
    printf '%s' "$LOG" > acceso.log
    printf '%s' "$USUARIOS" > usuarios.txt
    if tiene archivos; then
        mkdir -p configs/viejos
        local i f
        # el primero (que siempre tiene el texto) va en la subcarpeta: sin -r no aparece
        for i in "${!T_CONFS[@]}"; do
            f=${T_CONFS[i]}; [ "$i" = 0 ] && f=viejos/$f
            { echo "# $f"; echo "Port 22"; if (( i < T_NCON )); then echo "$T_TOKEN"; fi; echo "UsePAM yes"; } > "configs/$f"
        done
    fi
    return 0
}

_con_token() { grep -rl -F "$T_TOKEN" configs 2>/dev/null | sed 's#^\./##' | LC_ALL=C sort; }

consigna() {
    echo "Archivos de la sala: acceso.log (formato: IP - usuario [fecha] \"pedido\" CÓDIGO BYTES) y usuarios.txt."
    tiene archivos && echo "Además, la carpeta configs/ (con subcarpetas). No modifiques nada de eso."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)   echo "$k. Escribí en n404.txt solo la cantidad de pedidos de acceso.log cuyo CÓDIGO de respuesta es 404." ;;
            palabra)  echo "$k. Guardá en root.txt las líneas de usuarios.txt que mencionan la palabra root"
                      echo "   (en minúsculas y como palabra completa: chrootuser o groot no cuentan)." ;;
            invertir) echo "$k. Guardá en sin-root.txt las líneas de usuarios.txt que NO mencionan root de ninguna forma"
                      echo "   (ni dentro de otra palabra, ni en mayúsculas)." ;;
            linea)    echo "$k. Escribí en linea.txt el NÚMERO de línea de acceso.log donde está el pedido a /admin." ;;
            archivos) echo "$k. Guardá en archivos.txt las rutas de los archivos de configs/ (y sus subcarpetas) que contienen"
                      echo "   el texto: $T_TOKEN   (una por línea, como configs/x.conf)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t enc
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)   inciso "n404.txt"; check_numero "n404.txt tiene la cantidad de respuestas 404" n404.txt "$N404" ;;
            palabra)  inciso "root.txt"; check_contenido "root.txt tiene exactamente las líneas con la palabra root" root.txt "$ROOT_L" ;;
            invertir) inciso "sin-root.txt"; check_contenido "sin-root.txt tiene las líneas sin root" sin-root.txt "$SIN_ROOT" ;;
            linea)    inciso "linea.txt"; check_numero "linea.txt tiene el número de línea de /admin" linea.txt "$T_ADMIN" ;;
            archivos) inciso "archivos.txt"
                      if [ -f archivos.txt ]; then
                          enc=$(sed 's#^\./##' archivos.txt)
                          check_conjunto_txt "archivos.txt tiene los archivos con ese texto" "$enc" "$(_con_token)"
                      else fail "archivos.txt tiene los archivos con ese texto" "existe archivos.txt" "no existe"; fi ;;
        esac
    done
    inciso "originales"
    check_eq "acceso.log sigue intacto" si "$([ "$(cat acceso.log)"$'\n' = "$LOG" ] && echo si || echo no)"
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)   if [ "$roto" = contar ]; then grep -c 404 acceso.log > n404.txt; else grep -c '" 404 ' acceso.log > n404.txt; fi ;;
            palabra)  if [ "$roto" = palabra ]; then grep root usuarios.txt > root.txt; else grep -w root usuarios.txt > root.txt; fi ;;
            invertir) if [ "$roto" = invertir ]; then grep -v root usuarios.txt > sin-root.txt; else grep -vi root usuarios.txt > sin-root.txt; fi ;;
            linea)    if [ "$roto" = linea ]; then echo $(( T_ADMIN - 1 )) > linea.txt; else grep -n '/admin' acceso.log | cut -d: -f1 > linea.txt; fi ;;
            archivos) if [ "$roto" = archivos ]; then grep -l "$T_TOKEN" configs/* 2>/dev/null > archivos.txt; else grep -rl "$T_TOKEN" configs > archivos.txt; fi ;;
        esac
    done
    return 0
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "grep busca el patrón en CUALQUIER lugar de la línea. Antes de contar, mirá las líneas que trae."
    tiene contar && echo "El 404 también puede aparecer en una ruta o en los bytes. ¿Qué hay justo antes y justo después del código?"
    tiene palabra && echo "¿grep tiene un modo que exija que no haya letras pegadas antes ni después?"
    tiene invertir && echo "¿Se puede pedirle a grep las líneas que NO coinciden? ¿Y que no le importen las mayúsculas?"
    tiene linea && echo "¿grep puede decirte en qué número de línea encontró algo?"
    tiene archivos && echo "¿Cómo hacés que grep entre en las subcarpetas, y que te muestre solo los nombres de archivo?"
    return 0
}

pista2() {
    echo "Dónde leer, en 'man grep':"
    echo "  /-c   /-w   /-v   /-i   /-n   /-r   /-l"
    return 0
}

pista3() {
    echo "Del manual (man grep):"
    echo
    tiene palabra && man_opcion grep -w 6
    tiene invertir && { man_opcion grep -v 3; man_opcion grep -i 3; }
    tiene contar && man_opcion grep -c 4
    tiene linea && man_opcion grep -n 3
    tiene archivos && { man_opcion grep -r 5; man_opcion grep -l 4; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar)   echo "  grep -c '\" 404 ' acceso.log > n404.txt     # el código va después de la comilla, entre espacios" ;;
            palabra)  echo "  grep -w root usuarios.txt > root.txt" ;;
            invertir) echo "  grep -vi root usuarios.txt > sin-root.txt     # -v invierte, -i sin mayúsculas" ;;
            linea)    echo "  grep -n /admin acceso.log      # y escribir el número de adelante: echo $T_ADMIN > linea.txt" ;;
            archivos) echo "  grep -rl '$T_TOKEN' configs > archivos.txt     # -r entra en las subcarpetas" ;;
        esac
    done
    echo
    echo "La trampa: grep busca en cualquier parte de la línea; anclá a la estructura y mirá lo que trae antes de contar."
}

despues() {
    cat <<EOF
- grep busca el patrón en CUALQUIER lugar de la línea: en logs, anclá a la estructura ('" 404 ').
- -c cuenta LÍNEAS (no coincidencias): para coincidencias, grep -o x | wc -l.
- -w palabra entera · -i sin mayúsculas · -v invierte · -n número de línea · -r recursivo · -l solo nombres.
- Código de salida: 0 encontró, 1 no, 2 error. -q solo responde.
Para explorar: man grep → /-C (contexto), /-m (máximo), /-F (texto fijo), /--include.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'grep -c 404 acceso.log' da un número mayor que la cantidad real de errores 404?
¿Qué diferencia hay entre 'grep -c x' y 'grep -o x | wc -l'?
¿Qué hace -w y por qué no alcanza con buscar ' root ' con espacios?
¿Por qué grep -l configs/* no encuentra lo que está en las subcarpetas?
EOF
}
