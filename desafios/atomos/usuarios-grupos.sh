# Átomo: cuentas (passwd, shadow, group, useradd/usermod simulados). Spoiler: contiene la solución.

ATOMO_ID="usuarios-grupos"
ATOMO_TITULO="Cuentas: usuarios y grupos"
ATOMO_ACTO="III"
ATOMO_COMANDOS="getent awk grep cut useradd usermod"
ATOMO_TIEMPO_BASE=420

# uid|nombre|home|shell de sistema
_SIS=("1|daemon|/usr/sbin|/usr/sbin/nologin" "2|bin|/bin|/usr/sbin/nologin" "8|mail|/var/mail|/usr/sbin/nologin"
      "33|www-data|/var/www|/usr/sbin/nologin" "34|backup|/var/backups|/usr/sbin/nologin"
      "105|sshd|/run/sshd|/usr/sbin/nologin" "112|postgres|/var/lib/postgresql|/bin/bash"
      "120|mysql|/nonexistent|/bin/false" "998|jenkins|/var/lib/jenkins|/bin/bash")
_PERSONAS=(ana bruno carla dario elena fede gabi hugo ines juan lara marcos nora pablo)
_SHELLS=(/bin/bash /bin/bash /bin/zsh /usr/bin/fish /usr/sbin/nologin /bin/false)
_HOMES=(/home /home /home /srv /data/usuarios)
_MAX=(30 45 60 90 180 99999)
_GRUPOS=(devs docker web soporte backup-ops auditoria)

_campo() { local IFS='|'; local -a p; read -r -a p <<< "$1"; printf '%s' "${p[$2]}"; }

plan() {
    local -a pool=() s i
    case $NIVEL in
        0) TAREAS=(sistema) ;;
        1) TAREAS=(hogar login) ;;
        2) TAREAS=(bloqueadas vence alta) ;;
        *) pool=(sistema login hogar bloqueadas vence); tomar pool 2 TAREAS
           elegir alta sumar; TAREAS+=("$E") ;;
    esac
    ordenar_tareas sistema login hogar bloqueadas vence alta sumar
    # cuentas de sistema: 5 de la lista (desde nivel 2 aparece nobody, 65534)
    tomar _SIS 5 s; SIS=("0|root|/root|/bin/bash" "${s[@]}")
    (( NIVEL >= 2 )) && SIS+=("65534|nobody|/nonexistent|/usr/sbin/nologin")
    # personas: 6, con UID desde 1000, shell, home y estado de la contraseña
    tomar _PERSONAS 6 PER
    P_UID=(); P_SH=(); P_HOME=(); P_PASS=(); P_MAX=()
    for i in "${!PER[@]}"; do
        P_UID+=($(( 1000 + i )))
        elegir "${_SHELLS[@]}"; P_SH+=("$E")
        if (( NIVEL >= 1 )); then elegir "${_HOMES[@]}"; else E=/home; fi; P_HOME+=("$E/${PER[i]}")
        elegir hash hash hash bloq bloq sin; P_PASS+=("$E")
        elegir "${_MAX[@]}"; P_MAX+=("$E")
    done
    # que haya al menos una bloqueada y una con hash
    P_PASS[0]=hash; P_PASS[1]=bloq; P_PASS[3]=sin
    P_SH[0]=/bin/bash; P_SH[2]=/usr/sbin/nologin
    barajar_juntos
    rnd ${#PER[@]}; T_I=$R
    rnd ${#PER[@]}; T_V=$R
    # alta: una persona nueva con 2 grupos y una shell
    local -a g; tomar _GRUPOS 2 g; T_GRUPOS="${g[0]},${g[1]}"
    elegir /bin/bash /bin/zsh; T_SHELL=$E
    elegir eva olga rita teo; T_NUEVO=$E
    # sumar: alguien que ya está en un grupo, a otro
    tomar _GRUPOS 2 g; T_YA=${g[0]}; T_SUMA=${g[1]}
    rnd ${#PER[@]}; T_S=$R
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · hogar ${PER[T_I]} · vence ${PER[T_V]} · alta $T_NUEVO ($T_SHELL, $T_GRUPOS) · sumar ${PER[T_S]} a $T_SUMA"
}

# mezcla las personas manteniendo juntos sus datos
barajar_juntos() {
    local -a idx=() a b c d e f; local i
    for i in "${!PER[@]}"; do idx+=("$i"); done
    barajar idx
    for i in "${idx[@]}"; do a+=("${PER[i]}"); b+=("${P_SH[i]}"); c+=("${P_HOME[i]}"); d+=("${P_PASS[i]}"); e+=("${P_MAX[i]}"); done
    PER=("${a[@]}"); P_SH=("${b[@]}"); P_HOME=("${c[@]}"); P_PASS=("${d[@]}"); P_MAX=("${e[@]}")
}

_esperado() {
    local i x
    case $1 in
        sistema)    for x in "${SIS[@]}"; do (( $(_campo "$x" 0) < 1000 )) && _campo "$x" 1 && echo; done ;;
        login)      for x in "${SIS[@]}"; do [[ $(_campo "$x" 3) =~ (nologin|false)$ ]] || { _campo "$x" 1; echo; }; done
                    for i in "${!PER[@]}"; do [[ ${P_SH[i]} =~ (nologin|false)$ ]] || echo "${PER[i]}"; done ;;
        bloqueadas) for i in "${!PER[@]}"; do [ "${P_PASS[i]}" = hash ] || echo "${PER[i]}"; done ;;
    esac
    return 0
}

