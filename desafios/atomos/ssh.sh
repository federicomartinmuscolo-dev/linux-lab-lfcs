# Átomo: ssh con claves, desde tu VM hacia el contenedor lab (entrar con una clave nueva, arreglar
# permisos del servidor y de la privada, un apodo en un config, scp, revocar una clave).
# Cada sala restaura lab y arma usuarios y claves. Spoiler: contiene la solución.

ATOMO_ID="ssh"
ATOMO_TITULO="ssh con claves: entrar, permisos, config, scp y revocar"
ATOMO_ACTO="V"
ATOMO_COMANDOS="ssh ssh-keygen scp"
ATOMO_TIEMPO_BASE=480
ATOMO_REQUIERE="ssh ssh-keygen scp"
ATOMO_INSTALAR="sudo apt install openssh-client (y hacé la lección lxd)"
ATOMO_NECESITA_LAB=1

_USUARIOS=(operador guardia auditor deployer respaldo vigia)

plan() {
    local -a pool=() u
    case $NIVEL in
        0) TAREAS=(entrar) ;;
        1) TAREAS=(config scp) ;;
        2) TAREAS=(permisos revocar privada) ;;
        *) pool=(entrar config scp permisos revocar privada); tomar pool 3 TAREAS ;;
    esac
    ordenar_tareas entrar config scp permisos revocar privada
    tomar _USUARIOS 5 u
    T_UE=${u[0]}; T_UC=${u[1]}; T_UP=${u[2]}; T_UR=${u[3]}; T_UK=${u[4]}
    rnd 900000; T_SECRETO="señal-$(( R + 100000 ))"
    elegir faro torre puente; T_APODO="srv-$E"
    MUTANTE_APLICA=1
    VARIANTE="tareas: ${TAREAS[*]} · entrar como $T_UE · apodo $T_APODO para $T_UC · permisos de $T_UP · revocar en $T_UR · privada de $T_UK"
}

_ip() { local r; r=$(lxc list "$LAB" -c 4 -f csv 2>/dev/null); echo "${r%% *}"; }
# ssh de prueba desde la sala: con una clave, sin tu config ni tu known_hosts
_s() { local k=$1 u=$2; shift 2; ssh -F /dev/null -i "$k" -o BatchMode=yes -o ConnectTimeout=5 -o LogLevel=ERROR -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./.known_hosts "$u@$(_ip)" "$@" 2>/dev/null; }
_instalar() { en_lab "mkdir -p /home/$1/.ssh && cat >> /home/$1/.ssh/authorized_keys && chown -R $1:$1 /home/$1/.ssh && chmod 700 /home/$1/.ssh && chmod 600 /home/$1/.ssh/authorized_keys"; }

generar() {
    lab_restaurar || { echo "no pude restaurar $LAB" >&2; return 1; }
    local u
    for u in "$T_UE" "$T_UC" "$T_UP" "$T_UR" "$T_UK"; do en_lab "useradd -m -s /bin/bash $u" >/dev/null 2>&1; done
    en_lab "echo '$T_SECRETO' > /home/$T_UE/secreto.txt; chown $T_UE:$T_UE /home/$T_UE/secreto.txt" >/dev/null 2>&1
    if tiene config || tiene scp; then
        ssh-keygen -q -t ed25519 -f ./llave -N '' -C rogue >/dev/null 2>&1; _instalar "$T_UC" < llave.pub
        en_lab "echo 'reporte del servidor: $T_SECRETO' > /home/$T_UC/reporte.txt; chown $T_UC:$T_UC /home/$T_UC/reporte.txt" >/dev/null 2>&1
    fi
    if tiene permisos; then
        ssh-keygen -q -t ed25519 -f ./acceso -N '' -C rogue >/dev/null 2>&1; _instalar "$T_UP" < acceso.pub
        en_lab "chmod 777 /home/$T_UP/.ssh; chmod 666 /home/$T_UP/.ssh/authorized_keys" >/dev/null 2>&1
    fi
    if tiene revocar; then
        ssh-keygen -q -t ed25519 -f ./vieja -N '' -C clave-vieja >/dev/null 2>&1
        ssh-keygen -q -t ed25519 -f ./nueva -N '' -C clave-nueva >/dev/null 2>&1
        cat vieja.pub nueva.pub | _instalar "$T_UR"
    fi
    if tiene privada; then
        ssh-keygen -q -t ed25519 -f ./mia -N '' -C rogue >/dev/null 2>&1; _instalar "$T_UK" < mia.pub; chmod 644 mia
    fi
    return 0
}

