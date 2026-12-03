# Lección del Aula · scripts, parte 2 de 2: decidir con if y test (desbloquea "scripts")
# Versión 4 (cápsula). Cierra la serie scripts → scripts-if.
LECCION_ID=scripts-if
LECCION_VERSION=4
LECCION_TITULO="Scripts 2/2: decidir con if, test y [[ ]]"
LECCION_ATOMO=scripts
LECCION_MINUTOS=25
LECCION_COMANDOS="test if then elif else fi"
LECCION_APRENDES='if mira el código de salida: 0 es verdadero; test o [ ]: -e -f -d, = para texto y -eq para números; [[ ]] con comodines y regex; && y ||: cd "$d" || exit 1; avisar por stderr (>&2) y salir con un código'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: if decide con el código de salida"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: todo comando termina con un código ($?). if corre un comando y mira ese
código: 0 es 'verdadero', cualquier otro es 'falso'.

   if grep -q root /etc/passwd; then
       echo "hay root"
   else
       echo "no hay root"
   fi

Para comparar cosas se usa test, que se escribe [ … ] (con espacios: [ es un comando):

   [ -e "$f" ]   existe        [ -f "$f" ]  es un archivo     [ -d "$d" ]  es una carpeta
   [ -r "$f" ]   se puede leer [ -x "$f" ]  ejecutable        [ -s "$f" ]  no está vacío
   [ -z "$s" ]   texto vacío   [ -n "$s" ]  texto no vacío
   [ "$a" = "$b" ]    textos iguales        [ "$a" != "$b" ]  distintos
   [ "$n" -eq 3 ]     números: -eq -ne -lt -le -gt -ge   (= es para TEXTO, -eq para números)
   [ ! -e "$f" ]      negar        [ -f a ] && [ -f b ]   y       [ … ] || [ … ]   o

   [[ … ]] es la versión de bash (no de sh): más cómoda y sin trampas de comillas:
   [[ $nombre == a* ]]   comodín      [[ $ip =~ ^[0-9.]+$ ]]   regex (lección de grep)

   elif para más casos:   if …; then …; elif …; then …; else …; fi

Atajos de una línea, con && y ||:

   mkdir "$d" && echo "creada"          solo si el primero salió bien
   cd "$d" || exit 1                    si falló, salir (¡clásico!)

Avisar y salir bien: los mensajes de error van a stderr, y el código dice qué pasó.

   if [ $# -ne 1 ]; then
       echo "uso: $0 ARCHIVO" >&2       >&2: a stderr (lección de redirecciones)
       exit 2                           2: 'me usaste mal'
   fi

Demos 1 y 2: if con un comando, con [ ] y con [[ ]], -eq contra =, y avisar por stderr.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ [$1 = hola]   →  [Ana: command not found
    [ es un comando: necesita espacios.   → [ "$1" = hola ]
  ✘ [ $nombre = Ana ]  con nombre vacío   →  unary operator expected
    Sin comillas, la variable vacía desaparece: queda [ = Ana ].   → [ "$nombre" = Ana ]
  ✘ [ "$n" > 5 ]
    > es una REDIRECCIÓN: creaste un archivo llamado 5.   → [ "$n" -gt 5 ]
  ✘ el script 'anda', pero cron (lección de cron) dice que falló
    Termina con el código del último comando.   → exit 0 al final si corresponde

Machete:

  if CMD; then …; elif …; else …; fi · [ -e -f -d -r -x -s -z -n ] · = != · -eq -ne -lt -gt
  [[ $s == patrón* ]] · [[ $s =~ regex ]] · CMD && OK || MAL · cd "$d" || exit 1
  echo "uso: …" >&2; exit 2

Dónde leerlo:

  man bash  →  /^CONDITIONAL EXPRESSIONS   (todas las pruebas de [[ ]] y test)
  help test · help if

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf 'una\ndos\ntres\n' > 'mi archivo.txt'
    printf 'uno\ndos\n' > corto.txt
    mkdir -p existe-ya
    printf '#!/bin/bash\nwc -l < "$1"\n' > lineas.sh; chmod +x lineas.sh   # el de la parte 1 (paso 1 de hoy)
}

# corre un script del sandbox con argumentos; imprime "salida|código"
_correr() { local s=$1; shift; local out rc; out=$(bash "$s" "$@" 2>/dev/null); rc=$?; printf '%s|%s' "$out" "$rc"; }
_err() { local s=$1; shift; bash "$s" "$@" 2>&1 >/dev/null; }
_shebang() { [ -f "$1" ] && head -n1 "$1" | grep -qE '^#! ?(/usr)?/bin/(env +)?bash'; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="if con un comando, con [ ] y con [[ ]], y -eq contra ="
DEMO_UNO[1]=1
DEMO_CMD[1]='if grep -q "^root:" /etc/passwd; then echo "grep dio 0: hay root"; fi
n=10; [ "$n" -gt 9 ] && echo "10 -gt 9: verdadero"
[ "10" \< "9" ] && echo "como TEXTO, 10 va antes que 9"
nombre=ana; [[ $nombre == a* ]] && echo "[[ ]] con comodín: empieza con a"'
DEMO_TXT[1]="if mira el código de salida de grep. -gt compara NÚMEROS; < compara TEXTO (alfabético):
como texto, '10' va antes que '9'. [[ ]] entiende comodines (y regex con =~)."

DEMO_TIT[2]="avisar por stderr y salir con un código"
DEMO_UNO[2]=1
DEMO_CMD[2]='cat > uso.sh <<"FIN"
#!/bin/bash
if [ $# -ne 1 ]; then
    echo "uso: $0 ARCHIVO" >&2
    exit 2
fi
echo "ok: $1"
FIN
bash uso.sh; echo "código: $?"
bash uso.sh notas.txt; echo "código: $?"'
DEMO_TXT[2]="Sin argumentos, el if da verdadero: el aviso sale por stderr y el script termina con 2
('me usaste mal'). Con uno, sigue y termina con 0. Quien lo llame (otro script, cron) mira
ese código para saber qué pasó."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Mejorá lineas.sh (el de la parte 1: ya está en el sandbox): si no le pasan exactamente UN argumento, que muestre en stderr
'uso: lineas.sh ARCHIVO' y termine con código 2 (sin intentar contar nada)."
PASO_AYUDA[1]="Un if con \$# al principio, un echo a stderr y exit 2."
PASO_AYUDA2[1]="if [ \$# -ne 1 ]; then echo \"uso: lineas.sh ARCHIVO\" >&2; exit 2; fi  antes del wc.
-ne compara números; >&2 manda el mensaje a stderr."
PASO_SOL[1]="printf '#!/bin/bash\nif [ \$# -ne 1 ]; then\n    echo \"uso: lineas.sh ARCHIVO\" >&2\n    exit 2\nfi\nwc -l < \"\$1\"\n' > lineas.sh"
PASO_OK[1]="Sin argumentos (o con dos), ahora avisa cómo se usa y termina con 2. Con uno, cuenta igual.
El mensaje a stderr: si alguien hace ./lineas.sh > cuenta.txt, el error no se mezcla con los
datos. Y el 2 le avisa al que llamó (otro script, cron) que lo usó mal."
verificar_1() {
    check_eq "sin argumentos termina con 2" 2 "$(_correr lineas.sh | cut -d'|' -f2)"
    check_eq "con dos argumentos termina con 2" 2 "$(_correr lineas.sh corto.txt corto.txt | cut -d'|' -f2)"
    local e; e=$(_err lineas.sh)
    if [[ $e == *'uso: lineas.sh'* ]]; then pass "avisa el uso en stderr"; else fail "avisa el uso en stderr" "uso: lineas.sh ARCHIVO, en stderr" "${e%%$'\n'*}"; fi
    check_eq "con uno, sigue contando" "2|0" "$(_correr lineas.sh corto.txt | tr -d ' ')"
}

PASO_TXT[2]="Creá existe.sh: que reciba una ruta e imprima 'es un archivo', 'es una carpeta' o 'no existe',
y termine con 0 si existe y con 1 si no."
PASO_AYUDA[2]="if / elif / else con [ -f ] y [ -d ]."
PASO_AYUDA2[2]="if [ -f \"\$1\" ]; then echo \"es un archivo\"; elif [ -d \"\$1\" ]; then echo \"es una carpeta\";
else echo \"no existe\"; exit 1; fi. Si no hay exit al final, termina con el código del último
comando (el echo: 0)."
PASO_SOL[2]="printf '#!/bin/bash\nif [ -f \"\$1\" ]; then\n    echo \"es un archivo\"\nelif [ -d \"\$1\" ]; then\n    echo \"es una carpeta\"\nelse\n    echo \"no existe\"\n    exit 1\nfi\n' > existe.sh; chmod +x existe.sh"
PASO_OK[2]="Tres casos, tres respuestas, y el código dice si existe. Así otro script puede hacer:
if ./existe.sh \"\$x\" >/dev/null; then … (sin leer el texto).
-e sería 'existe, sea lo que sea'; -f y -d distinguen."
verificar_2() {
    check_eq "con un archivo" "es un archivo|0" "$(_correr existe.sh corto.txt)"
    check_eq "con una carpeta" "es una carpeta|0" "$(_correr existe.sh existe-ya)"
    check_eq "con algo que no existe" "no existe|1" "$(_correr existe.sh nada-por-aca)"
}

PASO_TXT[3]="Creá suma.sh: que reciba dos números enteros e imprima su suma."
PASO_AYUDA[3]="Las cuentas van entre \$(( ))."
PASO_AYUDA2[3]="echo \$(( \$1 + \$2 )). Adentro de \$(( )) los nombres de variables ni siquiera necesitan \$, pero
con \$1 y \$2 sí (son parámetros)."
PASO_SOL[3]="printf '#!/bin/bash\necho \$(( \$1 + \$2 ))\n' > suma.sh; chmod +x suma.sh"
PASO_OK[3]="./suma.sh 20 22 → 42. bash solo hace cuentas con enteros: \$(( 7 / 2 )) da 3. Para decimales,
awk ('awk \"BEGIN {print 7/2}\"').
Con echo \$1 + \$2 (sin los paréntesis), imprimía el texto '20 + 22'."
verificar_3() {
    check_eq "./suma.sh 20 22" 42 "$(bash suma.sh 20 22 2>/dev/null)"
    check_eq "./suma.sh -5 3" -2 "$(bash suma.sh -5 3 2>/dev/null)"
}

PASO_TXT[4]="Creá carpeta.sh: que reciba un nombre, cree esa carpeta e imprima 'creada'; si no se pudo
(por ejemplo, porque ya existe), que imprima 'no se pudo' y termine con 1. En UNA línea, con && y ||."
PASO_AYUDA[4]="COMANDO && SI_ANDUVO || SI_FALLÓ"
PASO_AYUDA2[4]="mkdir \"\$1\" 2>/dev/null && echo creada || { echo \"no se pudo\"; exit 1; }
Las llaves agrupan dos comandos para el caso del fallo; el 2>/dev/null oculta el error de mkdir."
PASO_SOL[4]="printf '#!/bin/bash\nmkdir \"\$1\" 2>/dev/null && echo creada || { echo \"no se pudo\"; exit 1; }\n' > carpeta.sh; chmod +x carpeta.sh"
PASO_OK[4]="Con una carpeta nueva: creada (0). Con existe-ya: no se pudo (1).
&& y || miran el código del comando anterior, como if. Ojo con A && B || C: C también corre si
B falla (no solo si A falla); para cosas importantes, mejor un if."
verificar_4() {
    rm -rf /tmp/aula-carpeta-prueba
    check_eq "con una carpeta nueva" "creada|0" "$(_correr carpeta.sh /tmp/aula-carpeta-prueba)"
    check_eq "con una que ya existe" "no se pudo|1" "$(_correr carpeta.sh existe-ya)"
    rm -rf /tmp/aula-carpeta-prueba
}

cierre() {
    cat <<'EOF'
  1. ¿Qué mira if para decidir? ¿Qué es 'verdadero' para bash?
  2. ¿Por qué [ necesita espacios? ¿Por qué  [ "$n" > 5 ]  está mal?
  3. ¿Qué diferencia hay entre = y -eq?
EOF
}