generar() {
    local x i
    {
        for x in "${SIS[@]}"; do
            printf '%s:x:%s:%s:%s:%s:%s\n' "$(_campo "$x" 1)" "$(_campo "$x" 0)" "$(_campo "$x" 0)" "$(_campo "$x" 1)" "$(_campo "$x" 2)" "$(_campo "$x" 3)"
        done
        for i in "${!PER[@]}"; do
            printf '%s:x:%s:%s:%s:%s:%s\n' "${PER[i]}" "$(( 1000 + i ))" "$(( 1000 + i ))" "${PER[i]^}" "${P_HOME[i]}" "${P_SH[i]}"
        done
    } > passwd.txt
    {
        for x in "${SIS[@]}"; do printf '%s:*:20400:0:99999:7:::\n' "$(_campo "$x" 1)"; done
        for i in "${!PER[@]}"; do
            case ${P_PASS[i]} in
                hash) printf '%s:$6$s%02d$h%04dQx8LmZpR2:20410:0:%s:7:::\n' "${PER[i]}" "$i" "$(( i * 37 ))" "${P_MAX[i]}" ;;
                bloq) printf '%s:!$6$s%02d$h%04dQx8LmZpR2:20410:0:%s:7:::\n' "${PER[i]}" "$i" "$(( i * 37 ))" "${P_MAX[i]}" ;;
                sin)  printf '%s:!:20410:0:%s:7:::\n' "${PER[i]}" "${P_MAX[i]}" ;;
            esac
        done
    } > shadow.txt
    {
        echo "root:x:0:"
        echo "sudo:x:27:${PER[0]}"
        echo "$T_YA:x:1500:${PER[T_S]}"
        echo "$T_SUMA:x:1501:"
        for i in "${!PER[@]}"; do echo "${PER[i]}:x:$(( 1000 + i )):"; done
    } > group.txt
    return 0
}

