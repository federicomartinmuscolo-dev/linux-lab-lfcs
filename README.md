# linux-lab-lfcs · aprender Linux de cero a la LFCS, en la terminal

Un laboratorio para aprender Linux **desde cero** y llegar a la certificación **LFCS** (Linux Foundation Certified System Administrator). No hace falta saber nada antes: la primera lección arranca con `pwd` y `cd`.

Todo pasa en tu terminal, en una máquina virtual que podés romper sin miedo. Tiene dos partes que trabajan juntas:

```
        AULA  (estudiar)                           DESAFÍOS  (fijar)
  teoría → demos → pasos guiados            salas al azar, sin ayuda, con repaso espaciado
  ~/aula/sandbox · se puede romper           ~/rogue/sala · nunca dos salas iguales
  comando: aula                              comando: rogue
                 │                                          ▲
                 └──── aprobar la lección DESBLOQUEA ───────┘
                       su desafío
```

**¿Por qué dos?** Para un tema nuevo, lo que más rinde es ver ejemplos resueltos y practicar con ayuda a mano. Una vez que el tema se entiende, lo que lo fija es recordarlo **sin ayuda**, en variantes distintas y espaciado en el tiempo. El Aula hace lo primero y los Desafíos lo segundo. Y como cada desafío se desbloquea al aprobar su lección, nunca te toca algo que no estudiaste.

**Un camino progresivo.** Las lecciones van en orden y ninguna usa un comando que no se haya enseñado antes. Si un texto nombra algo de más adelante, te dice dónde se ve ("lo vas a ver en la lección de permisos"). Un control automático (`pruebas/progresion.sh`) lo revisa en las 119 lecciones.

El idioma es castellano rioplatense (con voseo). Los comandos, las páginas de `man` y el examen LFCS están en inglés: el lab te enseña a leerlos.

---

## Índice

