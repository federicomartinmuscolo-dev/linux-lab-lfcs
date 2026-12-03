# Lección del Aula · sort, parte 2 de 3: ordenar por columnas (sin desafío propio: lo desbloquea uniq)
# Versión 4 (cápsula). Parte 1: la regla de comparación (sort). Parte 3: uniq y el ranking (uniq).
LECCION_ID=sort-columnas
LECCION_VERSION=4
LECCION_TITULO="sort 2/3: ordenar por columnas, -t y -k"
LECCION_ATOMO=
LECCION_MINUTOS=20
LECCION_COMANDOS="sort cut"
LECCION_APRENDES="-t, el separador de columnas; -k5,5: la clave es solo la columna 5; n y r pegadas a la clave; -k5 contra -k5,5; varias claves: la segunda desempata"

VENTAS='fecha,vendedor,producto,cantidad,monto
2026-11-01,ana,teclado,1,15000
2026-11-01,beto,mouse,2,8000
2026-11-02,ana,monitor,1,250000
2026-11-02,carla,teclado,1,15000
2026-11-03,ana,mouse,1,4000
2026-11-03,beto,monitor,1,240000
2026-11-04,dani,cable,3,3000
2026-11-04,ana,cable,1,1000
2026-11-05,beto,teclado,1,16000
2026-11-05,carla,mouse,1,4500'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: ordenar por UNA columna, no por la línea entera"
teoria_1() {
    cat <<'EOF'
Repaso de la parte 1: sort compara líneas enteras, como texto (o como número con -n).
Muchas veces no querés eso, sino ordenar por UNA columna: el monto de una venta, el
tamaño de un archivo, la tercera columna de un log.

   2026-11-02,ana,monitor,1,250000
   └──1─────┘ └2┘ └──3──┘ 4 └─5──┘      con -t, las columnas se cortan en cada coma

   -t,        el separador de columnas es la coma (sin -t, son los espacios)
   -k5,5      la CLAVE de orden es la columna 5: empieza en la 5 y TERMINA en la 5
   -k5,5n     esa clave, comparada como número
   -k5,5nr    como número y de mayor a menor (la r afecta solo a esa clave)

   $ tail -n +2 ventas.csv | sort -t, -k5,5nr | head -n 1
   2026-11-02,ana,monitor,1,250000

   (tail -n +2 saltea la cabecera: 'monto' no es un número, y para -n vale 0)

Para sacar una columna sola, cut -d, -f2 se queda con la 2, cortando en las comas (lo
ves a fondo en la lección de cut).

Demo 1: ordenar por una columna, y la cabecera.
EOF
}

