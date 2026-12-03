# inverso.sh — los retos del modo inverso: se muestra una SALIDA y el operador escribe un comando
# que la produzca. Spoiler: cada reto tiene su comando de referencia (INV_REF).
#
# Contrato de un reto (función inv_<id>, se corre con RANDOM ya sembrado, dentro de la carpeta):
#   · crea los archivos del escenario en la carpeta actual
#   · define INV_REF  (el comando de referencia: su salida es la que se muestra)
#             INV_TEMA (en pocas palabras, qué practica)
# INV_ATOMO[id] dice qué átomo tiene que estar desbloqueado para que el reto aparezca.

declare -gA INV_ATOMO=(
    [contar-errores]=grep-regex     [top-ventas]=sort-uniq     [campos]=cut-tr
    [buscar]=find-tamano                 [frecuentes]=sort-uniq     [sumar]=awk-campos
    [reemplazar]=sed-edicion              [rango]=sed-edicion              [mayusculas]=cut-tr
    [diferencias]=diff-parche        [mas-grande]=find-tamano        [columnas]=awk-campos
)
INV_LISTA=(contar-errores top-ventas campos buscar frecuentes sumar reemplazar rango mayusculas
           diferencias mas-grande columnas)

_NOMBRES_INV=(ana bruno carla dario elena fede gabi hugo ines juan lara marcos)
_COSAS_INV=(teclado monitor mouse parlante cable silla lampara mochila)

inv_contar-errores() {
    local i n=$(( 20 + RANDOM % 20 )) nivel
    local -a niveles=(INFO INFO INFO WARN ERROR DEBUG)
    for (( i = 1; i <= n; i++ )); do
        nivel=${niveles[RANDOM % ${#niveles[@]}]}
        printf '2026-11-%02d 10:%02d:%02d %s proceso %d\n' $(( RANDOM % 28 + 1 )) $(( RANDOM % 60 )) $(( RANDOM % 60 )) "$nivel" $(( RANDOM % 900 + 100 ))
    done > app.log
    echo "2026-11-30 23:59:00 INFO sin ERRORes hoy" >> app.log   # trampa: ERROR adentro de otra palabra
    INV_REF="grep -cw ERROR app.log"
    INV_TEMA="contar líneas que tienen una palabra exacta"
}

inv_top-ventas() {
    local i
    for i in "${_NOMBRES_INV[@]}"; do printf '%s,%d\n' "$i" $(( RANDOM % 9000 + 100 )); done > ventas.csv
    local k=$(( 2 + RANDOM % 3 ))
    INV_REF="sort -t, -k2 -nr ventas.csv | head -n $k"
    INV_TEMA="ordenar por una columna numérica y quedarse con los primeros"
}

inv_campos() {
    local i u sh
    local -a shells=(/bin/bash /bin/bash /usr/sbin/nologin /bin/zsh /bin/false)
    {
        echo "root:x:0:0:root:/root:/bin/bash"
        for (( i = 0; i < 8; i++ )); do
            u=${_NOMBRES_INV[i]}; sh=${shells[RANDOM % ${#shells[@]}]}
            printf '%s:x:%d:%d:%s:/home/%s:%s\n' "$u" $(( 1000 + i )) $(( 1000 + i )) "${u^}" "$u" "$sh"
        done
    } > passwd.txt
    INV_REF="grep -v -e nologin -e false passwd.txt | cut -d: -f1,7"
    INV_TEMA="filtrar líneas y cortar campos con un separador"
}

inv_buscar() {
    local d f
    for d in src docs logs tmp src/viejo; do mkdir -p "$d"; done
    for f in src/main.c src/util.c src/viejo/main.c.bak docs/guia.md docs/notas.txt logs/app.log \
             logs/app.log.1 tmp/x.log tmp/cache.bin leeme.txt; do
        printf 'contenido %s\n' "$f" > "$f"
    done
    local ext; ext=$(( RANDOM % 3 ))
    case $ext in
        0) INV_REF="find . -name '*.log' | sort" ;;
        1) INV_REF="find . -type f -name '*.c' | sort" ;;
        2) INV_REF="find . -type d | sort" ;;
    esac
    INV_TEMA="buscar por nombre o por tipo, ordenado"
}

inv_frecuentes() {
    local i n=$(( 30 + RANDOM % 20 ))
    local -a ips=(10.0.0.5 10.0.0.7 192.168.1.20 192.168.1.33 172.16.0.9 10.0.0.12)
    for (( i = 0; i < n; i++ )); do echo "${ips[RANDOM % ${#ips[@]}]}"; done > accesos.txt
    INV_REF="sort accesos.txt | uniq -c | sort -nr | head -n 3"
    INV_TEMA="contar repeticiones y mostrar las más frecuentes"
}

inv_sumar() {
    local i
    local -a cat=(comida transporte libros comida servicios transporte)
    for (( i = 0; i < 14; i++ )); do printf '%s %d\n' "${cat[RANDOM % ${#cat[@]}]}" $(( RANDOM % 500 + 10 )); done > gastos.txt
    INV_REF="awk '{s[\$1] += \$2} END {for (k in s) print k, s[k]}' gastos.txt | sort"
    INV_TEMA="sumar una columna agrupando por otra"
}

inv_reemplazar() {
    local m=$(( RANDOM % 3 ))
    printf '# configuración\nmodo=prueba\npuerto=%d\nusuario=%s\nlog=/var/log/app.log\n' $(( 8000 + RANDOM % 100 )) "${_NOMBRES_INV[RANDOM % 12]}" > config.ini
    case $m in
        0) INV_REF="sed 's/^modo=.*/modo=produccion/' config.ini" ;;
        1) INV_REF="sed '/^#/d' config.ini" ;;
        2) INV_REF="sed 's|/var/log|/srv/log|' config.ini" ;;
    esac
    INV_TEMA="cambiar o borrar líneas de un archivo (sin tocar el archivo)"
}