1. [Qué necesitás](#1-qué-necesitás)
2. [Puesta a punto: VMware y Ubuntu Server](#2-puesta-a-punto-vmware-y-ubuntu-server)
3. [Instalar el lab](#3-instalar-el-lab)
4. [El Aula: estudiar](#4-el-aula-estudiar)
5. [Los Desafíos: fijar](#5-los-desafíos-fijar)
6. [La rutina diaria](#6-la-rutina-diaria)
7. [Contenido](#7-contenido)
8. [Cobertura de la LFCS](#8-cobertura-de-la-lfcs)
9. [Si algo falla](#9-si-algo-falla)
10. [Para quien quiera colaborar](#10-para-quien-quiera-colaborar)

---

## 1. Qué necesitás

| | Mínimo | Recomendado |
| :-- | :-- | :-- |
| Computadora | 8 GB de RAM y una CPU de 64 bits con la virtualización activada en el BIOS/UEFI (Intel VT-x o AMD-V) | 16 GB de RAM |
| Espacio libre en disco | 50 GB (+ 10 GB del disco de práctica del Acto VII) | 80 GB |
| Programa de virtualización | VMware Workstation Pro (Windows o Linux) o VMware Fusion (Mac) | — |
| Sistema dentro de la VM | **Ubuntu Server 26.04 LTS** | — |
| Internet | para instalar, y en algunas lecciones (paquetes, LXD, Docker) | — |

¿Por qué Ubuntu Server 26.04? Las lecciones se escribieron y se probaron ahí, con su salida real. Ubuntu 26.04 trae dos novedades que las lecciones explican: los comandos básicos (`ls`, `cp`, `chown`…) en una versión escrita en Rust (uutils) y `sudo-rs` como `sudo`. Con otra versión de Ubuntu casi todo funciona igual, pero algunos mensajes cambian.

¿Por qué una VM? Porque vas a romper cosas a propósito, y porque el examen LFCS es sobre un servidor Linux de verdad. Con WSL2 (en Windows) se pueden hacer los actos 0 a IV, pero el Acto V (con root, en contenedores LXD) necesita una VM.

## 2. Puesta a punto: VMware y Ubuntu Server

### 2.1 Instalar VMware

1. **VMware Workstation Pro** es gratis para uso personal, educativo y comercial. Se descarga del portal de soporte de Broadcom (pide crear una cuenta gratuita). En Mac, el equivalente es **VMware Fusion**.
2. Instalalo con las opciones por defecto y reiniciá si te lo pide.
3. Si al encender una VM aparece un error de virtualización, activá **Intel VT-x / AMD-V (SVM)** en el BIOS/UEFI de tu computadora. En Windows, si tenés Hyper-V o WSL2, VMware convive con ellos (puede andar un poco más lento).

> ¿Preferís VirtualBox? Sirve igual: los pasos son equivalentes (memoria, disco, red NAT y la ISO).

### 2.2 Bajar Ubuntu Server

Descargá la ISO de **Ubuntu Server 26.04 LTS** desde la página oficial de Ubuntu (*Download → Ubuntu Server*). Es un archivo `.iso` de unos 3 GB.

### 2.3 Crear la máquina virtual

En VMware Workstation: **File → New Virtual Machine…**

| Pantalla | Qué elegir |
| :-- | :-- |
| Tipo de configuración | **Custom (advanced)** (o *Typical*, si preferís menos pantallas) |
| Instalación del sistema | **I will install the operating system later** (así VMware no usa su "Easy Install", que con Ubuntu Server suele fallar) |
| Sistema operativo | **Linux → Ubuntu 64-bit** |
| Nombre | `lab-lfcs` (o el que quieras) |
| Procesadores | 2 (o más) |
| Memoria | **4096 MB** como mínimo; 6144–8192 MB si podés (Docker, en el Acto V, corre adentro de un contenedor) |
| Red | **NAT** (la VM sale a internet a través de tu computadora) |
| Disco | **50 GB**, *Store virtual disk as a single file* (no hace falta reservarlo todo ahora) |

Antes de encenderla: **Edit virtual machine settings → CD/DVD → Use ISO image file**, elegí la ISO de Ubuntu Server y marcá *Connect at power on*.

### 2.4 Instalar Ubuntu Server

Encendé la VM. El instalador es de texto: se maneja con las flechas, Tab, Espacio (marcar) y Enter.

| Pantalla | Qué elegir |
| :-- | :-- |
| Idioma | **Español** (recomendado: el `--help` de los comandos sale en castellano, como en las lecciones; las páginas de `man` siguen en inglés, como en el examen) |
| Teclado | el de tu teclado (por ejemplo *Spanish (Latin American)* o *Spanish*). Si dudás, usá *Identify keyboard* |
| Tipo de instalación | **Ubuntu Server** (NO la versión *minimized*: le faltan las páginas de `man`, que son tu única ayuda en el examen) |
| Red | dejá lo que detecta (DHCP en la interfaz `ens33` o parecida) |
| Proxy y mirror | dejá los valores por defecto |
| Almacenamiento | **Use an entire disk**, con *Set up this disk as an LVM group* marcado. En el resumen, el volumen `ubuntu-lv` suele ocupar solo la mitad del disco: elegí `ubuntu-lv` → *Edit* y poné el tamaño máximo |
| Perfil | tu nombre, el nombre del servidor (`lab-lfcs`), tu usuario y una contraseña que recuerdes (la vas a usar con `sudo`) |
| Ubuntu Pro | *Skip for now* |
| SSH | **Install OpenSSH server** marcado (así entrás desde la terminal de tu computadora, con copiar y pegar) |
| Snaps destacados | ninguno |

Esperá a que termine, elegí **Reboot now** y, si te pide sacar el disco de instalación, apretá Enter. Entrá con tu usuario y tu contraseña.

> Si te olvidaste de agrandar `ubuntu-lv` en el instalador, se puede hacer después con
> `sudo lvextend -r -l +100%FREE /dev/ubuntu-vg/ubuntu-lv` (lo vas a entender en la lección de discos).

### 2.5 Primeros pasos en la VM

Actualizá el sistema e instalá lo que usan las lecciones:

```bash
sudo apt update && sudo apt full-upgrade -y
sudo apt install -y git jq man-db manpages xz-utils acl util-linux-extra fdisk e2fsprogs \
    iproute2 curl python3 bind9-dnsutils openssh-client vim binutils xxd cron gnupg
```

Las VMs de VMware suelen traer `open-vm-tools` (la integración con VMware); si no, `sudo apt install -y open-vm-tools`.

### 2.6 Entrar por SSH desde tu computadora (recomendado)

La consola de VMware anda, pero no deja copiar y pegar con comodidad. Mejor, una terminal de tu computadora:

1. En la VM, mirá su dirección IP con `ip -br a` (la de `ens33`, algo como `192.168.x.y`).
2. En tu computadora (Windows Terminal o PowerShell en Windows; Terminal en Mac o Linux):

   ```
   ssh TU_USUARIO@IP_DE_LA_VM
   ```

   La primera vez te pregunta si confiás en la huella del servidor: escribí `yes`.

> La IP la da el DHCP de VMware y puede cambiar. Si un día `ssh` no conecta, volvé a mirarla con `ip -br a` en la consola de la VM.

### 2.7 Una foto de la VM limpia

En VMware: **VM → Snapshot → Take Snapshot…**, con el nombre `limpia`. Si algún día rompés la VM entera, volvés a esa foto en un minuto (**VM → Snapshot → Revert to Snapshot**).

### 2.8 Un segundo disco, para practicar almacenamiento (Acto VII)

Las lecciones de almacenamiento (particiones, `/etc/fstab`, swap y LVM) se hacen **de verdad**, con `sudo`, sobre un disco que no tiene nada tuyo y que las lecciones borran y rearman cada vez. No hace falta agregarlo hasta llegar al Acto VII.

1. Con la VM **apagada**: **VM → Settings… → Add… → Hard Disk → SCSI → Create a new virtual disk**.
2. Tamaño: **10 GB** (alcanza con 4), *Store virtual disk as a single file*. **Finish** y **OK**.
3. Encendé la VM y mirá los discos: `lsblk`. Aparece uno nuevo, vacío, sin particiones (casi siempre `sdb`; en una VM con discos NVMe, algo como `nvme0n2`).
4. Elegilo para el lab (te muestra el disco y te pide que escribas su nombre otra vez para confirmar):

   ```bash
   aula disco            # lista los discos y te dice cuál está elegido
   aula disco /dev/sdb   # lo elige (tiene que estar vacío, y no puede ser el del sistema)
   ```

El lab nunca toca un disco que tenga `/` o `/boot`, ni uno con algo montado fuera de `/mnt/practica`. Al preparar cada lección, solo saca de `/etc/fstab` las líneas de ese disco (y antes guarda una copia en `/etc/fstab.aula-respaldo`). Las lecciones te piden que todo lo que agregues a `fstab` lleve `nofail`: así, si algún día sacás el disco, la VM arranca igual.

## 3. Instalar el lab

Adentro de la VM (por SSH o en la consola):

```bash
git clone URL_DE_ESTE_REPO ~/linux-lab-lfcs
cd ~/linux-lab-lfcs
bash install.sh
```

(`URL_DE_ESTE_REPO` es la dirección que te da el botón **Code** de GitHub, la que termina en `.git`.)

Después **abrí una terminal nueva** (o salí con `exit` y volvé a entrar por SSH) y probá:

```bash
aula mapa
```

El instalador:

- crea los comandos `aula` y `rogue` en `~/.local/bin` (apuntan a la carpeta del repo);
- crea `~/aula/sandbox` (donde practicás en el Aula) y `~/rogue/sala` (donde se arman los desafíos);
- agrega a tu `~/.bashrc` un bloque que guarda los comandos que tipeás **solo mientras hay una lección o una kata en curso**, en `~/.rogue/historial.log`. Con eso el lab revisa los pasos "de uso" y te muestra lo que tipeaste. Queda en tu VM: no se manda a ningún lado.

Tu progreso queda en `progreso/` y tu bitácora en `bitacora/`, dentro del repo. Git los ignora: son tuyos. Para respaldarlos, copialos a otro lado (o hacé un fork privado y sacá esas líneas del `.gitignore`).

**Para el Acto V** (con root, en contenedores) vas a necesitar LXD. No hace falta instalarlo ahora: la lección de LXD te guía, con estos comandos:

```bash
sudo snap install lxd
sudo usermod -aG lxd $USER      # y salir y volver a entrar
lxd init --auto --storage-backend=btrfs
```

Para actualizar el lab cuando haya lecciones nuevas: `cd ~/linux-lab-lfcs && git pull`.

## 4. El Aula: estudiar

Cada lección es una **cápsula**: un solo tema, de 20 a 25 minutos, con como mucho cinco cosas nuevas (el Aula te las dice al empezar). Los temas grandes van en series de 2 o 3 cápsulas, y el desafío del tema se desbloquea con la última. Cada cápsula tiene cuatro partes:

1. **Teoría** en 2 a 4 partes cortas, que se leen de a una: el modelo mental con un dibujo, cómo funciona por dentro, las opciones con su salida real, los errores típicos con su porqué, y dónde leerlo en `man`.
2. **Demos**: el lab corre los comandos de verdad, en una copia aparte, y te dice qué mirar.
3. **Pasos**: de 4 a 7 ejercicios cortos en `~/aula/sandbox`, cada uno verificado en el momento. Al superarlo, te explica qué pasó y por qué.
4. **Cierre**: preguntas de "por qué" para responderte (en voz alta o en la bitácora).

### Los comandos del Aula

| Comando | Qué hace |
| :-- | :-- |
| `aula mapa` | todas las lecciones, cuáles aprobaste y cuál sigue |
| `aula empezar` | empieza la próxima lección (`aula empezar enlaces` o `aula empezar 14`: una en particular, también para rehacerla) |
| `aula teoria` | la próxima parte de la teoría (`aula teoria 2`: esa parte · `aula teoria todo`: entera) |
| `aula demo` · `aula demo 2` | lista los demos · corre el demo 2 |
| `aula paso` | vuelve a mostrar el paso actual |
| `aula check` | verifica el paso |
| `aula responder X` | responde un paso que es una pregunta |
| `aula pista` | la explicación del paso; pedila otra vez y te muestra cómo funciona por dentro (no resta nada) |
| `aula ver` | una solución del paso (después tipeala vos: escribirla con las manos cuenta) |
| `aula reset` | regenera el sandbox si lo rompiste (conserva los pasos hechos) |
| `aula cerrar` | aprueba la lección y desbloquea su desafío |
| `aula salir` | deja la lección sin aprobarla (no cambia su estado) |
| `aula bitacora` | crea la bitácora del día, con preguntas sobre lo que hiciste, y la abre en `nano` |
| `aula pausa` | apaga el registro de comandos hasta que vuelvas |
| `aula historial` | los comandos que tipeaste en esta lección |
| `aula disco [/dev/X]` | el disco de práctica del Acto VII: verlo o elegirlo (sección 2.8) |
| `aula ayuda` | este resumen |

### El ciclo de una lección

```
aula empezar → aula teoria (una parte por vez) → aula demo N
→ cd ~/aula/sandbox → resolvés el paso → aula check  (o aula responder X)
→ ¿trabado? aula pista → aula pista otra vez → aula ver (y lo tipeás vos)
→ … todos los pasos … → aula cerrar
```

En el Aula **sí** podés usar toda la ayuda: es para aprender. La práctica sin ayuda viene después, en los Desafíos.

## 5. Los Desafíos: fijar

Cada sala se genera al azar a partir de un **átomo** (una habilidad chica). Un verificador revisa el **estado final**, no el comando (vale cualquier solución correcta), y un repaso espaciado decide qué te toca cada día. Las pistas terminan en `man`, no en la respuesta, como en el examen, donde solo tenés `man`, `--help` y la documentación del sistema.

```
nuevo ○○○○○ → resuelto ●○○○○ → sin ayuda ●●○○○ → en tiempo ●●●○○ → … → dominado ●●●●●
   repaso:      mañana           en 3 días          en 7 días           21 · 60 días
```

### Los comandos de los Desafíos

| Comando | Qué hace |
| :-- | :-- |
| `rogue kata` | arma la kata de hoy (o retoma la que está en curso) y te muestra la primera sala |
| `rogue consigna` | vuelve a mostrar la consigna |
| `rogue check` | verifica la sala. Si falla, te dice qué criterio no se cumple (nunca cómo arreglarlo) |
| `rogue pista` | pista 1 (una pregunta) → 2 (dónde leer en `man`) → 3 (el párrafo de `man`) |
| `rogue rendirse` | muestra la solución; el átomo vuelve a nivel 0 |
| `rogue dm` | con la sala ya resuelta: conceptos, banderas para explorar, trampas y preguntas de "por qué" |
| `rogue siguiente` | pasa a la sala siguiente |
| `rogue abandonar` | cierra la kata de hoy sin terminarla |
| `rogue estado` | el nivel y el próximo repaso de cada átomo |
| `rogue banderas find` | qué opciones de `find` usaste de verdad, y cuáles te faltan |
| `rogue historial` | los comandos que tipeaste (`--sala`, `--kata` o `--todo`) |

### El ciclo de una sala

1. `rogue kata` y leé la consigna.
2. `cd ~/rogue/sala` y resolvela **solo con `man`, `--help` y `apropos`**.
3. `rogue check`. Si pasa: `rogue historial --sala` (¿lo hiciste en la menor cantidad de pasos?) y `rogue dm` (lo que había que aprender de esa sala; respondete una de sus preguntas).
4. `rogue siguiente`.

¿Trabado más de 5 minutos? `rogue pista`. Cuesta nivel, pero mucho menos que rendirse. Y si una sala te muestra que no entendiste el tema, volvé a su lección: `aula empezar <tema>`.

| Cómo resolviste la sala | Nivel | Próximo repaso |
| :-- | :-- | :-- |
| sin pistas y dentro del tiempo objetivo | +1 | según el nivel nuevo: 1 · 1 · 3 · 7 · 21 · 60 días |
| sin pistas, fuera de tiempo | +1 hasta el nivel 2; después se queda | mañana |
| pista 1 | se queda (mínimo 1) | mañana |
| pista 2 | −1 (mínimo 1) | mañana |
| pista 3 | −2 | mañana |
| te rendiste | 0 | mañana |

Cada kata tiene 5 salas: primero lo que vence hoy y hasta 3 átomos nuevos (desbloqueados) por día; el resto es **práctica** intercalada, que no sube tu nivel. Un tema está **automatizado** cuando su desafío llega al nivel 3: lo resolvés en tiempo, con trampas, una semana después de la última vez.

### Modos extra (no cambian tu repaso)

| Comando | Qué es |
| :-- | :-- |
| `rogue cazar` | una bandera que nunca usaste, de un comando que ya conocés: 3 minutos para leerla en `man` y usarla (`rogue cazar check` · `rogue cazar rendirse`) |
| `rogue inverso` | ves unos archivos y una salida; escribís en `~/rogue/inverso/respuesta.sh` un comando que la produzca (`check` · `rendirse` · `otro`) |

## 6. La rutina diaria

| Orden | Bloque | Tiempo | Qué hacés |
| :-- | :-- | :-- | :-- |
| 1 | **Kata** | 20–30 min | `rogue kata`: los repasos que vencen hoy, sin ayuda. Va primero porque recordar en frío es lo que fija |
| 2 | **Aula** | 20–40 min | una o dos cápsulas nuevas (o terminar la de ayer) |
| 3 | **Bitácora** | 5–10 min | `aula bitacora`: respondé sin mirar nada las preguntas armadas con **tu** día (las salas donde te trabaste, los pasos donde pediste ayuda) |

Los primeros días no hay desafíos: se desbloquean a medida que aprobás lecciones. Una lección por día alcanza; dos, si tenés tiempo. La guía completa, con el mapa del viaje semana por semana, está en [docs/ruta-de-estudio.md](docs/ruta-de-estudio.md).

## 7. Contenido

119 lecciones (576 pasos guiados) y 57 desafíos procedurales, en diez actos. Cada desafío se desbloquea con la última lección de su serie.

| # | Tema | Lecciones, en orden | Desafío |
| :-- | :-- | :-- | :-- |
| **Acto 0** | **Orientarse** | | |
| 1 | Primeros pasos: `pwd`, `cd`, `ls`, rutas absolutas y relativas, y `>` | `primeros-pasos` | `primeros-pasos` |
| 2 | Ver archivos: `cat`, `less`, `head`, `tail`, `wc` y la tubería | `ver-archivos` | `ver-archivos` |
| 3 | Buscar ayuda: `--help`, `man`, `whatis` y `apropos` | `buscar-ayuda` · `secciones` | `buscar-ayuda` |
| 4 | Más allá de man: `type`, `help`, `info` y `/usr/share/doc` | `mas-ayuda` · `info-doc` | `mas-ayuda` |
| 5 | La FHS de todos los días: `/etc`, `/usr`, `/var/log`, `/tmp`, `/home` | `fhs-etc` · `fhs-usr` · `fhs-var` | `fhs` |
| **Acto I** | **Archivos y flujos** | | |
| 6 | Comodines `*` `?` `[ ]` | `comodines` · `comodines-reglas` | `comodines` |
| 7 | Crear, mover, copiar y borrar | `crear-copiar` · `mover-borrar` | `crear-copiar` |
| 8 | Inodos y enlaces | `enlaces` · `enlaces-simbolicos` | `enlaces` |
| 9 | `find`: tipo, nombre, tamaño, `-exec` | `find-tamano` · `find-acciones` | `find-tamano` |
| 10 | Redirecciones y pipes | `flujos-redireccion` · `pipes` | `flujos-redireccion` |
| 11 | `tee` y la entrada estándar | `tee-entrada` · `entrada` | `tee-entrada` |
| 12 | `tar` | `tar-empaquetar` · `tar-extraer` | `tar-empaquetar` |
| 13 | Integridad con `sha256sum` | `integridad-sha256` · `integridad-leer` | `integridad-sha256` |
| 14 | `diff` y `patch` | `diff` · `patch` · `cmp` | `diff-parche` |
| **Acto II** | **Texto y datos** | | |
| 15 | `grep`: buscar líneas, contarlas y no caer en falsos positivos | `grep` | `grep` |
| 16 | Expresiones regulares: `. [ ] * + ? { } ^ $`, `-E` y `-o` | `grep-regex` | `grep-regex` |
| 17 | `sort` y `uniq` | `sort` · `sort-columnas` · `uniq` | `sort-uniq` |
| 18 | `cut` y `tr` | `cut` · `tr` · `finales-linea` | `cut-tr` |
| 19 | `sed` | `sed` · `sed-direcciones` · `sed-en-el-lugar` | `sed-edicion` |
| 20 | `awk`: campos, condiciones, sumas y texto contra número | `awk` · `awk-filtros` | `awk-campos` |
| 21 | `awk` con cuentas: agrupar por clave, promediar y el máximo | `awk-cuentas` | `awk-cuentas` |
| 22 | Binarios y codificación | `bytes` · `base64` · `cifrar` | `binarios` |
| **Acto II½** | **Automatizar** (sin root) | | |
| 23 | El entorno: variables, `export`, `PATH`, alias, funciones, `.bashrc` | `variables` · `path` · `alias-bashrc` | `entorno` |
| 24 | Scripts I: shebang, argumentos, comillas, `$?`, `if` y `test` | `scripts` · `scripts-if` | `scripts` |
| 25 | Scripts II: `for`, `while read`, `case`, funciones, `set -euo pipefail` | `bucles` · `funciones` | `bucles` |
| 26 | cron: `crontab`, los cinco campos y el entorno de cron | `cron` · `cron-entorno` | `cron` |
| 27 | git: init, commit, log, diff, ramas, merge, deshacer, clone | `git` · `git-ramas` | `git` |
| 28 | vim: modos, moverse, editar, buscar, reemplazar y salir | `vim` · `vim-comandos` | `vim` |
| **Acto III** | **Identidad y permisos** (sin root) | | |
| 29 | Permisos: rwx, octal y simbólico | `permisos` · `permisos-carpetas` · `chmod-letras` | `permisos` |
| 30 | umask y grupos (`sg`) | `identidad` · `umask` | `umask-grupos` |
| 31 | Bits especiales: setuid, setgid y sticky | `setuid` · `setgid-sticky` | `bits-especiales` |
| 32 | ACL: `getfacl` y `setfacl` | `acl` · `acl-mascara` | `acl` |
| 33 | Cuentas: passwd, shadow, group, `useradd`/`usermod` (simulados) | `usuarios` · `usuarios-cambios` | `usuarios-grupos` |
| **Acto IV** | **El sistema** (sin root) | | |
| 34 | El mapa del sistema: `/proc`, `/dev`, `/boot`, `/var/lib` y `findmnt` | `fhs-datos` · `fhs-virtual` · `fhs-montajes` | `fhs-sistema` |
| 35 | Procesos y señales: `ps`, `pgrep`, `kill`, trabajos, `nice` | `procesos` · `trabajos` · `senales` | `procesos` |
| 36 | systemd: servicios, timers y el journal (`systemctl --user`) | `systemd` · `servicio` · `timers` | `systemd` |
| 37 | Paquetes: `dpkg`, `apt` y un `.deb` por dentro | `paquetes` · `apt` | `paquetes` |
| 38 | Red: direcciones y prefijos, rutas, DNS, puertos, `curl` | `red` · `nombres` · `puertos` | `red` |
| 39 | Discos sobre imágenes: `sfdisk`, `mkfs`, `debugfs`, fstab | `discos` · `particiones` · `formatear` | `discos` |
| **Acto V** | **Con root, en un contenedor LXD** (`lab`) | | |
| 40 | LXD: un Ubuntu adentro de tu Ubuntu (arma el contenedor `lab`) | `lxd` · `snapshots` | `lxd` |
| 41 | Cuentas con root: `useradd`, `usermod -aG`, `passwd`, `chage`, `userdel -r` | `cuentas` · `grupos-root` | `cuentas` |
| 42 | Dueños con root: `chown`, `chgrp`, `-R`, enlaces y huérfanos | `duenos` · `huerfanos` | `duenos` |
| 43 | sudo y sudoers: `visudo`, `sudoers.d`, reglas por comando, `NOPASSWD` | `sudoers` · `visudo` | `sudoers` |
| 44 | Docker: imágenes, contenedores, puertos, volúmenes, Dockerfile | `docker` · `docker-imagenes` | `docker` |
| 45 | ssh con claves: `ssh-keygen`, `authorized_keys`, config, `scp` | `ssh` · `ssh-config` | `ssh` |
| **Acto VI** | **El servidor** (con root, en `lab`) | | |
| 46 | El servidor ssh: `sshd_config.d`, `sshd -T`, el puerto y `ssh.socket`, `AllowGroups`, `Match` | `sshd` · `sshd-acceso` | `sshd` |
| 47 | Firewall: `ufw` (políticas, abrir a una IP, borrar) y `nftables` (tablas, cadenas, el orden, que dure) | `ufw` · `nftables` | `firewall` |
| 48 | Kernel y NAT: `sysctl` (ahora y en `sysctl.d`, el último gana), redirección de puertos y `masquerade` con `nft` | `sysctl` · `nat` | `kernel-red` |
| 49 | Hora y límites: `timedatectl`, las fuentes de `chrony`, `ulimit`, `limits.d` y `LimitNOFILE` de un servicio | `hora` · `limites` | `hora-limites` |
| **Acto VII** | **El almacenamiento** (con `sudo`, en el disco de práctica de tu VM) | | |
| 50 | Un disco de verdad: particionar, formatear, montar y `fstab` (UUID, `nofail`), swap (partición y archivo) y LVM (`lvextend -r`) | `montar` · `swap` · `lvm` | `almacenamiento` |
| **Acto VIII** | **El arranque y los servicios** (con `sudo` en tu VM, y en `lab`) | | |
| 51 | El arranque: los *targets* de systemd, los módulos del kernel (`modprobe`, `modules-load.d`, `modprobe.d`) y GRUB (`grub.d`, `update-grub`) | `targets` · `modulos` · `grub` | `arranque` |
| 52 | La red con `netplan`: dirección fija, DNS, rutas, `try` y `apply` | `netplan` | `netplan` |
| 53 | nginx como proxy inverso: un sitio por nombre, las cabeceras `Host` y `X-Real-IP`, y `upstream` para repartir | `nginx` | `proxy` |
| 54 | NFS: exportar (`exports.d`, `exportfs`), montar, `fstab` con `_netdev` y `root_squash` | `nfs` | `nfs` |
| **Acto IX** | **La seguridad** (certificados sin root; AppArmor y cuotas con `sudo` en tu VM) | | |
| 55 | Certificados con `openssl`: claves, CSR, autofirmados con SAN, una CA propia, vencimientos y parejas clave–certificado | `certificados` · `tls` | `certificados` |
| 56 | AppArmor: escribir y cargar un perfil, `enforce` y `complain`, `aa-disable` y el registro del kernel | `apparmor` | `perfil` |
| 57 | Cuotas de disco: `usrquota`, `quotacheck`, `quotaon`, `setquota` (blando, duro, gracia) y `repquota` | `cuotas` | `cuota` |

Los actos II½, III y IV se practican **sin root**: lo que en un servidor pide `sudo` (crear cuentas, instalar paquetes, configurar la red, montar) se escribe en un script y el lab lo revisa **simulado**, con esos comandos reemplazados por grabadoras: nada se ejecuta de verdad. systemd se practica con tu instancia de usuario (`systemctl --user`), que tiene las mismas reglas que la del sistema.

El **Acto V** es con root de verdad, adentro de un contenedor LXD llamado `lab` (lo armás en la lección de LXD): ahí sos root, y cada lección y cada sala empiezan volviendo a su snapshot `limpio`, así que podés romper sin miedo. Docker va en otro contenedor LXD, `docker`. El **Acto VI** sigue en `lab`: configurar un servidor como en el examen (el servidor ssh, el firewall, los parámetros del kernel, el NAT, la hora y los límites), y cada verificador prueba de verdad, con conexiones desde tu VM.

El **Acto VII** se hace en tu VM, con `sudo`, sobre el disco de práctica (sección 2.8): particionar, formatear, montar, `fstab`, swap y LVM de verdad. Cada lección y cada sala lo dejan vacío (o con el LVM de partida) antes de empezar.

El **Acto VIII** mezcla los dos lugares. Lo que es del kernel de tu VM (los módulos, GRUB, NFS) va en tu VM, con `sudo`: un contenedor comparte el kernel y no puede tocarlo. Lo demás (los *targets*, `netplan`, nginx) va en `lab`. En el **Acto IX**, los certificados se hacen sin root, en el sandbox; AppArmor y las cuotas, en tu VM, con `sudo` (las cuotas, sobre el disco de práctica). En tu VM, todo lo que crean las lecciones y las salas se llama `practica…` (`/etc/modprobe.d/practica.conf`, `/etc/apparmor.d/practica-lector`, `/srv/practica-nfs`…), y cada lección o sala nueva del mismo tema lo limpia antes de empezar: nunca toca archivos con otro nombre.

## 8. Cobertura de la LFCS

El examen LFCS es práctico: resolvés tareas en servidores reales, con la documentación del sistema como única ayuda. Sus dominios son *Operations & Deployment*, *Networking*, *Storage*, *Essential Commands* y *Users & Groups* (los porcentajes y el temario exacto están en la página oficial de la Linux Foundation, y cambian cada tanto).

Hoy el lab cubre la base de todos los dominios: comandos esenciales, archivos y texto, scripts, permisos y ACL, cuentas y sudo, procesos, systemd, paquetes, la red (mirar y diagnosticar), discos sobre imágenes, contenedores, ssh (cliente y servidor), el firewall (`ufw` y `nftables`), los parámetros del kernel (`sysctl`), el NAT, la hora (`timedatectl`, `chrony`), los límites de recursos, el almacenamiento de verdad (`fstab`, swap y LVM), el arranque (*targets*, módulos del kernel y GRUB), `netplan`, nginx como proxy inverso, NFS, certificados con `openssl`, AppArmor y cuotas. **Todavía faltan** lecciones para:

- máquinas virtuales con libvirt (`virsh`);
- interfaces *bridge* y *bonding*;
- montajes automáticos con `autofs`, y el rendimiento de los discos (`iostat`);
- usuarios de un directorio LDAP (`sssd`).

Se van a sumar como actos nuevos, con el mismo formato.

## 9. Si algo falla

| Síntoma | Qué hacer |
| :-- | :-- |
| `aula: command not found` | abrí una terminal nueva; si sigue, corré `bash install.sh` otra vez y revisá que `~/.local/bin` esté en tu `PATH` |
| Un paso "de uso" dice que tu historial está vacío | abrí una terminal nueva: el registro de comandos se carga al iniciar la terminal |
| `aula empezar` dice que falta un programa | instalá lo que te indica (por ejemplo `sudo apt install acl`) |
| `rogue kata` dice que todavía no hay desafíos | todavía no aprobaste ninguna lección: empezá con `aula empezar` |
| `aula empezar montar` dice que falta el disco de práctica | agregalo en VMware y elegilo con `aula disco` (sección 2.8) |
| Una lección de los actos VII a IX dice que falta `sudo` | tu usuario tiene que estar en el grupo `sudo` (el que creaste al instalar ya lo está: `id` lo muestra) |
| Un check con `sudo` se queda esperando | te está pidiendo tu contraseña de `sudo`: escribila (pasa cuando hace rato que no usaste `sudo` en esa terminal) |
| Querés sacar lo que dejaron las lecciones en tu VM | todo se llama `practica…`: `ls /etc/modprobe.d /etc/default/grub.d /etc/exports.d /etc/apparmor.d \| grep practica`. La próxima lección o sala del tema lo limpia sola |
| Después de tocar `/etc/fstab`, la VM no termina de arrancar | en el modo de emergencia: `mount -o remount,rw /`, arreglá `/etc/fstab` (hay una copia en `/etc/fstab.aula-respaldo`) y reiniciá. Si no te deja entrar, volvé a la foto `limpia` (2.7). Con `nofail` no pasa |
| Rompiste el sandbox del Aula | `aula reset` |
| La sala quedó rara o vacía | `cd ~/rogue/sala` otra vez (cada sala nueva vacía la carpeta) |
| `ssh` no conecta con la VM | ¿está encendida? ¿cambió la IP? Mirala con `ip -br a` en la consola de la VM |
| `man` dice "No manual entry" para todo | instalaste la versión *minimized*: `sudo unminimize` (o `sudo apt install man-db manpages`) |
| LXD: "permission denied" en el socket | no saliste y volviste a entrar después de `usermod -aG lxd` |
| Las fechas del repaso no coinciden con tu día | el lab usa la hora de tu sistema: revisá la zona horaria con `timedatectl` (o fijala para el lab con `export ROGUE_TZ=America/Argentina/Buenos_Aires`, o la tuya) |
| Rompiste la VM entera | VMware → **Snapshot → Revert to Snapshot** (`limpia`) y volvé a instalar el lab |
| Creés que un verificador se equivoca | abrí un *issue* en GitHub con la lección o el desafío, lo que tipeaste y lo que dijo el check |

## 10. Para quien quiera colaborar

Las reglas para escribir lecciones y desafíos (el contrato de cada archivo, el control de progresión y las pruebas) están en [CONTRIBUTING.md](CONTRIBUTING.md). En corto:

- `bash pruebas/progresion.sh`: ningún texto nombra un comando antes de enseñarlo.
- `bash pruebas/aula.sh [lección]`: cada paso falla antes de su solución y pasa después.
- `bash pruebas/autojuego.sh [átomo] [semillas]`: cada desafío, jugado en sus 6 niveles.
- `bash pruebas/e2e-aula.sh`, `bash pruebas/e2e.sh` y `bash pruebas/modos.sh`: los dos motores de punta a punta.
