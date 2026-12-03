# Lección del Aula · binarios, parte 3 de 3: codificar, ofuscar y cifrar (desbloquea "binarios")
# Versión 4 (cápsula). Cierra la serie bytes → base64 → cifrar.
LECCION_ID=cifrar
LECCION_VERSION=4
LECCION_TITULO="binarios 3/3: codificar, ofuscar y cifrar no son lo mismo"
LECCION_ATOMO=binarios
LECCION_MINUTOS=20
LECCION_COMANDOS="tr gpg"
LECCION_APRENDES="codificar (base64) cambia la forma, sin clave; ofuscar (ROT13) esconde a simple vista, sin clave; cifrar necesita una CLAVE; la autenticación Basic de HTTP es solo base64"

_PNG_B64="iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="
MENSAJE='la reunión se pasó a las 15 hs'
SECRETO='Nos vemos en el Puerto 8080'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="Codificar, ofuscar y cifrar no son lo mismo"
teoria_1() {
    cat <<'EOF'
Las tres cosas "esconden" un texto, pero solo una lo protege:

   CODIFICAR (base64, hex)
      Cambia la forma de escribir los bytes, con una regla PÚBLICA y sin clave.
      Cualquiera lo deshace con base64 -d. Sirve para TRANSPORTAR, no para proteger.

   OFUSCAR (ROT13 y parecidos)
      Una regla fija para que no se lea "a simple vista". Tampoco hay clave.
      ROT13 corre cada letra 13 lugares:  A→N  B→O … M→Z  N→A … Z→M
      Como el alfabeto tiene 26 letras, correr 13 dos veces da la vuelta completa:
      aplicarlo dos veces devuelve el original. El mismo comando cifra y descifra:

         tr 'A-Za-z' 'N-ZA-Mn-za-m'
            A-Z → N-ZA-M : la A va a la N, … la M a la Z, la N a la A, … la Z a la M
            a-z → n-za-m : lo mismo con las minúsculas. Números y signos no cambian.

   CIFRAR (AES, ChaCha20, GPG…)
      Transforma los bytes con un algoritmo y una CLAVE secreta. Sin la clave, no se
      puede volver atrás en un tiempo razonable. Esto sí protege.
         gpg -c archivo          cifra con una contraseña

   (Un HASH, lección de sha256, es otra cosa: no se vuelve atrás; resume el dato.)

Por qué importa en la vida real:

   · La autenticación "Basic" de HTTP manda  Authorization: Basic YWRtaW46c2VjcmV0bw==
     Eso es base64 de "admin:secreto". Sin HTTPS, cualquiera que vea el tráfico lo
     decodifica en un segundo.

Regla: si algo no pidió una CLAVE para leerse, no estaba protegido.

Demos 1 y 2: ROT13 dos veces, y una credencial "protegida" leída en un segundo.
EOF
}

TEORIA_TIT[2]="Errores típicos, machete y dónde leerlo"
teoria_2() {
    cat <<'EOF'
  ✘ creer que base64 o ROT13 protegen algo
    No tienen clave.                          → cifrar con una clave (gpg)
  ✘ 'la contraseña viaja en base64, está protegida'
    Cualquiera la decodifica.                 → HTTPS, que sí cifra el canal
  ✘ confundir un hash con un cifrado
    Un hash no se vuelve atrás (lección de sha256); un cifrado sí, con la clave.

Machete:

  base64 -d f                  deshacer una codificación
  tr 'A-Za-z' 'N-ZA-Mn-za-m'   ROT13 (ida y vuelta, el mismo comando)
  gpg -c f                     cifrar de verdad, con una contraseña

  Regla: si algo no pidió una CLAVE para leerse, no estaba protegido.

Dónde leerlo:

  man tr       →  los rangos: /SETs
  man gpg      →  /--symmetric   (la -c)

Con esto ya podés ir a los pasos: aula paso
EOF
}

preparar() {
    mkdir -p muestras
    base64 -d <<< "$_PNG_B64" > muestras/vacaciones.txt          # el PNG de verdad
    printf 'esto no es una imagen\n' > muestras/logo.png
    echo "datos comprimidos" | gzip -n > muestras/informe.pdf
    printf '%%PDF-1.4\n%% documento\n' > muestras/foto.jpg
    printf '%s' "$MENSAJE" | base64 > mensaje.b64
    { head -c 200 /dev/zero; printf 'CLAVE=dragon42'; head -c 100 /dev/zero
      printf 'version 1.0.3'; head -c 50 /dev/zero; } > firmware.bin
    echo hola | gzip -n > paquete.gz
    tr 'A-Za-z' 'N-ZA-Mn-za-m' <<< "$SECRETO" > secreto.rot13
}

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="ROT13 es su propia inversa"
DEMO_CMD[1]="echo 'Hola Mundo 2026' | tr 'A-Za-z' 'N-ZA-Mn-za-m'
echo 'Hola Mundo 2026' | tr 'A-Za-z' 'N-ZA-Mn-za-m' | tr 'A-Za-z' 'N-ZA-Mn-za-m'"
DEMO_TXT[1]="Cada letra corrida 13 lugares; los números quedan igual. Aplicado dos veces da la
vuelta completa al alfabeto (26 letras) y vuelve al original. Ofuscar no es cifrar."

