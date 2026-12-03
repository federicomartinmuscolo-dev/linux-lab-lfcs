# Lección del Aula · servidor ssh, parte 1 de 2: sshd_config, sus agregados y aplicar los cambios
# sin quedarte afuera. Versión 4 (cápsula). Abre la serie sshd → sshd-acceso (el desafío "sshd" lo
# desbloquea la parte 2). Adentro del contenedor lab, como root.
LECCION_ID=sshd
LECCION_VERSION=4
LECCION_LXD=1
LECCION_TITULO="Servidor ssh 1/2: sshd_config, sus agregados, y aplicar sin quedarte afuera"
LECCION_ATOMO=""
LECCION_MINUTOS=25
LECCION_COMANDOS="sshd"
LECCION_INSTALAR="hacé primero la lección lxd (aula empezar lxd)"
LECCION_APRENDES='sshd_config y los agregados de sshd_config.d: el PRIMER valor que aparece gana; sshd -T muestra la configuración que aplica de verdad; sshd -t revisa antes de aplicar, y reload no corta las sesiones; el puerto en Ubuntu lo abre ssh.socket: daemon-reload y restart ssh.socket'

# ── teoría ──────────────────────────────────────────────────────────────────

TEORIA_TIT[1]="El modelo: un archivo, sus agregados, y el primero que habla gana"
teoria_1() {
    cat <<'EOF'
En la lección de ssh usaste el CLIENTE. Ahora, el SERVIDOR: sshd, el demonio que atiende el
puerto 22 y decide quién entra y cómo. Su configuración está en dos lugares:

   /etc/ssh/sshd_config                    el archivo principal (el que trae el paquete)
     Include /etc/ssh/sshd_config.d/*.conf ← su primera línea útil: los AGREGADOS, en orden
        10-seguridad.conf                     alfabético (por eso empiezan con un número)
        60-cloudimg-settings.conf
     … el resto de sshd_config

La regla que hay que saber: sshd lee todo de arriba abajo y, de cada opción, se queda con el
PRIMER valor que encuentra. Los que vienen después se ignoran, sin aviso.

   10-seguridad.conf     PermitRootLogin no        ← este gana (aparece primero)
   99-mio.conf           PermitRootLogin yes       ← ignorado
   sshd_config           #PermitRootLogin …        ← un comentario: el valor por defecto

Es al revés de lo que uno espera ("el último pisa"): en sshd, el primero gana. Por eso lo
tuyo va en un agregado con número BAJO, y nunca se edita el sshd_config del paquete (una
actualización lo puede reemplazar).

¿Cómo saber qué quedó al final? No leyendo los archivos: preguntándole a sshd.

   sshd -T            la configuración EFECTIVA: cada opción con su valor final, en minúscula
   sshd -T | grep -i ^permitrootlogin

Demo 1: los agregados de lab y lo que sshd -T dice de ellos. Demo 2: un 99 que no hace nada.
EOF
}

TEORIA_TIT[2]="Aplicar: sshd -t, reload, y el puerto (que lo abre systemd)"
teoria_2() {
    cat <<'EOF'
Cambiar un archivo no cambia nada: sshd ya está corriendo con lo que leyó al arrancar.

   sshd -t                     revisa TODO (sin aplicar): si hay un error, archivo y línea
   systemctl reload ssh        le pide a sshd que relea la configuración. Las sesiones
                               abiertas siguen (la tuya también)
   systemctl restart ssh       lo para y lo arranca: casi lo mismo, pero más brusco

   Siempre en este orden: sshd -t, y recién si no dice nada, reload.

El puerto es la excepción. En Ubuntu, el puerto 22 no lo abre sshd: lo abre systemd, con una
unidad .socket (lección de systemd), y le pasa cada conexión a sshd. Con ss -tlnp lo ves:
el que escucha es systemd. Por eso, para cambiar el Port:

   echo 'Port 2222' > /etc/ssh/sshd_config.d/20-puerto.conf
   sshd -t
   systemctl daemon-reload            systemd relee la configuración de ssh y arma el socket
   systemctl restart ssh.socket       cierra el 22 y abre el 2222
   ss -tln                            comprobalo: LISTEN en :2222

Con solo reload (o restart ssh), sshd -T dice 2222 pero ss sigue mostrando el 22.

⚠ La regla de oro con un servidor remoto: antes de cerrar la sesión con la que cambiaste la
  configuración, abrí OTRA y probá que podés entrar. Si te equivocaste, la primera sigue
  abierta para arreglarlo. (En lab entrás con lxc exec: acá no te podés quedar afuera.)

Demo 3: por dentro, quién escucha el puerto 22.
EOF
}

TEORIA_TIT[3]="Errores típicos, machete y dónde leerlo"
teoria_3() {
    cat <<'EOF'
  ✘ agregás PermitRootLogin no en 99-mio.conf y root sigue entrando
    Otro archivo lo definió antes, y el primero gana.   → sshd -T, y un número más bajo
  ✘ editás sshd_config y no cambia nada
    Lo leyó al arrancar.   → sshd -t y systemctl reload ssh
  ✘ reload con un error en la configuración
    sshd -t te lo hubiera dicho: unsupported option, o Bad configuration option, con la línea
  ✘ cambiás el Port, hacés reload y ss sigue mostrando el 22
    Lo escucha ssh.socket.   → systemctl daemon-reload y systemctl restart ssh.socket
  ✘ cerrás la única sesión después de cambiar algo
    Si quedó mal, no volvés a entrar.   → probá desde otra sesión antes de cerrar

Machete:

  /etc/ssh/sshd_config.d/NN-nombre.conf     lo tuyo, con número bajo (el primero gana)
  sshd -T | grep -i ^opción                 el valor que aplica de verdad
  sshd -t                                   revisar · systemctl reload ssh   aplicar
  Port: systemctl daemon-reload && systemctl restart ssh.socket · ss -tln para comprobar
  PermitRootLogin no · PasswordAuthentication no · MaxAuthTries 3 · Port 2222

Dónde leerlo:

  man sshd_config   →  /Include   (el orden)   /PermitRootLogin   /MaxAuthTries
                       y arriba de todo: "the first obtained value will be used"
  man sshd          →  /-T   /-t
EOF
}

preparar() {
    lab_restaurar || return 1
    # un agregado viejo, de "otro administrador", que pisa lo que el paso 4 pide
    en_lab "printf '# heredado del servidor viejo\nMaxAuthTries 10\n' > /etc/ssh/sshd_config.d/01-viejo.conf" >/dev/null 2>&1
}

_efectiva() { en_lab "sshd -T 2>/dev/null | grep -i '^$1 ' | cut -d' ' -f2-" 2>/dev/null; }

# ── demos ───────────────────────────────────────────────────────────────────

DEMO_TIT[1]="los agregados de lab, y lo que sshd -T dice de ellos"
DEMO_CMD[1]='lxc exec $LAB -- grep -n Include /etc/ssh/sshd_config
lxc exec $LAB -- ls /etc/ssh/sshd_config.d
lxc exec $LAB -- bash -c "sshd -T | grep -E \"^(port|permitrootlogin|passwordauthentication|maxauthtries) \""'
DEMO_TXT[1]="El Include está arriba de todo: los agregados se leen ANTES que el resto de sshd_config.
01-viejo.conf lo dejó otro administrador; 60-cloudimg-settings.conf viene con la imagen de
Ubuntu y apaga las contraseñas. sshd -T junta todo: maxauthtries 10 sale de 01-viejo."

DEMO_TIT[2]="por dentro: un 99 que no hace nada, y un 05 que sí"
DEMO_UNO[2]=1
DEMO_CMD[2]='lxc exec $LAB -- bash -c "echo PasswordAuthentication yes > /etc/ssh/sshd_config.d/99-demo.conf
echo con 99-demo.conf: \$(sshd -T | grep ^passwordauthentication)
mv /etc/ssh/sshd_config.d/99-demo.conf /etc/ssh/sshd_config.d/05-demo.conf
echo con 05-demo.conf: \$(sshd -T | grep ^passwordauthentication)
rm /etc/ssh/sshd_config.d/05-demo.conf"'
DEMO_TXT[2]="El mismo archivo, con dos nombres. Como 99, se lee después de 60-cloudimg-settings.conf
(que ya dijo no): ignorado, sin ningún aviso. Como 05, se lee antes: gana. Al final la demo
lo borra, para no tocar lo que vas a hacer en los pasos."

DEMO_TIT[3]="por dentro: quién escucha el puerto 22"
DEMO_CMD[3]='lxc exec $LAB -- ss -tlnp
lxc exec $LAB -- systemctl is-active ssh.socket ssh.service'
DEMO_TXT[3]="En la columna de procesos del puerto 22 dice systemd, no sshd: el socket es de systemd
(ssh.socket), que le pasa cada conexión a sshd. Por eso un cambio de Port se aplica
reiniciando el socket, no el servicio."

# ── pasos ───────────────────────────────────────────────────────────────────

PASO_TIPO[1]=respuesta
PASO_TXT[1]="Adentro de lab: ¿qué valor tiene HOY PermitRootLogin, el que aplica de verdad? (Ninguno
de los archivos lo dice: preguntáselo a sshd.)"
PASO_RESP[1]='prohibit-password|without-password'
PASO_AYUDA[1]="sshd puede mostrar su configuración efectiva, con cada opción en minúscula."
PASO_AYUDA2[1]="sshd -T muestra todas las opciones con su valor final. Filtralo:
sshd -T | grep -i ^permitrootlogin"
PASO_SOL[1]="sshd -T | grep -i '^permitrootlogin' | cut -d' ' -f2"
PASO_OK[1]="prohibit-password: el valor por defecto. root puede entrar, pero solo con una clave
(nunca con contraseña). No es 'yes' ni 'no': por eso conviene preguntarle a sshd -T en vez de
adivinar por lo que dice (o no dice) sshd_config."

PASO_TIPO[2]=respuesta
PASO_TXT[2]="Creá /etc/ssh/sshd_config.d/99-clave.conf con la línea PasswordAuthentication yes. ¿Qué
valor muestra ahora sshd -T para passwordauthentication?"
PASO_RESP[2]='no'
PASO_AYUDA[2]="Creá el archivo y preguntale a sshd -T. ¿Quién definió esa opción antes que tu 99?"
PASO_AYUDA2[2]="echo 'PasswordAuthentication yes' > /etc/ssh/sshd_config.d/99-clave.conf y después
sshd -T | grep ^passwordauthentication. Mirá qué otros archivos hay en sshd_config.d."
PASO_SOL[2]="echo 'PasswordAuthentication yes' > /etc/ssh/sshd_config.d/99-clave.conf; sshd -T | grep '^passwordauthentication' | cut -d' ' -f2"
PASO_OK[2]="no: tu 99 se lee DESPUÉS de 60-cloudimg-settings.conf, que ya dijo no. El primero gana, y
el tuyo se ignora sin aviso. Es la trampa más común de sshd: 'lo puse y no anda'.
(Acá no importa: el yes no hace falta. Pero si fuera PermitRootLogin no, root seguiría entrando.)"

PASO_TXT[3]="Que root no pueda entrar por ssh de ninguna forma (ni con clave): escribilo en un agregado
tuyo, /etc/ssh/sshd_config.d/10-seguridad.conf."
PASO_AYUDA[3]="La opción es PermitRootLogin; el valor que lo prohíbe del todo es el más corto."
PASO_AYUDA2[3]="echo 'PermitRootLogin no' > /etc/ssh/sshd_config.d/10-seguridad.conf, y comprobalo con
sshd -T | grep -i ^permitrootlogin (y sshd -t, que no diga nada)."
PASO_SOL[3]="echo 'PermitRootLogin no' > /etc/ssh/sshd_config.d/10-seguridad.conf"
PASO_OK[3]="sshd -T dice permitrootlogin no: ni con contraseña ni con clave. Para administrar se entra
como una persona (con su clave) y se usa sudo: queda registrado quién hizo qué.
Falta aplicarlo con reload: lo vas a hacer junto con el próximo cambio."
verificar_3() {
    check_eq "sshd -T dice permitrootlogin no" no "$(_efectiva permitrootlogin)"
    if en_lab 'grep -qi "^ *PermitRootLogin *no" /etc/ssh/sshd_config.d/10-seguridad.conf' 2>/dev/null; then pass "está en 10-seguridad.conf"; else fail "está en 10-seguridad.conf" "PermitRootLogin no" "no está"; fi
}

PASO_TXT[4]="Que sshd corte la conexión después de 3 intentos fallidos (MaxAuthTries 3). Agregalo a tu
10-seguridad.conf, y que sshd -T diga 3. Después, aplicá todo sin cortar sesiones."
PASO_AYUDA[4]="Agregalo con >> y preguntale a sshd -T. Si no dice 3, ¿quién lo definió antes?"
PASO_AYUDA2[4]="01-viejo.conf (el agregado heredado) ya dice MaxAuthTries 10, y el 01 se lee antes que
el 10. Sacá esa línea (o el archivo) y aplicá: sshd -t && systemctl reload ssh"
PASO_SOL[4]="echo 'MaxAuthTries 3' >> /etc/ssh/sshd_config.d/10-seguridad.conf && rm /etc/ssh/sshd_config.d/01-viejo.conf && sshd -t && systemctl reload ssh"
PASO_OK[4]="maxauthtries 3. Mientras 01-viejo.conf decía 10, tu línea no valía: el 01 habla primero.
Un agregado viejo olvidado es lo que más hace fallar una configuración 'correcta'.
sshd -t antes de reload: si hay un error, reload lo aplicaría igual (o el servicio no arranca)."
verificar_4() {
    check_eq "sshd -T dice maxauthtries 3" 3 "$(_efectiva maxauthtries)"
    if en_lab 'sshd -t' >/dev/null 2>&1; then pass "sshd -t no encuentra errores"; else fail "sshd -t no encuentra errores" "nada" "un error"; fi
}

PASO_TXT[5]="Que sshd atienda en el puerto 2222 (y ya no en el 22). Comprobá con ss que de verdad
escucha ahí, no solo que sshd -T lo dice."
PASO_AYUDA[5]="Port en un agregado. Pero el puerto lo abre systemd (ssh.socket), no sshd."
PASO_AYUDA2[5]="echo 'Port 2222' > /etc/ssh/sshd_config.d/20-puerto.conf; sshd -t; systemctl daemon-reload;
systemctl restart ssh.socket; ss -tln (tiene que aparecer :2222 y no :22)."
PASO_SOL[5]="echo 'Port 2222' > /etc/ssh/sshd_config.d/20-puerto.conf && sshd -t && systemctl daemon-reload && systemctl restart ssh.socket"
PASO_OK[5]="LISTEN en :2222. daemon-reload hizo que systemd releyera la configuración de ssh (y armara el
socket con el puerto nuevo); restart ssh.socket cerró el 22 y abrió el 2222.
Con solo reload, sshd -T habría dicho 2222, pero ss seguiría mostrando el 22.
Desde afuera, ahora: ssh -p 2222 usuario@IP. Y si hay firewall, el 2222 tiene que estar abierto
(lección de ufw)."
verificar_5() {
    local s; s=$(en_lab 'ss -tln' 2>/dev/null)
    if grep -qE ':2222 ' <<< "$s"; then pass "escucha en el 2222"; else fail "escucha en el 2222" "LISTEN en :2222" "no"; fi
    if grep -qE ':22 ' <<< "$s"; then fail "ya no escucha en el 22" "solo el 2222" "el 22 sigue abierto"; else pass "ya no escucha en el 22"; fi
}

cierre() {
    cat <<'EOF'
  1. ¿Por qué un PermitRootLogin no en 99-mio.conf puede no hacer nada?
  2. ¿Por qué sshd -T es más confiable que leer los archivos?
  3. ¿Por qué un cambio de Port no se aplica con reload en Ubuntu?
  4. ¿Qué hacés antes de cerrar la sesión con la que cambiaste sshd?
EOF
}
