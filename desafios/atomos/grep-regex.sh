# Átomo: expresiones regulares con grep (-E -o -v, anclas, clases, {n,}). Las opciones con texto fijo
# (-w -c -n -r -l) están en el átomo grep.
# Spoiler: contiene la solución.

ATOMO_ID="grep-regex"
ATOMO_TITULO="expresiones regulares con grep"
ATOMO_ACTO="II"
ATOMO_COMANDOS="grep sort wc"
ATOMO_TIEMPO_BASE=540

_IPS=(10.0.0.5 10.0.0.17 10.0.1.9 192.168.1.20 192.168.1.33 172.16.0.4 10.0.0.50 192.168.1.2)
_USR=(- ana luis root sofi)
_PATHS=(/ /login /api/datos /img/logo.png /item/12 /item/77 /admin /buscar)

plan() {
    local n i; rnd_entre 28 40; n=$R
    L_IP=(); L_USR=(); L_PATH=(); L_CODE=(); L_BYTES=()
    for (( i = 0; i < n; i++ )); do
        elegir "${_IPS[@]}"; L_IP[i]=$E
        elegir "${_USR[@]}"; L_USR[i]=$E
        elegir "${_PATHS[@]}"; L_PATH[i]=$E
        elegir 200 200 200 200 301 404 500 503; L_CODE[i]=$E
        rnd_entre 120 9800; L_BYTES[i]=$R
    done
    # garantías y trampas
    L_CODE[0]=404; L_CODE[1]=404; L_CODE[2]=500; L_CODE[3]=503
    L_IP[2]=10.0.0.5; L_IP[3]=192.168.1.33
    L_PATH[4]=/item/404;  L_CODE[4]=200
    L_PATH[5]=/item/4041; L_CODE[5]=200
    L_BYTES[6]=404;       L_CODE[6]=200
    L_PATH[7]=/api/500;   L_CODE[7]=301; L_IP[7]=172.31.9.9   # IP única: solo un grep sin anclar la mete
    LOG=""; N404=0; local -A ips=()
    for (( i = 0; i < n; i++ )); do
        LOG+="${L_IP[i]} - ${L_USR[i]} [24/Nov/2026:1$(( i % 10 )):$(printf %02d $(( i * 7 % 60 ))):00 -0300] \"GET ${L_PATH[i]} HTTP/1.1\" ${L_CODE[i]} ${L_BYTES[i]}"$'\n'
        [ "${L_CODE[i]}" = 404 ] && N404=$(( N404 + 1 ))
        [[ ${L_CODE[i]} == 50[03] ]] && ips[${L_IP[i]}]=1
    done
    IPS5=$(printf '%s\n' "${!ips[@]}" | LC_ALL=C sort)

    # contactos: emails válidos (en orden) y señuelos
    local -a nombres=(ana.lopez juan_perez sofi99 m.gomez soporte ventas-sur)
    local -a dominios=(correo.com empresa.com.ar mail.org isp.net)
    local -a frases=("Escribile a" "Copiar a" "Respuesta de" "Avisar a" "Lo mandó")
    CONTACTOS=""; EMAILS=""
    local nl; rnd_entre 7 10; nl=$R
    for (( i = 0; i < nl; i++ )); do
        elegir "${frases[@]}"; local fr=$E linea
        elegir "${nombres[@]}"; local u=$E
        elegir "${dominios[@]}"; local d=$E
        case $(( i % 4 )) in
            0) linea="$fr $u@$d por el tema de la factura."; EMAILS+="$u@$d"$'\n' ;;
            1) elegir "${nombres[@]}"; local u2=$E
               linea="$fr $u@$d, con copia a $u2@$d"; EMAILS+="$u@$d"$'\n'"$u2@$d"$'\n' ;;
            2) linea="$fr $u@ (incompleto) o al interno soporte@localhost" ;;
            3) linea="$fr nadie: la dirección @$d quedó vacía y $u@dominio no tiene terminación" ;;
        esac
        CONTACTOS+="$linea"$'\n'
    done

    # configuración con comentarios
    CONF=""; LIMPIO=""
    local -a act=("puerto = 8080" "host = 0.0.0.0" "usuario = web" "workers = 4" "log = /var/log/app.log" "modo = produccion  # no tocar")
    local -a com=("# configuración principal" "# puerto = 80" "#workers = 2")
    (( NIVEL >= 3 )) && com+=("    # comentario con sangría" "	# con tabulación")
    local -a todas=() x
    for x in "${act[@]}"; do todas+=("A$x"); done
    for x in "${com[@]}"; do todas+=("C$x"); done
    todas+=("V" "V")
    (( NIVEL >= 3 )) && todas+=("V   ")
    barajar todas
    for x in "${todas[@]}"; do
        case ${x:0:1} in
            A) CONF+="${x:1}"$'\n'; LIMPIO+="${x:1}"$'\n' ;;
            C) CONF+="${x:1}"$'\n' ;;
            V) CONF+="${x:1}"$'\n' ;;
        esac
    done

    # usuarios: la palabra root como palabra completa
    local -a ul=("root:x:0:0:root:/root:/bin/bash" "chrootuser:x:1001:1001::/srv/jail:/bin/sh"
                 "rootkit detectado en /tmp/.x" "sesión iniciada por root desde tty1" "groot:x:1002:1002::/home/groot:/bin/bash"
                 "el usuario ROOT no existe (mayúsculas)" "ana:x:1000:1000::/home/ana:/bin/bash" "sudo: root : TTY=pts/0")
    barajar ul
    USUARIOS=""; ROOT_L=""
    for x in "${ul[@]}"; do
        USUARIOS+="$x"$'\n'
        [[ $x =~ (^|[^A-Za-z0-9_])root([^A-Za-z0-9_]|$) ]] && ROOT_L+="$x"$'\n'
    done

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(limpio ips) ;;
        1) TAREAS=(emails limpio) ;;
        2) TAREAS=(contar ips emails) ;;
        *) pool=(contar ips emails limpio); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas contar ips palabra emails limpio
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · $n líneas de log · $N404 con 404"
}