TEORIA_TIT[2]="-k5 contra -k5,5, y varias claves"
teoria_2() {
    cat <<'EOF'
El detalle que más confunde:

   -k5     la clave va desde la columna 5 HASTA EL FINAL de la línea
   -k5,5   la clave es SOLO la columna 5

   Si la columna está al final de la línea, da lo mismo. Si está en el medio, no:

   $ printf 'x,b,2\ny,b,1\n' | sort -t, -k2         $ … | sort -t, -k2,2
   y,b,1                                             x,b,2
   x,b,2                                             y,b,1

   Con -k2 la clave de cada línea es "b,2" y "b,1": gana "b,1". Con -k2,2 la clave
   es "b" en las dos: empatan, y sort desempata comparando la línea entera (x < y).
   Regla práctica: escribí SIEMPRE -kN,N. Nunca te equivocás.

Varias claves: la segunda solo se mira cuando la primera empata.

   sort -t, -k2,2 -k5,5nr    por vendedor y, para el mismo vendedor, por monto de
                             mayor a menor (cada clave con su propio orden)

Demo 2: -k2 contra -k2,2.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ sort -n ventas.csv  y la cabecera queda primera
    "monto" no es un número: para -n vale 0.      → tail -n +2 ventas.csv | sort -n
  ✘ sort -t, -k2  y el orden sale "raro"
    -k2 toma desde la columna 2 hasta el final.    → -k2,2
  ✘ sort -k5,5n  en un CSV, sin -t,
    Sin -t, las columnas se separan por espacios.  → sort -t, -k5,5n

Machete:

  sort -t, -k5,5n f          por la columna 5, como número
  sort -t, -k5,5nr f         lo mismo, de mayor a menor
  sort -t, -k2,2 -k5,5nr f   por la 2, y la 5 desempata
  cut -d, -f2 f              solo la columna 2

Dónde leerlo:

  man sort  →  /-k     (y /KEYDEF: cómo se escribe una clave)     /-t

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    printf '%s\n' "$VENTAS" > ventas.csv
    printf '%s\n' 9 100 25 3 1000 42 > numeros.txt
    printf '%s\n' ana@x.com beto@x.com ana@x.com ana@x.com carla@x.com beto@x.com dani@x.com > suscriptos.txt
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="ordenar por una columna (y la cabecera)"
DEMO_CMD[1]='sort -t, -k5,5n ventas.csv | head -n 3
tail -n +2 ventas.csv | sort -t, -k5,5n | head -n 3'
DEMO_TXT[1]="La cabecera 'monto' no es un número: para -n vale 0 y queda primera. Con tail -n +2
la sacás antes de ordenar."

DEMO_TIT[2]="por dentro: -k2 contra -k2,2"
DEMO_CMD[2]="printf 'x,b,2\ny,b,1\n' | sort -t, -k2
printf 'x,b,2\ny,b,1\n' | sort -t, -k2,2"
DEMO_TXT[2]="Con -k2 la clave es 'desde la columna 2 hasta el final': 'b,2' contra 'b,1', y gana
y. Con -k2,2 la clave es solo 'b' en las dos: empatan, y sort desempata con la línea
entera, donde gana x. Mismo dato, otro orden: por eso conviene escribir siempre -kN,N."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="Guardá en por-monto.csv las ventas SIN la cabecera, ordenadas por monto (columna 5)
de MENOR a MAYOR."
PASO_AYUDA[1]="Primero sacá la cabecera, después sort con separador coma (-t,) y la clave de la
columna 5 como número (-k5,5n)."
PASO_AYUDA2[1]="Para que sort ordene por una columna necesita dos datos: dónde se corta cada
columna (-t, porque es un CSV) y cuál es la clave (-k5,5: empieza y termina en la 5).
La n pegada a la clave dice que esa columna se compara como número. Y la cabecera la
sacás antes con tail -n +2, porque 'monto' para -n vale 0."
PASO_SOL[1]='tail -n +2 ventas.csv | sort -t, -k5,5n > por-monto.csv'
PASO_OK[1]="De 1000 a 250000, sin la cabecera.
-t, le dijo a sort que las columnas se cortan en las comas, y -k5,5n que compare solo
la columna 5, como número.
Sin -t, sort habría buscado columnas separadas por espacios, y en un CSV no hay: la
línea entera era una sola columna. Sin la n, 15000 iba antes que 4000 (orden de
texto)."
verificar_1() {
    [ -f por-monto.csv ] || { fail "existe por-monto.csv" "un archivo" "no existe"; return; }
    check_conjunto "tiene las 10 ventas y no la cabecera" por-monto.csv "$(tail -n +2 <<< "$VENTAS")"
    local m; m=$(cut -d, -f5 por-monto.csv | tr '\n' ' ')
    check_eq "los montos van de menor a mayor" "$(cut -d, -f5 por-monto.csv | sort -n | tr '\n' ' ')" "$m"
}

PASO_TIPO[3]=respuesta
PASO_TXT[3]="¿Qué vendedor hizo la venta de MAYOR monto?"
PASO_RESP[3]='ana'
PASO_AYUDA[3]="Ordená las ventas (sin cabecera) por la columna 5 numérica e invertida, quedate
con la primera línea y mirá el vendedor (o cortalo con cut)."
PASO_AYUDA2[3]="Es el paso 1 dado vuelta: -k5,5nr ordena por la columna 5 como número y de
mayor a menor, así la venta más grande queda arriba. head -n 1 se queda con esa
línea y cut -d, -f2 saca el vendedor."
PASO_SOL[3]='tail -n +2 ventas.csv | sort -t, -k5,5nr | head -n 1 | cut -d, -f2'
PASO_OK[3]="ana, con el monitor de 250000.
Fijate que la r puede ir pegada a la clave: -k5,5nr invierte solo esa columna. Con
varias claves, cada una puede tener su propio orden.
Si te hubieras olvidado la n, como texto '8000' le ganaba a '250000' ('8' > '2'), y
el vendedor era beto: la respuesta mal, sin ningún error."

PASO_TXT[2]="Guardá en por-vendedor.csv las ventas SIN la cabecera, ordenadas por vendedor (columna 2)
y, para el mismo vendedor, por monto (columna 5) de MAYOR a MENOR."
PASO_AYUDA[2]="Dos claves: la primera ordena, la segunda desempata. Cada una puede tener su orden."
PASO_AYUDA2[2]="-k2,2 primero (texto, de la a a la z) y -k5,5nr después (número, de mayor a menor), con
-t, porque es un CSV, y la cabecera afuera con tail -n +2:
tail -n +2 ventas.csv | sort -t, -k2,2 -k5,5nr > por-vendedor.csv"
PASO_SOL[2]='tail -n +2 ventas.csv | sort -t, -k2,2 -k5,5nr > por-vendedor.csv'
PASO_OK[2]="Primero las 4 de ana (de 250000 a 1000), después las de beto, carla y dani.
La segunda clave solo se miró cuando la primera empataba: dentro de cada vendedor.
Sin el ,2 en -k2, la clave habría sido 'ana,monitor,1,250000' entera: otro orden."
verificar_2() { check_contenido "por-vendedor.csv va por vendedor y, dentro de cada uno, por monto de mayor a menor" por-vendedor.csv "$(tail -n +2 <<< "$VENTAS" | sort -t, -k2,2 -k5,5nr)"$'\n'; }

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar, la trampa: corré  printf 'x,b,2\ny,b,1\n' | sort -t, -k2  ¿Qué línea queda
primera?"
PASO_RESP[4]='y,b,1|y'
PASO_AYUDA[4]="Corrélo. Después pensá: con -k2 (sin ,2), ¿hasta dónde llega la clave?"
PASO_AYUDA2[4]="-k2 es 'desde la columna 2 hasta el final': la clave de la primera línea es 'b,2' y la de
la segunda 'b,1'. Compará esas dos claves como texto."
PASO_SOL[4]="printf 'x,b,2\ny,b,1\n' | sort -t, -k2 | head -n 1"
PASO_OK[4]="y,b,1: la clave 'b,1' le ganó a 'b,2'. Con -k2,2 las dos claves serían 'b', empatarían, y
sort desempataría con la línea entera: ahí gana x,b,2 (demo 2).
Por eso la regla práctica: siempre -kN,N."

cierre() {
    cat <<'EOF'
  1. ¿Qué hacen -t y -k? ¿Por qué un CSV necesita -t, ?
  2. ¿Qué diferencia hay entre  -k5  y  -k5,5 ?
  3. Con dos claves, ¿cuándo se mira la segunda?
EOF
}
