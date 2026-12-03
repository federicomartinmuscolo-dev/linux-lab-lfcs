# Lección del Aula · comodines, parte 1 de 2: el modelo y * ? [ ] (sin desafío propio: lo desbloquea
# comodines-reglas). Versión 4 (cápsula). Parte 2: las reglas que muerden, y las llaves.
LECCION_ID=comodines
LECCION_VERSION=4
LECCION_TITULO="Comodines 1/2: bash reemplaza el patrón, y * ? [ ]"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="echo ls mv cp mkdir"
# bash -c (la demo 1: un programita que cuenta sus argumentos) se explica ahí
LECCION_ADELANTA="bash"
LECCION_APRENDES='bash reemplaza el patrón por los nombres ANTES de correr el comando; * cualquier cosa; ? un carácter; [abc] [a-z] [!0-9]: UNO de esos; echo PATRÓN te muestra en qué se convierte'

# ── teoría ──────────────────────────────────────────────────────────────────
TEORIA_TIT[1]="El modelo: bash reemplaza el patrón ANTES de que arranque el comando"
teoria_1() {
    cat <<'EOF'
Cuando escribís  ls *.txt  parece que ls "entiende" el asterisco. No es así: ls nunca
lo ve. El que lo entiende es bash, y lo resuelve ANTES de ejecutar nada:

   tu línea:    ls *.txt
                   │
                   ▼
   bash:        "¿qué archivos de esta carpeta terminan en .txt?"
                busca en el disco → a.txt  b.txt  c.txt
                   │
                   ▼
   lo que corre: ls a.txt b.txt c.txt         ← ls recibe 3 nombres, sin ningún *

Eso se llama "expansión de nombres" (en inglés pathname expansion, o globbing). Los
símbolos * ? [ ] son COMODINES: describen la forma de un nombre, y bash los cambia
por la lista de nombres reales que tienen esa forma.

Tres consecuencias que vas a usar todo el tiempo:

   1. Funciona con CUALQUIER comando: ls, mv, cp, echo, tu propio script. Ninguno
      "sabe" de comodines: todos reciben la lista ya armada.

   2. Podés VER la lista antes de usarla. echo imprime lo que recibe, así que
      echo PATRÓN  te muestra exactamente en qué lo convirtió bash:

         $ echo fotos/*.jpg
         fotos/img1.jpg fotos/img10.jpg fotos/img2.jpg

      Antes de un mv o de un rm (borra: lección de archivos) con comodines: primero echo.

   3. Los comodines solo encuentran lo que YA EXISTE. Son un filtro sobre los
      archivos de la carpeta. No inventan nombres (eso lo hacen las llaves, parte 2).

Es la misma idea de la lección de redirecciones: bash prepara todo (expande
comodines, conecta mangueras) y recién después arranca el comando, que no se entera
de nada.

Para comprobarlo de verdad, sin creerme:  aula demo 1  le pregunta a un programa
cuántos argumentos recibió.
EOF
}

TEORIA_TIT[2]="Los comodines: * ? [ ] y [! ]"
teoria_2() {
    cat <<'EOF'
Cada comodín describe un pedazo del nombre:

   *        cualquier cantidad de caracteres, también NINGUNO
               img*        img1.jpg  img10.jpg  img3.png  (todo lo que empiece con img)
               *.jpg       todo lo que termine en .jpg
               *log*       todo lo que tenga "log" en cualquier parte

   ?        exactamente UN carácter, el que sea
               img?.jpg    img1.jpg  img2.jpg            (no img10.jpg: ahí van DOS)
               ??.txt      nombres de 2 caracteres más .txt

   [abc]    UN carácter, que sea uno de esos
               [ab].txt    a.txt  b.txt
   [a-c]    UN carácter de ese RANGO
               app-0[1-3].log      app-01.log  app-02.log  app-03.log
   [!0-9]   UN carácter que NO esté en el conjunto  ([^0-9] es lo mismo en bash)
               [!0-9]*.txt         los .txt que no empiezan con un dígito

   Clases, dentro de los corchetes:  [[:digit:]]  [[:alpha:]]  [[:upper:]]  [[:lower:]]
               img[[:digit:]].jpg  img con un solo dígito

⚠ La regla más importante: un [ ] vale por UN SOLO carácter, siempre.

   "los meses del 10 al 12"  NO es  app-[10-12].log
   Para bash, [10-12] es "un carácter que sea 1, o del 0 al 1, o 2": o sea {0, 1, 2}.
   Un solo carácter. Y en app-10.log, después de "app-" hay DOS.

   Lo correcto es pensar carácter por carácter:
      app-1[0-2].log      un 1 fijo, y después un carácter del 0 al 2

⚠ Los comodines distinguen mayúsculas:  *.png  no encuentra  Retrato.PNG
   Para aceptar las dos:  *.[pP][nN][gG]   (cada letra, en mayúscula o minúscula)
   o dos patrones juntos:  *.png *.PNG

Un detalle del orden: bash devuelve la lista ordenada alfabéticamente según el
idioma, no por número. img10.jpg puede salir antes que img2.jpg (y en español,
hasta antes que img1.jpg).

Demos 2 y 3: ? contra *, y la trampa del 10-12.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ app-[10-12].log   para 10 a 12: un [ ] es UN carácter      → app-1[0-2].log
  ✘ rm -r temp*   y se fue también temp-guardar/               → echo temp* antes. Siempre
  ✘ find -name *.log (lección de find) sin comillas: bash expande antes  → '*.log'

Machete:

  *  cualquier cosa · ?  un carácter · [abc] [a-z] [!0-9] [[:upper:]]  uno de esos
  */*.txt  un nivel abajo · echo PATRÓN  ver en qué se convierte

Dónde leerlo:

  man bash  →  /Pathname Expansion   /Pattern Matching
  man 7 glob   →  la referencia completa (si está instalada)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p fotos logs docs
    touch fotos/img1.jpg fotos/img2.jpg fotos/img10.jpg fotos/img3.png fotos/img11.png \
          fotos/Retrato.PNG fotos/.oculta.jpg fotos/notas.txt
    local m
    for m in 01 02 03 04 05 06 07 08 09 10 11 12; do echo "log del mes $m" > "logs/app-$m.log"; done
    echo "log del sistema" > logs/sistema.log
    for m in a b Z 1 2; do echo "doc $m" > "docs/$m.txt"; done
    echo "# notas" > docs/notas.md
}