generar() {
    printf '%s' "$LOG" > acceso.log
    printf '%s' "$CONTACTOS" > contactos.txt
    printf '%s' "$CONF" > app.conf
    printf '%s' "$USUARIOS" > usuarios.txt
}

consigna() {
    echo "Archivos de la sala: acceso.log (formato: IP - usuario [fecha] \"pedido\" CÓDIGO BYTES),"
    echo "contactos.txt, app.conf y usuarios.txt. No los modifiques."
    echo
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            contar) echo "$k. Escribí en n404.txt solo la cantidad de pedidos de acceso.log cuyo CÓDIGO de respuesta es 404." ;;
            ips) echo "$k. Guardá en ips.txt las IPs que recibieron algún código 500 o 503, una por línea, sin repetir." ;;
            palabra) echo "$k. Guardá en root.txt las líneas de usuarios.txt que mencionan la palabra root"
                     echo "   (en minúsculas y como palabra completa: chrootuser o groot no cuentan)." ;;
            emails) echo "$k. Guardá en emails.txt todas las direcciones de email válidas de contactos.txt, una por línea,"
                    echo "   en el orden en que aparecen. Válida = usuario@dominio.terminación (la terminación tiene"
                    echo "   2 o más letras). El usuario puede tener letras, números, punto, guion y guion bajo." ;;
            limpio) echo "$k. Guardá en limpio.conf las líneas de app.conf que NO son comentarios ni están vacías,"
                    echo "   en el mismo orden. Un comentario empieza con # (puede haber espacios antes)." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar) inciso "n404.txt"; check_numero "n404.txt tiene la cantidad de respuestas 404" n404.txt "$N404" ;;
            ips) inciso "ips.txt"; check_conjunto "ips.txt tiene exactamente las IPs con 500/503" ips.txt "$IPS5"
                 [ -f ips.txt ] && check_eq "ips.txt no repite IPs" 0 "$(sort ips.txt | uniq -d | wc -l)" ;;
            palabra) inciso "root.txt"; check_contenido "root.txt tiene exactamente las líneas con la palabra root" root.txt "$ROOT_L" ;;
            emails) inciso "emails.txt"; check_contenido "emails.txt tiene exactamente los emails válidos, en orden" emails.txt "$EMAILS" ;;
            limpio) inciso "limpio.conf"; check_contenido "limpio.conf tiene solo las líneas activas, en orden" limpio.conf "$LIMPIO" ;;
        esac
    done
    inciso "originales"
    check_eq "los archivos de datos siguen intactos" si "$([ "$(cat acceso.log)"$'\n' = "$LOG" ] && [ "$(cat app.conf; printf x)" = "${CONF}x" ] && echo si || echo no)"
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar) if [ "$roto" = contar ]; then grep -c 404 acceso.log > n404.txt; else grep -cE '" 404 [0-9]+$' acceso.log > n404.txt; fi ;;
            ips) if [ "$roto" = ips ]; then grep -E '50[03]' acceso.log | cut -d' ' -f1 | sort -u > ips.txt
                 else grep -E '" 50[03] [0-9]+$' acceso.log | cut -d' ' -f1 | sort -u > ips.txt; fi ;;
            palabra) if [ "$roto" = palabra ]; then grep root usuarios.txt > root.txt; else grep -w root usuarios.txt > root.txt; fi ;;
            emails) if [ "$roto" = emails ]; then grep -oE '[[:alnum:]._-]+@[[:alnum:].-]+' contactos.txt > emails.txt
                    else grep -oE '[[:alnum:]._-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}' contactos.txt > emails.txt; fi ;;
            limpio) if [ "$roto" = limpio ]; then grep -v '^#' app.conf | grep -v '^$' > limpio.conf
                    else grep -vE '^[[:space:]]*(#|$)' app.conf > limpio.conf; fi ;;
        esac
    done
    return 0
}
resolver() { _resolver_impl ""; }
mutante() {
    local t
    for t in contar ips palabra emails; do tiene "$t" && { _resolver_impl "$t"; return; }; done
    _resolver_impl limpio
}