DEMO_TIT[2]="una credencial 'protegida', leída en un segundo"
DEMO_CMD[2]="echo 'Authorization: Basic YWRtaW46c2VjcmV0bw=='
echo 'YWRtaW46c2VjcmV0bw==' | base64 -d; echo"
DEMO_TXT[2]="Esa es la cabecera que manda un navegador con autenticación Basic. El base64 no pidió
ninguna clave: admin:secreto. Por eso Basic sin HTTPS es como mandar la contraseña en
texto plano."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TXT[1]="secreto.rot13 está 'cifrado' con ROT13 (cada letra corrida 13 lugares). Guardá el
texto descifrado en secreto.txt"
PASO_AYUDA[1]="tr con dos conjuntos: A-Za-z se traduce a N-ZA-Mn-za-m (la teoría lo tiene).
Respetá mayúsculas y minúsculas."
PASO_AYUDA2[1]="tr arma una tabla letra por letra (lección de cut y tr). La lista A-Za-z son las 52
letras; N-ZA-Mn-za-m son las mismas, pero empezando 13 lugares más adelante y dando la
vuelta. Como 13 + 13 = 26, la misma tabla que 'cifra' también 'descifra'. tr lee de
stdin: el archivo entra con <."
PASO_SOL[1]="tr 'A-Za-z' 'N-ZA-Mn-za-m' < secreto.rot13 > secreto.txt"
PASO_OK[1]="'Nos vemos en el Puerto 8080'. El mismo tr que lo ofuscó lo desofuscó: correr 13
lugares dos veces da la vuelta completa al alfabeto.
Los números quedaron igual: ROT13 solo toca letras.
No hizo falta ninguna clave: ofuscar no es cifrar."
verificar_1() { check_contenido "secreto.txt tiene el texto descifrado" secreto.txt "$SECRETO"$'\n'; }

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Interceptaste una cabecera HTTP:  Authorization: Basic YWRtaW46c2VjcmV0bw==
¿Qué usuario y contraseña viajaban? (respondé usuario:contraseña)"
PASO_RESP[2]='admin:secreto'
PASO_AYUDA[2]="La autenticación Basic es base64 de 'usuario:contraseña'. Decodificala."
PASO_AYUDA2[2]="echo YWRtaW46c2VjcmV0bw== | base64 -d (lección de base64)."
PASO_SOL[2]='echo YWRtaW46c2VjcmV0bw== | base64 -d'
PASO_OK[2]="admin:secreto, en un segundo y sin ninguna clave. Eso es lo que 've' cualquiera en la red
si el sitio no usa HTTPS.
Codificar no protege: solo cambia la forma de escribir los bytes."

PASO_TIPO[3]=respuesta
PASO_TXT[3]="Si a secreto.rot13 le aplicás ROT13 DOS veces, ¿te queda el mismo archivo? (si o no)"
PASO_RESP[3]='si|sí'
PASO_AYUDA[3]="Pensalo con el alfabeto: 26 letras, y ROT13 corre cada una 13 lugares."
PASO_AYUDA2[3]="13 + 13 = 26: la vuelta completa. Probalo:
tr 'A-Za-z' 'N-ZA-Mn-za-m' < secreto.rot13 | tr 'A-Za-z' 'N-ZA-Mn-za-m'"
PASO_SOL[3]="[ \"\$(tr 'A-Za-z' 'N-ZA-Mn-za-m' < secreto.rot13 | tr 'A-Za-z' 'N-ZA-Mn-za-m')\" = \"\$(cat secreto.rot13)\" ] && echo si || echo no"
PASO_OK[3]="Sí: dos vueltas de 13 son 26, el alfabeto entero. Por eso el mismo comando 'cifra' y
'descifra'. Y por eso no protege nada: no hay ninguna clave que adivinar.
César usaba lo mismo con 3 lugares: ROT3. Cualquier corrimiento fijo se rompe probando los 25."

PASO_TIPO[4]=respuesta
PASO_TXT[4]="Para cerrar: de las tres, ¿cuál protege de verdad un dato? (codificar, ofuscar o cifrar)"
PASO_RESP[4]='cifrar|cifrarlo|cifrado'
PASO_AYUDA[4]="¿Cuál de las tres necesita una clave para volver atrás?"
PASO_AYUDA2[4]="Codificar y ofuscar tienen reglas públicas y fijas. Solo una usa una CLAVE secreta."
PASO_SOL[4]='echo cifrar'
PASO_OK[4]="Cifrar: sin la clave, no se puede volver atrás en un tiempo razonable.
base64 transporta, ROT13 esconde a simple vista, y solo un cifrado (AES, GPG) protege.
Con esto aprobás la serie y se desbloquea el desafío binarios."

cierre() {
    cat <<'EOF'
  1. ¿Qué diferencia hay entre codificar, ofuscar y cifrar? Dá un ejemplo de cada uno.
  2. ¿Por qué ROT13 aplicado dos veces devuelve el original?
  3. ¿Por qué la autenticación Basic sin HTTPS no protege la contraseña?
EOF
}
