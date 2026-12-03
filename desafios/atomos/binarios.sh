# Átomo: binarios y codificación (file, base64, strings, xxd/od, ROT13 con tr)
# Spoiler: contiene la solución.

ATOMO_ID="binarios"
ATOMO_TITULO="binarios y codificación"
ATOMO_ACTO="II"
ATOMO_COMANDOS="file base64 strings xxd od tr"
ATOMO_TIEMPO_BASE=480

_PNG_B64="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="

plan() {
    # muestras/: nombres que mienten sobre el tipo
    local -a nom=(foto.jpg imagen.png notas.txt datos.bin reporte.pdf backup.zip) mix
    tomar nom 5 mix
    M_PNG=${mix[0]}; M_ELF=${mix[1]}; M_GZ=${mix[2]}; M_TXT=${mix[3]}; M_TXT2=${mix[4]}
    # el que se llama .png (si está) no debe ser el PNG real
    if [ "$M_PNG" = imagen.png ]; then M_PNG=${mix[1]}; M_ELF=imagen.png; fi

    local -a pal=(dragon kernel puma lince tango faro)
    elegir "${pal[@]}"; local w=$E; rnd_entre 1000 9999
    CLAVE="$w-$R"
    rnd_entre 2 8; MSG="El servidor de respaldo es 10.0.$R.5 y la clave se cambia el lunes."
    elegir "Atacar al amanecer" "La copia esta en el sotano" "Reunion en la sala Norte"; SECRETO="$E"
    SECRETO_R13=$(printf '%s' "$SECRETO" | tr 'A-Za-z' 'N-ZA-Mn-za-m')

    local -a pool=()
    case $NIVEL in
        0) TAREAS=(base64 tipo) ;;
        1) TAREAS=(tipo strings) ;;
        2) pool=(tipo base64 strings hex rot13); tomar pool 3 TAREAS ;;
        *) TAREAS=(strings hex rot13) ;;
    esac
    ordenar_tareas tipo base64 strings hex rot13
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · PNG real: $M_PNG"
}

generar() {
    mkdir -p muestras
    base64 -d <<< "$_PNG_B64" > "muestras/$M_PNG"
    # encabezado ELF de 64 bits mínimo (alcanza para que file lo reconozca)
    { printf '\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x3e\x00\x01\x00\x00\x00'; head -c 100 /dev/zero; } > "muestras/$M_ELF"
    printf 'informe trimestral\n' | gzip -c > "muestras/$M_GZ"
    printf 'texto común y corriente\n' > "muestras/$M_TXT"
    printf 'otro texto más\n' > "muestras/$M_TXT2"
    printf '%s\n' "$MSG" | base64 > mensaje.b64
    { head -c 3000 /dev/urandom | tr -d 'A-Za-z0-9=-'; printf '\0CLAVE=%s\0' "$CLAVE"; head -c 2000 /dev/urandom | tr -d 'A-Za-z0-9=-'; } > firmware.bin
    printf 'datos de prueba\n' | gzip -c > paquete.gz
    printf '%s\n' "$SECRETO_R13" > secreto.rot13
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo) echo "$k. En muestras/ hay archivos cuyo nombre miente sobre su tipo. Escribí en png.txt solo el"
                  echo "   nombre del que es DE VERDAD una imagen PNG." ;;
            base64) echo "$k. mensaje.b64 está codificado en base64. Guardá el texto original en mensaje.txt." ;;
            strings) echo "$k. Dentro de firmware.bin (un binario) hay escondido un texto CLAVE=… Escribí en clave.txt"
                     echo "   solo el valor (lo que va después del =)." ;;
            hex) echo "$k. Escribí en firma.txt los primeros 4 bytes de paquete.gz en hexadecimal, en minúsculas y"
                 echo "   sin espacios (8 caracteres, como 0a1b2c3d)." ;;
            rot13) echo "$k. secreto.rot13 está cifrado con ROT13 (cada letra corrida 13 lugares). Guardá el texto"
                   echo "   descifrado en secreto.txt." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo) inciso "png.txt"; check_numero "png.txt tiene el nombre del PNG real" png.txt "$M_PNG" ;;
            base64) inciso "mensaje.txt"; check_contenido "mensaje.txt tiene el texto decodificado" mensaje.txt "$MSG"$'\n' ;;
            strings) inciso "clave.txt"; check_numero "clave.txt tiene el valor de la clave" clave.txt "$CLAVE" ;;
            hex) inciso "firma.txt"; check_numero "firma.txt tiene los 4 primeros bytes en hex" firma.txt "$(head -c 4 paquete.gz | od -An -tx1 | tr -d ' \n')" ;;
            rot13) inciso "secreto.txt"; check_contenido "secreto.txt tiene el texto descifrado" secreto.txt "$SECRETO"$'\n' ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo) if [ "$roto" = tipo ]; then (cd muestras && ls *.png 2>/dev/null | head -1) > png.txt; [ -s png.txt ] || echo "$M_TXT" > png.txt
                  else (cd muestras && file * | grep 'PNG image' | cut -d: -f1) > png.txt; fi ;;
            base64) if [ "$roto" = base64 ]; then cp mensaje.b64 mensaje.txt; else base64 -d mensaje.b64 > mensaje.txt; fi ;;
            strings) if [ "$roto" = strings ]; then strings firmware.bin | grep CLAVE > clave.txt
                     else strings firmware.bin | grep '^CLAVE=' | cut -d= -f2 > clave.txt; fi ;;
            hex) if [ "$roto" = hex ]; then xxd -l 4 paquete.gz > firma.txt; else xxd -p -l 4 paquete.gz > firma.txt; fi ;;
            rot13) if [ "$roto" = rot13 ]; then tr 'a-z' 'n-za-m' < secreto.rot13 > secreto.txt
                   else tr 'A-Za-z' 'N-ZA-Mn-za-m' < secreto.rot13 > secreto.txt; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    cat <<EOF