pista1() {
    cat <<EOF
grep busca un PATRÓN en cada línea. Antes de escribirlo, mirá unas líneas reales (head) y
preguntate: ¿qué distingue EXACTAMENTE lo que busco de lo que se le parece?
EOF
    { tiene contar || tiene ips; } && echo "Log: el 404 también puede aparecer en una ruta o en los bytes. ¿Qué hay justo antes y justo después del código?"
    tiene palabra && echo "Palabra completa: ¿grep tiene un modo que exija que no haya letras pegadas antes ni después?"
    tiene emails && echo "Emails: grep normalmente imprime la LÍNEA entera. ¿Puede imprimir solo la parte que coincide?"
    tiene limpio && echo "Comentarios: ¿cómo decís 'al principio de la línea, quizás espacios, y después #'? ¿Y 'mostrame lo que NO coincide'?"
    return 0
}

pista2() {
    echo "Dónde leer, en 'man grep':"
    echo "  /-E  (extendidas)   /-v  (invertir)   /-c  (contar)   /-o  (solo la coincidencia)   /-w  (palabra)"
    echo "  y la sección /REGULAR EXPRESSIONS: anclas ^ y \$, clases [[:space:]] [[:alpha:]], repeticiones {n,}, alternativa |"
    tiene ips && echo "  para sacar la IP y no repetir: man cut (/-d /-f) y man sort (/-u)"
    return 0
}

pista3() {
    echo "Del manual (man grep):"
    echo
    man_extracto grep '^ {7}-o, --only-matching' '^ {7}-[a-zA-Z]'
    man_extracto grep '^ {7}-w, --word-regexp' '^ {7}-[a-zA-Z]'
    man_extracto grep '^ {7}-v, --invert-match' '^ {7}-[a-zA-Z]'
    man_extracto grep '^ {3}Anchoring' '^ {3}[A-Z]'
    man_extracto grep '^ {3}Repetition' '^ {3}[A-Z]'
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            contar) echo "  grep -cE '\" 404 [0-9]+\$' acceso.log > n404.txt     # el código va después de la comilla y antes de los bytes" ;;
            ips) echo "  grep -E '\" 50[03] ' acceso.log | cut -d' ' -f1 | sort -u > ips.txt" ;;
            palabra) echo "  grep -w root usuarios.txt > root.txt" ;;
            emails) echo "  grep -oE '[[:alnum:]._-]+@[[:alnum:].-]+\\.[[:alpha:]]{2,}' contactos.txt > emails.txt" ;;
            limpio) echo "  grep -vE '^[[:space:]]*(#|\$)' app.conf > limpio.conf    # ni comentario (con sangría) ni línea vacía" ;;
        esac
    done
}

despues() {
    cat <<EOF
- -E activa las ERE: + ? | ( ) {n,m} sin barras. Sin -E (BRE) hay que escribir \\+ \\| \\{ \\}.
- Anclas: ^ inicio de línea, \$ fin. \\b borde de palabra (GNU). -w = el patrón como palabra completa.
- . es CUALQUIER carácter: para un punto literal, \\. o [.].
- Clases POSIX: [[:digit:]] [[:alpha:]] [[:alnum:]] [[:space:]] (incluye tabulación).
- -o imprime cada coincidencia en su línea; -c cuenta LÍNEAS (no coincidencias); -v invierte; -i ignora mayúsculas.
- Contar coincidencias (no líneas): grep -o patrón archivo | wc -l.
- En logs, anclá a la ESTRUCTURA (comillas, espacios, posición) y no al número suelto.
Para explorar: grep -n, -l, -r/-R, -A/-B/-C, -F, -x, -m, -P (Perl), --color, zgrep.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué 'grep -c 404 acceso.log' da un número mayor que la cantidad real de errores 404?
¿Qué diferencia hay entre 'grep -c x' y 'grep -o x | wc -l'?
¿Por qué el punto en una regex puede hacer que coincidan cosas que no esperabas? ¿Cómo lo escapás?
¿Qué hace -w y por qué no alcanza con buscar ' root '?
EOF
}
