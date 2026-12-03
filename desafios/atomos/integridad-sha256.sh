# Átomo: integridad con sha256sum / md5sum (generar huellas, verificar con -c)
# Spoiler: contiene la solución.

ATOMO_ID="integridad-sha256"
ATOMO_TITULO="huellas sha256 e integridad"
ATOMO_ACTO="I"
ATOMO_COMANDOS="sha256sum md5sum cut awk"
ATOMO_TIEMPO_BASE=420

_contenido() { printf 'ID:%s · lote %s\n' "$1" "$SAL"; }

plan() {
    rnd 100000; SAL=$R
    local -a imgs=(debian.iso ubuntu.iso alpine.iso rescate.img firmware.img router.img) txts=(LEEME.txt notas.txt)
    tomar imgs $(( NIVEL >= 2 ? 4 : 3 )) D_IMG
    D_TXT=("${txts[@]}")
    local -a ent=(app.tar.gz db.sql web.zip lib.so docs.pdf conf.tgz)
    tomar ent 5 E_FILES
    local n=$(( NIVEL >= 2 ? 2 : 1 ))
    E_CORRUPTOS=("${E_FILES[@]:0:$n}")
    E_FALTA=""
    (( NIVEL >= 3 )) && E_FALTA=${E_FILES[n]}
    barajar E_FILES
    elegir "${D_IMG[@]}"; MD5_DE=$E
    local -a pool=()
    case $NIVEL in
        0) TAREAS=(generar) ;;
        1) TAREAS=(generar verificar) ;;
        *) TAREAS=(generar verificar md5) ;;
    esac
    EXP_CORR=$(printf '%s\n' "${E_CORRUPTOS[@]}" ${E_FALTA:+"$E_FALTA"})
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · ${#E_CORRUPTOS[@]} corruptos${E_FALTA:+ · 1 faltante}"
}

generar() {
    local f
    mkdir -p descargas entrega
    for f in "${D_IMG[@]}" "${D_TXT[@]}"; do _contenido "$f" > "descargas/$f"; done
    if tiene verificar; then
        for f in "${E_FILES[@]}"; do _contenido "$f" > "entrega/$f"; done
        (cd entrega && sha256sum "${E_FILES[@]}" > SHA256SUMS)
        for f in "${E_CORRUPTOS[@]}"; do printf 'X' >> "entrega/$f"; done
        [ -n "$E_FALTA" ] && rm -f "entrega/$E_FALTA"
    fi
    return 0
}

consigna() {
    local t k=1
    for t in "${TAREAS[@]}"; do
        case $t in
            generar) echo "$k. Creá descargas/huellas.sha256 con la huella SHA-256 de cada .iso y .img de descargas/"
                     echo "   (los .txt no), en el formato de sha256sum, de modo que parado en descargas/"
                     echo "   la verificación automática de sha256sum funcione con ese archivo." ;;
            verificar) echo "$k. A entrega/ llegaron archivos con su lista de huellas, SHA256SUMS."
                       echo "   Escribí en corruptos.txt el NOMBRE (solo el nombre, uno por línea) de cada"
                       echo "   archivo que no pasa la verificación, por el motivo que sea." ;;
            md5) echo "$k. Escribí en huella-md5.txt solo el hash MD5 (los 32 caracteres) de descargas/$MD5_DE." ;;
        esac
        k=$(( k + 1 ))
    done
    echo
    echo "No modifiques los archivos de descargas/ ni de entrega/."
}