Un archivo es una secuencia de bytes: la extensión del nombre es solo una convención.
Hay herramientas que miran los primeros bytes ("número mágico") para saber qué es,
otras que buscan texto legible dentro de un binario, y otras que muestran los bytes en hex.
EOF
    tiene base64 && echo "base64 representa bytes con letras: la misma herramienta codifica y decodifica."
    tiene rot13 && echo "ROT13 es una sustitución de letras: ¿qué comando 'traduce' un conjunto de caracteres a otro?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene tipo && echo "  man file (y probá: file muestras/*)"
    tiene base64 && echo "  man base64 → /-d"
    tiene strings && echo "  man strings → /-n   (y combinalo con grep y cut)"
    tiene hex && echo "  man xxd → /-p  /-l      ·   alternativa: man od → /-t  /-N"
    tiene rot13 && echo "  man tr: dos conjuntos; pensá A-Z → N-ZA-M (y lo mismo en minúsculas)"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    tiene tipo && { man_extracto file '^DESCRIPTION' '^ {5,7}The second test' 10; }
    tiene base64 && man_opcion base64 -d
    tiene strings && { man_extracto strings '^DESCRIPTION' '^OPTIONS' 10; man_opcion strings -n 4; }
    tiene hex && { man_opcion xxd -p 4; man_opcion xxd -l 4; }
    tiene rot13 && { man_opcion tr -d 2; echo "  tr SET1 SET2: cada carácter de SET1 se cambia por el de la misma posición en SET2."; }
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            tipo) echo "  file muestras/*        # mirás cuál dice 'PNG image data' (era $M_PNG)"
                  echo "  echo $M_PNG > png.txt" ;;
            base64) echo "  base64 -d mensaje.b64 > mensaje.txt" ;;
            strings) echo "  strings firmware.bin | grep '^CLAVE=' | cut -d= -f2 > clave.txt" ;;
            hex) echo "  xxd -p -l 4 paquete.gz > firma.txt      # o: head -c 4 paquete.gz | od -An -tx1 | tr -d ' \\n'" ;;
            rot13) echo "  tr 'A-Za-z' 'N-ZA-Mn-za-m' < secreto.rot13 > secreto.txt" ;;
        esac
    done
}

despues() {
    cat <<EOF
- file identifica el tipo por el CONTENIDO (números mágicos), no por la extensión. Clave en forense y malware.
- Números mágicos: PNG 89 50 4E 47, gzip 1f 8b, ELF 7f 45 4c 46 ("\\x7fELF"), PDF 25 50 44 46 ("%PDF"), zip 50 4b.
- base64 NO es cifrado: es una codificación reversible para pasar bytes como texto. base64 -d decodifica.
- strings extrae secuencias imprimibles de un binario (-n mínimo de caracteres). Útil para ver rutas, claves o URLs.
- xxd muestra bytes en hex (-p plano, -l cuántos, -s desde dónde); xxd -r reconstruye. od -tx1 es la alternativa POSIX.
- ROT13 tampoco es seguro: es su propia inversa (aplicarlo dos veces devuelve el original).
Para explorar: file -i (tipo MIME), xxd -s, xxd -r, hexdump -C, od -c, base64 -w0, strings -t d, sha256sum.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué la extensión de un archivo no alcanza para saber qué es? ¿Qué mira 'file'?
¿Por qué base64 no protege un secreto aunque "no se entienda"?
¿Qué hace strings y por qué es una de las primeras herramientas al analizar un binario sospechoso?
¿Por qué ROT13 aplicado dos veces devuelve el texto original?
EOF
}