consigna() {
    local t k=1
    echo "passwd.txt, shadow.txt y group.txt son copias de /etc/passwd, /etc/shadow y /etc/group de un servidor."
    for t in "${TAREAS[@]}"; do
        case $t in
            sistema)    echo "$k. Guardá en sistema.txt los nombres de las cuentas con UID menor que 1000 (uno por línea)." ;;
            login)      echo "$k. Guardá en login.txt los nombres de las cuentas que pueden entrar al sistema: las que no tienen"
                        echo "   nologin ni false como shell (una por línea)." ;;
            hogar)      echo "$k. ¿Cuál es el directorio personal de ${PER[T_I]}? Escribilo en hogar.txt." ;;
            bloqueadas) echo "$k. Guardá en bloqueadas.txt las cuentas de PERSONAS (UID 1000 o más, sin contar nobody) que no pueden"
                        echo "   entrar con contraseña: las bloqueadas y las que no tienen una (una por línea)." ;;
            vence)      echo "$k. ¿Cada cuántos días, como máximo, tiene que cambiar su contraseña ${PER[T_V]}? Escribí el número"
                        echo "   en dias.txt." ;;
            alta)       echo "$k. Escribí en alta.sh el comando que crearía la cuenta $T_NUEVO con su directorio personal, con"
                        echo "   $T_SHELL como shell y en los grupos secundarios ${T_GRUPOS/,/ y }. (Se revisa simulado: no se crea nada.)" ;;
            sumar)      echo "$k. Escribí en sumar.sh el comando que agregaría a ${PER[T_S]} al grupo $T_SUMA sin sacarlo de $T_YA."
                        echo "   (Se revisa simulado: no se cambia nada.)" ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t c r ok motivo
    for t in "${TAREAS[@]}"; do
        case $t in
            sistema)    inciso "sistema.txt"; check_conjunto "sistema.txt tiene las cuentas con UID < 1000" sistema.txt "$(_esperado sistema)" ;;
            login)      inciso "login.txt"; check_conjunto "login.txt tiene las cuentas que pueden entrar" login.txt "$(_esperado login)" ;;
            hogar)      inciso "hogar.txt"
                        if [ -f hogar.txt ]; then check_eq "hogar.txt tiene el directorio personal" "${P_HOME[T_I]}" "$(head -n1 hogar.txt | tr -d '\r' | sed 's:/*[[:space:]]*$::')"
                        else fail "hogar.txt tiene el directorio personal" "existe hogar.txt" "no existe"; fi ;;
            bloqueadas) inciso "bloqueadas.txt"; check_conjunto "bloqueadas.txt tiene las cuentas sin contraseña utilizable" bloqueadas.txt "$(_esperado bloqueadas)" ;;
            vence)      inciso "dias.txt"; check_numero "dias.txt tiene el máximo de días" dias.txt "${P_MAX[T_V]}" ;;
            alta)       inciso "alta.sh"
                        if [ ! -f alta.sh ]; then fail "alta.sh tiene el comando" "un archivo alta.sh" "no existe"; continue; fi
                        IFS=$'\t' read -r c r < <(simular alta.sh useradd | grep '^useradd')
                        if [ "${c:-}" != useradd ]; then fail "alta.sh usa el comando de alta" "una llamada al comando que crea cuentas" "ninguna"; continue; fi
                        leer_opciones "$r" "sGgucdekKpb" "shell groups gid uid comment home-dir expiredate skel key password base-dir"
                        if [ -n "${OPT[m]-}${OPT[create-home]-}" ]; then pass "crea el directorio personal"; else fail "crea el directorio personal" "una opción que lo cree" "no está"; fi
                        check_eq "la shell es la pedida" "$T_SHELL" "${OPT[s]-${OPT[shell]-}}"
                        check_eq "los grupos secundarios son los pedidos" "$(conjunto_lista "$T_GRUPOS")" "$(conjunto_lista "${OPT[G]-${OPT[groups]-}}")"
                        check_eq "la cuenta tiene el nombre pedido" "$T_NUEVO" "${POS[-1]-}" ;;
            sumar)      inciso "sumar.sh"
                        ok=0; motivo="ningún comando que cambie grupos"
                        [ -f sumar.sh ] || motivo="no existe sumar.sh"
                        while IFS=$'\t' read -r c r; do
                            case $c in
                                usermod) leer_opciones "$r" "GgsdlLcueUfp" "groups gid shell home login comment uid expiredate inactive password"
                                         if [ -z "${OPT[a]-}${OPT[append]-}" ]; then motivo="usermod sin la opción de sumar: así REEMPLAZA los grupos"
                                         elif ! conjunto_lista "${OPT[G]-${OPT[groups]-}}" | grep -qx "$T_SUMA"; then motivo="usermod no recibe el grupo pedido"
                                         elif [ "${POS[-1]-}" != "${PER[T_S]}" ]; then motivo="usermod no es para la cuenta pedida"
                                         else ok=1; fi ;;
                                gpasswd) leer_opciones "$r" "adMArg" "add delete members administrators"
                                         if [ "${OPT[a]-${OPT[add]-}}" = "${PER[T_S]}" ] && [ "${POS[-1]-}" = "$T_SUMA" ]; then ok=1; else motivo="gpasswd con otros argumentos"; fi ;;
                                adduser) if [ "$r" = "${PER[T_S]}"$'\t'"$T_SUMA" ]; then ok=1; else motivo="adduser con otros argumentos"; fi ;;
                            esac
                        done < <(simular sumar.sh usermod gpasswd adduser)
                        if [ "$ok" = 1 ]; then pass "sumar.sh agrega al grupo sin sacar de los otros"; else fail "sumar.sh agrega al grupo sin sacar de los otros" "sumar, no reemplazar" "$motivo"; fi ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            sistema)    if [ "$roto" = sistema ]; then awk -F: '$3 <= 1000 {print $1}' passwd.txt > sistema.txt
                        else awk -F: '$3 < 1000 {print $1}' passwd.txt > sistema.txt; fi ;;
            login)      if [ "$roto" = login ]; then awk -F: '$3 >= 1000 {print $1}' passwd.txt > login.txt
                        else awk -F: '$7 !~ /(nologin|false)$/ {print $1}' passwd.txt > login.txt; fi ;;
            hogar)      if [ "$roto" = hogar ]; then echo "/home/${PER[T_I]}x" > hogar.txt
                        else grep "^${PER[T_I]}:" passwd.txt | cut -d: -f6 > hogar.txt; fi ;;
            bloqueadas) if [ "$roto" = bloqueadas ]; then awk -F: '$2 ~ /^!\$/ {print $1}' shadow.txt > bloqueadas.txt
                        else awk -F: 'NR == FNR { if ($3 >= 1000 && $1 != "nobody") p[$1] = 1; next } ($1 in p) && $2 ~ /^[!*]/ {print $1}' passwd.txt shadow.txt > bloqueadas.txt; fi ;;
            vence)      if [ "$roto" = vence ]; then grep "^${PER[T_V]}:" shadow.txt | cut -d: -f4 > dias.txt
                        else grep "^${PER[T_V]}:" shadow.txt | cut -d: -f5 > dias.txt; fi ;;
            alta)       if [ "$roto" = alta ]; then echo "useradd -s $T_SHELL -G $T_GRUPOS $T_NUEVO" > alta.sh
                        else echo "sudo useradd -m -s $T_SHELL -G $T_GRUPOS $T_NUEVO" > alta.sh; fi ;;
            sumar)      if [ "$roto" = sumar ]; then echo "usermod -G $T_SUMA ${PER[T_S]}" > sumar.sh
                        else echo "sudo usermod -aG $T_SUMA ${PER[T_S]}" > sumar.sh; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Cada línea de esos archivos es una cuenta o un grupo, con campos separados por dos puntos."
    tiene sistema && echo "¿En qué campo está el UID? ¿Qué herramienta compara NÚMEROS en una columna?"
    tiene login && echo "¿Qué campo decide si alguien puede entrar? ¿Qué valores lo impiden?"
    tiene hogar && echo "¿El directorio personal es siempre /home/NOMBRE, o lo dice algún campo?"
    tiene bloqueadas && echo "En shadow, ¿qué cambia en el segundo campo cuando una cuenta está bloqueada o no tiene contraseña?"
    tiene vence && echo "En shadow, ¿qué campo es el máximo de días? ¿Cuál es el mínimo?"
    tiene alta && echo "El comando de alta hace lo mínimo: ¿qué tenés que pedirle para el home, la shell y los grupos?"
    tiene sumar && echo "¿El comando que cambia los grupos de una cuenta suma o reemplaza? ¿Cómo se le pide que sume?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    { tiene sistema || tiene login || tiene hogar; } && echo "  man 5 passwd   (los siete campos)   ·   man awk → /-F"
    { tiene bloqueadas || tiene vence; } && echo "  man 5 shadow → /encrypted password   y   /maximum password age"
    tiene alta && echo "  man useradd → /-m, --create-home   /-s, --shell   /-G, --groups"
    tiene sumar && echo "  man usermod → /-a, --append   y   /-G, --groups"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene sistema || tiene login || tiene hogar; } && man_extracto passwd.5 '^DESCRIPTION' '^FILES' 30
    { tiene bloqueadas || tiene vence; } && man_extracto shadow.5 '^DESCRIPTION' '^FILES' 40
    tiene alta && { man_opcion useradd -m 6; man_opcion useradd -G 8; man_opcion useradd -s 6; }
    tiene sumar && { man_opcion usermod -a 8; man_opcion usermod -G 10; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            sistema)    echo "  awk -F: '\$3 < 1000 {print \$1}' passwd.txt > sistema.txt" ;;
            login)      echo "  awk -F: '\$7 !~ /(nologin|false)\$/ {print \$1}' passwd.txt > login.txt" ;;
            hogar)      echo "  grep '^${PER[T_I]}:' passwd.txt | cut -d: -f6 > hogar.txt     # ${P_HOME[T_I]}" ;;
            bloqueadas) echo "  awk -F: '\$3 >= 1000 {print \$1}' passwd.txt   # las personas, y en shadow.txt las que empiezan con !"
                        echo "  awk -F: 'NR==FNR {if (\$3>=1000 && \$1!=\"nobody\") p[\$1]=1; next} (\$1 in p) && \$2 ~ /^!/ {print \$1}' passwd.txt shadow.txt > bloqueadas.txt" ;;
            vence)      echo "  grep '^${PER[T_V]}:' shadow.txt | cut -d: -f5 > dias.txt     # campo 5: máximo; el 4 es el mínimo" ;;
            alta)       echo "  echo 'useradd -m -s $T_SHELL -G $T_GRUPOS $T_NUEVO' > alta.sh" ;;
            sumar)      echo "  echo 'usermod -aG $T_SUMA ${PER[T_S]}' > sumar.sh     # sin -a, -G reemplaza todos los grupos" ;;
        esac
    done
    echo
    echo "La trampa: el home y la shell se leen, no se suponen; en shadow, ! es bloqueada; usermod -G sin -a reemplaza."
}

despues() {
    cat <<EOF
- passwd: nombre:x:UID:GID:comentario:home:shell. UID 0 root, 1–999 sistema, 1000+ personas, 65534 nobody.
- shadow: nombre:hash:último:mín:máx:aviso:gracia:vence-cuenta. ! adelante = bloqueada (usermod -L / -U).
- group: nombre:x:GID:miembros-secundarios. El primario sale del campo 4 de passwd.
- getent passwd/group NOMBRE pregunta como el sistema (también LDAP); grep solo mira el archivo.
- useradd -m -s SHELL -G a,b NOMBRE (+ passwd). usermod -aG GRUPO NOMBRE suma; -G solo reemplaza.
- chage -l / passwd -S para mirar; chage -M -m -W -E para cambiar (root).
Para explorar: man login.defs (/UID_MIN), gpasswd -a/-d, userdel -r, chage -d 0.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué la contraseña no está en /etc/passwd, si ahí hay un campo para ella?
¿Por qué no alcanza con mirar el UID para saber si una cuenta puede entrar?
¿Qué le pasa a alguien que estaba en sudo si corrés usermod -G docker sobre su cuenta?
¿Qué diferencia hay entre una cuenta bloqueada y una cuenta vencida?
EOF
}