verificar() {
    local t f
    for t in "${TAREAS[@]}"; do
        case $t in
            generar)
                inciso "descargas/huellas.sha256"
                if [ ! -f descargas/huellas.sha256 ]; then fail "existe descargas/huellas.sha256"; continue; fi
                local nombres; nombres=$(awk '{ sub(/^[^ ]+ [ *]/, ""); print }' descargas/huellas.sha256)
                check_conjunto_txt "lista exactamente los .iso y .img" "$(sed 's#^\./##' <<< "$nombres")" "$(printf '%s\n' "${D_IMG[@]}")"
                check_eq "las rutas no tienen carpetas (funciona parado en descargas/)" 0 "$(grep -c / <<< "$nombres")"
                if (cd descargas && sha256sum --quiet -c huellas.sha256 >/dev/null 2>&1); then pass "sha256sum -c huellas.sha256 da OK parado en descargas/"
                else fail "sha256sum -c huellas.sha256 da OK parado en descargas/" "todas OK" "alguna falla o el formato no es válido"; fi ;;
            verificar)
                inciso "corruptos.txt"
                check_conjunto "corruptos.txt tiene exactamente los archivos que fallan" corruptos.txt "$EXP_CORR" ;;
            md5)
                inciso "huella-md5.txt"
                check_numero "huella-md5.txt tiene solo el MD5 de $MD5_DE" huella-md5.txt "$(_contenido "$MD5_DE" | md5sum | cut -d' ' -f1)" ;;
        esac
    done
    inciso "originales"
    local mal=0
    for f in "${D_IMG[@]}" "${D_TXT[@]}"; do [ "$(cat "descargas/$f" 2>/dev/null)" = "$(_contenido "$f")" ] || mal=$(( mal + 1 )); done
    check_eq "descargas/ sigue intacta" 0 "$mal"
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            generar) if [ "$roto" = generar ]; then sha256sum descargas/*.iso descargas/*.img > descargas/huellas.sha256 2>/dev/null
                     else (cd descargas && sha256sum *.iso *.img > huellas.sha256 2>/dev/null); fi ;;
            verificar) if [ "$roto" = verificar ]; then (cd entrega && sha256sum -c SHA256SUMS 2>/dev/null | grep FAILED) > corruptos.txt
                       else (cd entrega && sha256sum -c SHA256SUMS 2>/dev/null | grep -v ': OK$' | cut -d: -f1) > corruptos.txt; fi ;;
            md5) md5sum "descargas/$MD5_DE" | cut -d' ' -f1 > huella-md5.txt ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl generar; }   # error típico: calcular desde afuera (rutas con descargas/)

pista1() {
    cat <<EOF
Una huella (hash) es un resumen del contenido: si cambia un solo byte, cambia la huella.
sha256sum sabe hacer dos cosas: CALCULAR huellas y COMPROBAR una lista de huellas ya hecha.
EOF
    tiene generar && echo "Las rutas que quedan escritas en la lista son las que le pasaste al calcular. ¿Desde dónde tenés que estar parado?"
    tiene verificar && echo "Al comprobar, cada línea dice OK o FAILED. ¿Cómo te quedás solo con los nombres de las que fallaron?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    echo "  man sha256sum → /-c, --check   (y /--quiet)"
    tiene verificar && echo "  para quedarte con una parte de cada línea: man cut → /-d  /-f   ·  man grep → /-v"
    tiene md5 && echo "  man md5sum (igual que sha256sum) · man cut"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    echo "── man sha256sum"
    man_opcion sha256sum -c; man_opcion sha256sum --quiet
    echo "  Formato de cada línea: HUELLA, dos espacios y la RUTA tal como se la pasaste al calcular."
    echo "  Al comprobar, cada línea responde 'RUTA: OK' o 'RUTA: FAILED'."
    return 0
}

solucion() {
    echo "Una solución (hay otras):"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            generar) echo "  cd descargas && sha256sum *.iso *.img > huellas.sha256 && cd ..   # pararse ADENTRO: rutas sin carpeta" ;;
            verificar) echo "  cd entrega && sha256sum -c SHA256SUMS 2>/dev/null | grep -v ': OK\$' | cut -d: -f1 > ../corruptos.txt; cd .." ;;
            md5) echo "  md5sum descargas/$MD5_DE | cut -d' ' -f1 > huella-md5.txt        # o: awk '{print \$1}'" ;;
        esac
    done
}

despues() {
    cat <<EOF
- sha256sum ARCH… imprime "HUELLA  RUTA". Con -c LISTA comprueba cada línea y dice OK / FAILED / FAILED open or read.
- La RUTA queda escrita tal como se la pasaste: si calculás desde afuera (descargas/x.iso), hay que verificar desde afuera.
- Un archivo que falta también falla (FAILED open or read) y avisa por stderr.
- --quiet muestra solo los que fallan; --status no muestra nada y deja la respuesta en el código de salida (\$?).
- MD5 y SHA-1 están rotos para seguridad (se pueden fabricar colisiones); SHA-256 es el estándar actual.
- En ciberseguridad: verificá SIEMPRE la huella de una ISO o un instalador contra la publicada por el proveedor.
Para explorar: sha256sum --status/--ignore-missing/-w, sha512sum, b2sum, cmp, echo \$? después de -c.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué importa desde qué carpeta generás la lista de huellas?
Si un atacante cambia la ISO y también la lista SHA256SUMS del mismo servidor, ¿sirve de algo verificar? ¿Qué lo resuelve?
¿Por qué ya no se recomienda MD5 para comprobar integridad frente a un atacante?
¿Cómo sabría un script si 'sha256sum -c' encontró errores, sin leer la salida?
EOF
}