consigna() {
    local t k=1
    echo "Todo desde tu VM, en la sala, contra el contenedor $LAB (lxc list te da su IP). Como root de $LAB entrás con lxc exec."
    for t in "${TAREAS[@]}"; do
        case $t in
            entrar)   echo "$k. Generá un par de claves propio (en la sala), hacé que puedas entrar a $LAB como $T_UE con él, y guardá"
                      echo "   en secreto.txt (en la sala) el contenido de ~/secreto.txt de $T_UE, leído por ssh." ;;
            config)   echo "$k. Con la clave llave (en la sala), escribí en ssh_config un apodo $T_APODO para entrar como $T_UC, de modo"
                      echo "   que  ssh -F ssh_config $T_APODO  entre sin nada más." ;;
            scp)      echo "$k. Traé a la sala, por scp y con la clave llave, el archivo ~/reporte.txt de $T_UC (que quede como reporte.txt)." ;;
            permisos) echo "$k. La clave acceso ya está en authorized_keys de $T_UP, pero no lo deja entrar. Arreglá lo que está mal en el"
                      echo "   servidor (sin cambiar la clave) para que  ssh -i acceso $T_UP@IP  entre." ;;
            revocar)  echo "$k. $T_UR tiene dos claves autorizadas: vieja y nueva (sus pares están en la sala). Que la vieja ya no entre,"
                      echo "   y la nueva sí." ;;
            privada)  echo "$k. ssh se niega a usar la clave mia (en la sala) para entrar como $T_UK. Arreglalo." ;;
        esac
        k=$(( k + 1 ))
    done
}