# ── demos ───────────────────────────────────────────────────────────────────
DEMO_TIT[1]="por dentro: bash expande el patrón antes que el comando"
DEMO_CMD[1]=$(cat <<'EOF'
echo fotos/*
echo "fotos/*"
printf '%s\n' fotos/*.jpg
bash -c 'echo "el programa recibió $# argumentos: $*"' _ fotos/*.jpg
EOF
)
DEMO_TXT[1]="El primer echo recibió la lista de nombres (sin .oculta.jpg: el * no ve ocultos). Con
comillas, bash no expandió y echo imprimió el texto literal. printf '%s\\n' imprime cada
argumento en su línea: se ven los 3 por separado. Y el último es un programita que
cuenta lo que le llegó: 3 argumentos, ningún *. Ningún comando ve el comodín."

DEMO_TIT[2]="? es un solo carácter, * es cualquier cantidad"
DEMO_CMD[2]='echo fotos/img?.*
echo fotos/img*'
DEMO_TXT[2]="img?.* no incluye img10.jpg ni img11.png: después de 'img' hay DOS caracteres antes
del punto, y ? vale por uno solo. img* sí los incluye: * acepta cualquier cantidad.
Fijate también el orden: alfabético según el idioma, no numérico."

DEMO_TIT[3]="los corchetes son UN carácter (la trampa del 10-12)"
DEMO_CMD[3]='echo logs/app-1[0-2].log
echo logs/app-[10-12].log'
DEMO_TXT[3]="[10-12] no es 'del 10 al 12': es UN carácter del conjunto {1, 0-1, 2}. Como ningún
archivo tiene un solo carácter ahí, no hubo coincidencias y bash dejó el patrón
literal. app-1[0-2] piensa carácter por carácter: un 1 fijo y un 0, 1 o 2."

# ── pasos ───────────────────────────────────────────────────────────────────
PASO_TIPO[1]=uso
PASO_TXT[1]="Mostrá en pantalla, con echo, en qué convierte bash el patrón fotos/*"
PASO_USO[1]='echo .*\*'
PASO_AYUDA[1]="echo imprime sus argumentos. Si le pasás un patrón sin comillas, lo que imprime
es la lista que armó bash. Es la forma más segura de probar un patrón."
PASO_AYUDA2[1]="Antes de ejecutar echo, bash ve el * en fotos/*, busca todos los nombres que
hay adentro de fotos/ y reemplaza el patrón por esa lista. echo no hace nada
especial: imprime lo que recibió. La forma:  echo fotos/_  (sin comillas)."
PASO_SOL[1]='echo fotos/*'
PASO_OK[1]="Ahí está la lista que armó bash: cada archivo de fotos/, ya resuelto.
Fijate que no aparece fotos/.oculta.jpg: el * no ve los archivos que empiezan con
punto.
Si lo ponías entre comillas (echo 'fotos/*'), bash no expandía y echo imprimía el
asterisco literal. echo PATRÓN es tu forma de probar cualquier patrón sin riesgo."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="¿Cuántos archivos .jpg (sin contar ocultos) hay en fotos/?"
PASO_RESP[2]='3'
PASO_AYUDA[2]="Un patrón que termine en .jpg, dentro de fotos/. Podés listarlos con ls y
contarlos a mano, o pasarle la lista a wc -l con un pipe (|)."
PASO_AYUDA2[2]="*.jpg es 'cualquier cosa, y después .jpg'. bash lo convierte en la lista de los
.jpg de fotos/ (sin los que empiezan con punto). ls los imprime uno por línea cuando
su salida va a un pipe, y wc -l cuenta líneas."
PASO_SOL[2]='ls fotos/*.jpg | wc -l'
PASO_OK[2]="Tres: img1.jpg, img2.jpg e img10.jpg.
.oculta.jpg también es un .jpg, pero el * no lo ve: el punto inicial hay que
escribirlo.
Fijate que wc no contó nada 'de comodines': contó las líneas que imprimió ls, que a su
vez imprimió los nombres que le pasó bash."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Cuántos archivos de fotos/ coinciden con el patrón img?.*  ?"
PASO_RESP[3]='3'
PASO_AYUDA[3]="? vale exactamente un carácter. Probá el patrón con echo o con ls -d y contá."
PASO_AYUDA2[3]="Leé el patrón carácter por carácter: 'i', 'm', 'g', después UN carácter
cualquiera (el ?), después un punto, y después cualquier cosa (*). En img10.jpg,
entre 'img' y el punto hay dos caracteres: el ? no alcanza."
PASO_SOL[3]='ls -d fotos/img?.* | wc -l'
PASO_OK[3]="Tres: img1.jpg, img2.jpg e img3.png.
img10.jpg e img11.png quedan afuera: tienen DOS caracteres entre 'img' y el punto, y
? vale por uno solo.
Con img*.* entraban los cinco: * acepta cualquier cantidad. Elegir entre ? y * es
elegir qué tan exacto querés ser."

PASO_TXT[4]="Creá logs/q4 y mové ahí los logs del cuarto trimestre: app-10.log, app-11.log y
app-12.log, con UN solo patrón (sin escribir los tres nombres)."
PASO_AYUDA[4]="Los tres empiezan con 'app-1' y después tienen un carácter entre 0 y 2. Un [ ] es
un solo carácter, así que el rango va solo sobre la última cifra. Probalo antes con
echo."
PASO_AYUDA2[4]="Pensalo carácter por carácter: 'app-', después un 1 que es igual en los tres,
después UN carácter que puede ser 0, 1 o 2, y después '.log'. El corchete va solo en
la posición que cambia. Antes del mv:  echo logs/app-1___.log"
PASO_SOL[4]='mkdir logs/q4
mv logs/app-1[0-2].log logs/q4/'
PASO_OK[4]="Los tres meses del cuarto trimestre están en logs/q4.
app-1[0-2].log: el 1 es fijo y el corchete cubre la segunda cifra.
Con app-[10-12].log no se movía nada: para bash es UN carácter de {0, 1, 2}, y mv
recibía el patrón literal y se quejaba de que no existe (demo 3)."
verificar_4() {
    check_existe "existe la carpeta logs/q4" logs/q4 d
    check_conjunto_txt "logs/q4 tiene los meses 10, 11 y 12" "$(ls -A logs/q4 2>/dev/null)" $'app-10.log\napp-11.log\napp-12.log'
    check_eq "en logs/ quedan los meses 01 a 09" 9 "$(find logs -maxdepth 1 -name 'app-0*.log' | wc -l)"
    check_existe "logs/sistema.log sigue en su lugar" logs/sistema.log f
}

PASO_TXT[5]="Creá docs/backup y COPIÁ ahí (sin moverlos) todos los .txt de docs/ cuyo nombre NO
empiece con un número."
PASO_AYUDA[5]="[!0-9] es 'un carácter que no sea un dígito'. Ponelo al principio del patrón y
seguí con *.txt. Para copiar en vez de mover: cp."
PASO_AYUDA2[5]="El ! justo después del [ invierte el conjunto: [!0-9] es cualquier carácter
MENOS un dígito. Al principio del patrón, describe la primera letra del nombre. Después
* para el resto y .txt para el final."
PASO_SOL[5]='mkdir docs/backup
cp docs/[!0-9]*.txt docs/backup/'
PASO_OK[5]="a.txt, b.txt y Z.txt, copiados. 1.txt y 2.txt quedaron afuera.
[!0-9] y [^0-9] son lo mismo en bash: 'cualquier carácter que no sea un dígito'.
Fijate que notas.md no entró: no termina en .txt. Y los originales siguen en docs/,
porque cp copia."
verificar_5() {
    check_existe "existe la carpeta docs/backup" docs/backup d
    check_conjunto_txt "docs/backup tiene los .txt que no empiezan con número" "$(ls -A docs/backup 2>/dev/null)" $'a.txt\nb.txt\nZ.txt'
    check_eq "los originales siguen en docs/ (era copiar)" 5 "$(find docs -maxdepth 1 -name '*.txt' | wc -l)"
}

cierre() {
    cat <<'EOF'
  1. ¿Quién reemplaza el patrón *.jpg: bash o ls? ¿Cuándo?
  2. ¿Qué diferencia hay entre * y ?
  3. ¿Por qué app-[10-12].log no son los meses 10 a 12?
EOF
}