inv_rango() {
    local i
    for (( i = 1; i <= 15; i++ )); do printf 'línea %02d: %s\n' "$i" "${_COSAS_INV[RANDOM % 8]}"; done > lista.txt
    local a=$(( 2 + RANDOM % 6 )) b
    b=$(( a + 2 + RANDOM % 4 ))
    INV_REF="sed -n '${a},${b}p' lista.txt"
    INV_TEMA="mostrar un rango de líneas"
}

inv_mayusculas() {
    printf 'el servidor %s responde en el puerto %d\ny el respaldo corre a las %d\n' "${_NOMBRES_INV[RANDOM % 12]}" $(( RANDOM % 9000 + 1000 )) $(( RANDOM % 24 )) > nota.txt
    if (( RANDOM % 2 )); then INV_REF="tr 'a-z' 'A-Z' < nota.txt"; else INV_REF="tr -d '0-9' < nota.txt"; fi
    INV_TEMA="transformar caracteres"
}

inv_diferencias() {
    local i
    for (( i = 0; i < 6; i++ )); do echo "${_COSAS_INV[i]}"; done > antes.txt
    cp antes.txt despues.txt
    sed -i "$(( 1 + RANDOM % 6 ))s/.*/${_NOMBRES_INV[RANDOM % 12]}/" despues.txt
    echo "${_COSAS_INV[7]}" >> despues.txt
    INV_REF="diff antes.txt despues.txt"
    INV_TEMA="ver en qué cambiaron dos archivos"
}

inv_mas-grande() {
    local i
    mkdir -p fotos
    for i in 1 2 3 4 5 6; do head -c $(( (RANDOM % 50 + 1) * 1000 )) /dev/zero > "fotos/foto$i.jpg"; done
    INV_REF="ls -S fotos | head -n 2"
    INV_TEMA="ordenar archivos por tamaño"
}

inv_columnas() {
    local i
    for i in "${_NOMBRES_INV[@]:0:8}"; do printf '%s %d %d\n' "$i" $(( RANDOM % 60 + 18 )) $(( RANDOM % 10 + 1 )); done > notas.txt
    local lim=$(( 5 + RANDOM % 3 ))
    INV_REF="awk '\$3 >= $lim {print \$1, \$3}' notas.txt"
    INV_TEMA="filtrar filas por el valor de una columna e imprimir otras"
}