verificar() {
    local t k
    for t in "${TAREAS[@]}"; do
        case $t in
            entrar)   inciso "entrar como $T_UE"
                      check_eq "secreto.txt tiene lo de ~/secreto.txt de $T_UE" "$T_SECRETO" "$(head -n1 secreto.txt 2>/dev/null | tr -d '\r')"
                      local ok=0
                      for k in $(en_lab "cut -d' ' -f2 /home/$T_UE/.ssh/authorized_keys 2>/dev/null"); do
                          for p in ./*.pub; do [ -f "$p" ] && grep -qF "$k" "$p" && [ -f "${p%.pub}" ] && [ "$(_s "${p%.pub}" "$T_UE" whoami)" = "$T_UE" ] && ok=1; done
                      done
                      [ $ok = 1 ] && pass "una clave tuya de la sala entra como $T_UE" || fail "una clave tuya de la sala entra como $T_UE" "un par en la sala, con la pública en su authorized_keys" "ninguna entra" ;;
            config)   inciso "ssh_config"
                      [ -f ssh_config ] || { fail "existe ssh_config" "el archivo" "no existe"; continue; }
                      check_eq "ssh -F ssh_config $T_APODO entra como $T_UC" "$T_UC" "$(ssh -F ./ssh_config -o BatchMode=yes -o ConnectTimeout=5 -o LogLevel=ERROR -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./.known_hosts "$T_APODO" whoami 2>/dev/null)" ;;
            scp)      inciso "reporte.txt"; check_eq "reporte.txt llegó a la sala" "reporte del servidor: $T_SECRETO" "$(cat reporte.txt 2>/dev/null)" ;;
            permisos) inciso "$T_UP"
                      check_eq "ssh -i acceso entra como $T_UP" "$T_UP" "$(_s ./acceso "$T_UP" whoami)"
                      check_eq "authorized_keys sigue teniendo la clave" 1 "$(en_lab "grep -c 'rogue' /home/$T_UP/.ssh/authorized_keys" 2>/dev/null)" ;;
            revocar)  inciso "$T_UR"
                      check_eq "la clave nueva entra" "$T_UR" "$(_s ./nueva "$T_UR" whoami)"
                      check_eq "la vieja ya no" "" "$(_s ./vieja "$T_UR" whoami)" ;;
            privada)  inciso "mia"
                      check_eq "ssh usa la clave mia y entra como $T_UK" "$T_UK" "$(_s ./mia "$T_UK" whoami)"
                      check_eq "mia no la puede leer nadie más" "" "$(stat -c %a mia 2>/dev/null | grep -E '[1-7][0-9]$|[0-9][1-7]$')" ;;
        esac
    done
}

_resolver_impl() {
    local roto=$1 t
    for t in "${TAREAS[@]}"; do
        case $t in
            entrar)   ssh-keygen -q -t ed25519 -f ./yo -N '' -C yo >/dev/null 2>&1
                      [ "$roto" = entrar ] || _instalar "$T_UE" < yo.pub
                      _s ./yo "$T_UE" cat secreto.txt > secreto.txt ;;
            config)   if [ "$roto" = config ]; then printf 'Host %s\n    HostName %s\n    User %s\n' "$T_APODO" "$(_ip)" "$T_UC" > ssh_config
                      else printf 'Host %s\n    HostName %s\n    User %s\n    IdentityFile %s/llave\n' "$T_APODO" "$(_ip)" "$T_UC" "$PWD" > ssh_config; fi ;;
            scp)      if [ "$roto" = scp ]; then echo "reporte" > reporte.txt
                      else scp -q -F /dev/null -i ./llave -o BatchMode=yes -o LogLevel=ERROR -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=./.known_hosts "$T_UC@$(_ip):reporte.txt" ./reporte.txt; fi ;;
            permisos) if [ "$roto" = permisos ]; then en_lab "chmod 700 /home/$T_UP/.ssh"
                      else en_lab "chmod 700 /home/$T_UP/.ssh; chmod 600 /home/$T_UP/.ssh/authorized_keys"; fi ;;
            revocar)  if [ "$roto" = revocar ]; then en_lab "sed -i '/clave-nueva/d' /home/$T_UR/.ssh/authorized_keys"
                      else en_lab "sed -i '/clave-vieja/d' /home/$T_UR/.ssh/authorized_keys"; fi ;;
            privada)  if [ "$roto" = privada ]; then chmod 640 mia; else chmod 600 mia; fi ;;
        esac
    done
}
resolver() { _resolver_impl ""; }
mutante() { _resolver_impl "${TAREAS[0]}"; }

pista1() {
    echo "Dos mitades: la privada se queda en la sala; la pública va a ~/.ssh/authorized_keys del usuario en el servidor."
    tiene entrar && echo "¿Cómo generás un par en la sala? ¿Y cómo agregás la pública al servidor si el usuario no tiene contraseña?"
    tiene config && echo "¿Qué cuatro líneas necesita un Host en un config de ssh?"
    tiene scp && echo "¿Cómo se escribe, en scp, un archivo que está del otro lado?"
    tiene permisos && echo "¿Qué permisos acepta sshd para ~/.ssh y authorized_keys? ¿Qué pasa si cualquiera puede escribirlos?"
    tiene revocar && echo "Cada línea de authorized_keys es una clave: ¿cómo reconocés cuál es la vieja?"
    tiene privada && echo "¿Qué dice ssh -v (o el error) sobre los permisos de la clave privada?"
    return 0
}

pista2() {
    echo "Dónde leer:"
    tiene entrar && echo "  man ssh-keygen → /-f   /-N   ·   man sshd → /AUTHORIZED_KEYS FILE FORMAT"
    tiene config && echo "  man ssh_config → /HostName   /IdentityFile   /User"
    tiene scp && echo "  man scp → /-i   y la forma usuario@host:ruta"
    tiene permisos && echo "  man sshd → /StrictModes   ·   man sshd_config → /StrictModes"
    tiene revocar && echo "  man sshd → /AUTHORIZED_KEYS FILE FORMAT   (el comentario del final de cada línea)"
    tiene privada && echo "  man ssh → /-i identity_file   (y los permisos de los archivos en FILES)"
    return 0
}

pista3() {
    echo "Del manual:"
    echo
    { tiene entrar || tiene revocar || tiene permisos; } && man_extracto sshd '^AUTHORIZED_KEYS FILE FORMAT' '^SSH_KNOWN_HOSTS FILE FORMAT' 14
    tiene config && { man_extracto ssh_config '^ +HostName$' '^ +IdentitiesOnly$' 6; man_extracto ssh_config '^ +IdentityFile$' '^ +IgnoreUnknown$' 6; }
    tiene permisos && man_extracto sshd_config '^ +StrictModes$' '^ +Subsystem$' 6
    tiene privada && man_extracto ssh '^ +~/.ssh/id_ed25519' '^ +~/.ssh/id_rsa' 8
    tiene scp && man_opcion scp -i 4
    return 0
}

solucion() {
    echo "Una solución (hay otras), desde la sala:"
    echo
    local t
    for t in "${TAREAS[@]}"; do
        case $t in
            entrar)   echo "  ssh-keygen -t ed25519 -f ./yo -N ''"
                      echo "  cat yo.pub | lxc exec $LAB -- su - $T_UE -c 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys'"
                      echo "  ssh -i ./yo $T_UE@IP cat secreto.txt > secreto.txt" ;;
            config)   echo "  Host $T_APODO / HostName IP / User $T_UC / IdentityFile $PWD/llave      (sin IdentityFile, no sabe qué clave usar)" ;;
            scp)      echo "  scp -i ./llave $T_UC@IP:reporte.txt ." ;;
            permisos) echo "  lxc exec $LAB -- chmod 700 /home/$T_UP/.ssh && lxc exec $LAB -- chmod 600 /home/$T_UP/.ssh/authorized_keys"
                      echo "  (sshd ignora los archivos que cualquiera puede escribir: StrictModes)" ;;
            revocar)  echo "  lxc exec $LAB -- sed -i '/clave-vieja/d' /home/$T_UR/.ssh/authorized_keys      # el comentario la identifica" ;;
            privada)  echo "  chmod 600 mia" ;;
        esac
    done
    echo
    echo "La trampa: permisos flojos de cualquiera de los dos lados y ssh/sshd se niegan; > en vez de >> borra las otras claves."
}

despues() {
    cat <<EOF
- ssh-keygen -t ed25519 -f ARCHIVO -N '' -C comentario · la .pub al servidor, la privada nunca.
- Servidor: ~/.ssh 700, authorized_keys 600, del usuario (StrictModes). Cliente: privada 600.
- ssh -i CLAVE usuario@IP ['comando'] · ~/.ssh/config: Host / HostName / User / IdentityFile.
- scp -i CLAVE origen usuario@IP:destino (y al revés) · rsync -e ssh · ssh-copy-id (con contraseña).
- Revocar: borrar su línea de authorized_keys. sshd_config: PasswordAuthentication no, PermitRootLogin no.
Para explorar: ssh -v, ssh-keyscan, ssh-keygen -R, ssh-agent, ProxyJump.
Variante: $VARIANTE
EOF
}

preguntas() {
    cat <<'EOF'
¿Por qué la clave privada nunca se copia al servidor?
¿Por qué sshd ignora un authorized_keys que cualquiera puede escribir?
¿Cómo le sacás el acceso a una sola clave sin afectar a las demás?
¿Qué guarda known_hosts, y qué significa que una huella cambie?
EOF
}
