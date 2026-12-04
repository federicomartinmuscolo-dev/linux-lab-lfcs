# Cómo colaborar

Gracias por querer sumar. Este archivo es para quien escribe o corrige **lecciones** (el Aula) y **átomos** (los Desafíos). Para estudiar no hace falta leerlo: alcanza con el [README](README.md).

La regla de oro del lab: **un camino progresivo**. Quien estudia empieza de cero, así que ningún texto puede nombrar un comando que todavía no se enseñó, salvo que diga, en la misma línea, dónde se va a ver.

## El mapa del repo

| Ruta | Qué es |
| :-- | :-- |
| `bin/aula` | motor del Aula: mapa, empezar, teoria, demo, paso, check, responder, pista, ver, reset, cerrar, salir, bitacora, pausa, historial |
| `bin/rogue` | motor de los Desafíos: kata, consigna, check, pista, rendirse, siguiente, abandonar, estado, banderas, historial, dm, y los modos cazar e inverso |
| `motor/lib.sh` | azar determinístico y helpers de verificación (`pass`, `fail`, `check_eq`, `check_contenido`, `check_conjunto`, `check_numero`, `check_existe`, `check_falta`); comandos de root simulados (`simular`, `leer_opciones`, `conjunto_lista`); procesos de práctica (`programa_practica`, `vivos_aqui`, `esperar_listos`, `limpiar_practica`); el contenedor `lab` (`en_lab`, `lab_restaurar`, `lab_reiniciar`, `lab_ip`); el disco de práctica (`disco_problema`, `disco_limpiar`, `disco_armar_datos`, `disco_armar_swap`, `disco_info`, `fstab_de`) |
| `motor/hook.bash` | registra los comandos en `~/.rogue/historial.log`, solo con una kata o una lección en curso |
| `aula/lecciones/<id>.sh` · `aula/orden.txt` | las lecciones y su orden |
| `desafios/atomos/<id>.sh` · `desafios/atomos/orden.txt` | los átomos y el orden en que aparecen |
| `desafios/inverso.sh` | los retos del modo inverso |
| `banderas/catalogo.tsv` | las banderas de cada comando, para el mapa de cobertura (`rogue banderas`) |
| `progreso/` · `bitacora/` | el progreso y la bitácora de quien estudia (ignorados por git) |
| `pruebas/` | el control de calidad (ver abajo) |
| `docs/ruta-de-estudio.md` | la guía de uso diario |

`progreso/estado.json` lo escribe solo `bin/rogue` y `progreso/aula.json` solo `bin/aula`: nunca a mano.

## Las pruebas

Todas usan directorios temporales y no tocan el progreso real.

| Prueba | Qué controla |
| :-- | :-- |
| `bash pruebas/progresion.sh [lección] [-v]` | que ningún texto visible (título, lo nuevo, teoría, demos, pasos, pistas, explicaciones, cierre) nombre un comando antes de la lección que lo enseña, salvo con aviso en la misma línea. `-v` lista los avisos, para revisar que sean ciertos |
| `bash pruebas/aula.sh [lección]` | el contrato de cada lección (abajo); que la teoría, los demos y el cierre corran sin errores; que cada paso falle antes de su solución y pase después; y que el código de soluciones y demos no use comandos que todavía no se enseñaron |
| `bash pruebas/autojuego.sh [átomo] [semillas]` | cada átomo en sus 6 niveles: la sala nueva falla, la referencia pasa, el error típico (el "mutante") se detecta, y la pista 3 trae texto real de `man` |
| `bash pruebas/e2e-aula.sh` · `bash pruebas/e2e.sh` · `bash pruebas/modos.sh` | los dos motores de punta a punta: una lección completa con el candado, una kata completa y los modos cazar e inverso |
| `bash pruebas/con-disco.sh COMANDO…` | corre una prueba del Acto VII con un disco de práctica de mentira (una imagen de 6 GB en /tmp, como loop): `bash pruebas/con-disco.sh bash pruebas/aula.sh montar` |

Las lecciones y los átomos de los actos V y VI (LXD y Docker) solo se prueban en una VM con LXD, y usan contenedores propios (`lab-qa`, `lab-qa-aula`, `lab-qa-docker…`), nunca el `lab` de quien estudia. Probalos sobre una copia del repo en un directorio temporal. Una sala LXD tarda 20–40 segundos (restaura el contenedor): corré `autojuego.sh <átomo> 10` en segundo plano.

Cada sala LXD restaura y arranca un contenedor, y el núcleo no siempre devuelve toda la memoria de los contenedores que ya paró (crece `SUnreclaim` en `/proc/meminfo`). En una VM con 4–6 GB y sin swap, una tanda larga puede terminar en el *OOM killer* matando a LXD, que después no vuelve a arrancar. Reiniciá la VM antes de una tanda grande de pruebas LXD, y si `lxc list` se cuelga, reiniciala de nuevo.

Cada cambio en una lección se da por bueno con `progresion.sh <lección>` y `aula.sh <lección>` en cero; en un átomo, con `autojuego.sh <átomo> 10`.

## Contrato de una lección (`aula/lecciones/<id>.sh`)

### Metadatos

| Variable | Qué es |
| :-- | :-- |
| `LECCION_ID` · `LECCION_TITULO` | el id (igual al nombre del archivo) y el título. En una serie, el título dice la parte: "La FHS 2/3: …" |
| `LECCION_ATOMO` | el átomo que desbloquea. Solo la última lección de una serie lo tiene; las otras lo dejan vacío |
| `LECCION_VERSION` · `LECCION_MINUTOS` | 3 o 4 (ver abajo) y la duración estimada |
| `LECCION_COMANDOS` | los comandos que la lección **enseña**. Un comando se considera enseñado en la primera lección (en el orden de `aula/orden.txt`) que lo lista. De acá salen los dos controles de progresión |
| `LECCION_APRENDES` | (v4) de 2 a 5 cosas nuevas, separadas por `;` (y sin `;` adentro de cada una). Entre comillas simples si tiene `$` |
| `LECCION_ADELANTA` | comandos que el código usa antes de su lección, cuando es inevitable. Con un comentario arriba que diga dónde se explica, y explicados en el lugar (en la teoría o en el `DEMO_TXT`) |
| `LECCION_REQUIERE` · `LECCION_INSTALAR` | programas que pueden faltar (`"setfacl getfacl"`) y cómo instalarlos (`"sudo apt install acl"`): `aula empezar` se niega con la indicación y las pruebas la omiten en esa máquina |
| `LECCION_LXD=1` · `LECCION_NECESITA_LAB=1` | lecciones con root, adentro del contenedor `lab`, o que trabajan desde la VM pero necesitan `lab` (ssh) |
| `LECCION_DISCO=1` | lecciones de almacenamiento: en la VM, con sudo, sobre el disco de práctica (`aula disco`) |
| `LECCION_SUDO=1` | lecciones en la VM, con sudo, sin el disco de práctica (módulos, GRUB, NFS, AppArmor): ver "Con sudo en la VM", más abajo |

### Las piezas

| Pieza | Regla |
| :-- | :-- |
| `TEORIA_TIT[k]` + `teoria_k` | la teoría, por partes que se leen de a una. El orden típico: el modelo mental, con una analogía y un dibujo ASCII; cada tema con su mecanismo (quién hace qué y en qué orden), las opciones con su **salida real** y el error típico explicado; la última parte, con los errores típicos, un machete y "Dónde leerlo" en `man`. **Todo comando y toda bandera que pidan los pasos se explica en la teoría**, aunque se haya visto en otra lección |
| `preparar` | crea el escenario FIJO en el directorio actual (el sandbox o la copia del demo). Determinístico, sin azar: lo variado está en los Desafíos. En una serie, cada parte arma en `preparar` lo que dejaban los pasos de la parte anterior, y su teoría abre con un "Repaso de la parte 1" de una o dos líneas |
| `DEMO_TIT[n]` · `DEMO_CMD[n]` · `DEMO_TXT[n]` | demos que el motor corre de verdad, en una copia aparte (una línea = un comando; `DEMO_UNO[n]=1` corre el bloque entero, para here-docs). Mínimo 2, y al menos uno que deje **ver** el mecanismo, no solo el resultado. `DEMO_ERROR_OK[n]=1` si muestra un error a propósito. Una línea que no muestra nada se marca como error (quien estudia la copiaría y no vería nada) |
| `PASO_TXT[n]` | el enunciado. Puede nombrar el comando que se está enseñando; la sintaxis exacta la descubre quien estudia |
| `PASO_TIPO[n]` | `estado` (por defecto: una función `verificar_n` revisa el sandbox; puede exigir un comando con `usado REGEX`), `uso` (`PASO_USO[n]`: una regex ERE que tiene que aparecer en un comando tipeado sin error; `PASO_RC_LIBRE[n]=1` acepta errores) o `respuesta` (`PASO_RESP[n]`: alternativas separadas por `\|`, o `@comando` para calcularla en el sandbox) |
| `PASO_AYUDA[n]` · `PASO_AYUDA2[n]` | la pista 1 (el concepto y la pieza que falta, no la línea entera) y la pista 2, "por dentro": el mecanismo, hasta la forma del comando con un hueco |
| `PASO_SOL[n]` | una solución ejecutable. La muestra `aula ver`, la usan `aula reset` y las pruebas; en un paso `respuesta`, su salida es la respuesta |
| `PASO_OK[n]` | 3 a 6 líneas: **qué pasó**, **por qué** y **qué habría pasado** con el error típico. Es la parte que más enseña |
| `cierre` | 3 o 4 preguntas de "por qué" |

Si el tema tiene un error que "funciona" sin avisar, sumá un paso `respuesta` que lo haga correr y pregunte qué salió. Una respuesta que se calcula con una tubería va en una función, porque `PASO_RESP` usa `|` para separar alternativas: `_linea42() { …; }` y `PASO_RESP[4]='@_linea42'`.

### Versión 3 y versión 4

| | Versión 3 (lección de un solo tema, ~30 min) | Versión 4 (la cápsula, ~20 min) |
| :-- | :-- | :-- |
| Duración | `LECCION_MINUTOS` ≤ 35 | `LECCION_MINUTOS` ≤ 25 |
| Pasos | 6 a 9 | 4 a 7 |
| Teoría | 3 a 5 partes, 60 a 130 líneas | 2 a 4 partes, 35 a 90 líneas |
| Lo nuevo | unos 5 comandos y 15 banderas como mucho | `LECCION_APRENDES`: de 2 a 5 cosas |

En las dos: renglones de ≤ 100 columnas y `man ` en la última parte de la teoría. Un tema grande se parte en una serie de 2 o 3 cápsulas en `aula/orden.txt`; cada desafío lo desbloquea alguna lección (`pruebas/aula.sh` lo controla).

### Progresión: qué se puede nombrar

`pruebas/progresion.sh` recorre las lecciones en orden y busca nombres de comandos en todo el texto que ve quien estudia. Un comando puede aparecer si:

1. ya se enseñó: está en `LECCION_COMANDOS` de esta lección o de una anterior; o
2. **la misma línea** avisa dónde se ve: "(lección de permisos)", "(en la parte 2)", "lo vas a ver en…", "más adelante". Una vez avisado, el comando se puede volver a nombrar en el resto de esa lección.

Cuando el control marca algo, en este orden de preferencia: reemplazá el ejemplo por uno con comandos ya enseñados; si el comando hace falta, agregalo a `LECCION_COMANDOS` de la lección que de verdad lo explica (y explicalo); o sumá el aviso en la misma línea. El aviso tiene que ser cierto: la lección citada tiene que existir y enseñar eso.

### Convenciones de texto

- Las lecciones se citan por **nombre**, nunca por número: "(lección de enlaces)". El orden cambia cada vez que se agrega un acto.
- Los ejemplos usan el usuario `alumno` (`/home/alumno`) y la red `192.168.1.50/24` con router `192.168.1.1`; nunca datos de una máquina real.
- Castellano rioplatense, con voseo. Los comandos y las salidas, tal como salen.
- Probá cada salida que muestres en Ubuntu 26.04: los comandos de uutils y `sudo-rs` tienen mensajes y comportamientos propios.

## Contrato de un átomo (`desafios/atomos/<id>.sh`)

Metadatos: `ATOMO_ID`, `ATOMO_TITULO`, `ATOMO_ACTO`, `ATOMO_COMANDOS`, `ATOMO_TIEMPO_BASE` (segundos en el nivel 0; el motor lo escala por nivel) y, opcionales, `ATOMO_REQUIERE` / `ATOMO_INSTALAR`, `ATOMO_LXD=1`, `ATOMO_DOCKER=1` o `ATOMO_NECESITA_LAB=1`.

| Función | Regla |
| :-- | :-- |
| `plan` | usa `NIVEL` y el `RANDOM` sembrado. Define TODO el escenario y las respuestas en variables. Es el **único** lugar donde se usa `rnd`/`elegir`/`barajar`/`tomar`, nunca dentro de `$(…)`. No escribe en el disco. Define `VARIANTE` (un resumen) y `MUTANTE_APLICA` (0/1) |
| `limpiar` | (opcional) saca lo que la sala deja FUERA de ella: unidades `rogue-*` de systemd, servidores, procesos. Se llama sin `plan`: no puede depender de sus variables |
| `generar` | crea el escenario en el directorio actual (la sala, ya vacía) |
| `consigna` | el enunciado: qué, y nunca cómo. Sin nombres de comandos |
| `verificar` | revisa el **estado final**, no el comando: cualquier solución correcta tiene que pasar. Usa `inciso`, `pass`, `fail`, `check_eq` y `check_contenido`. Mensajes con esperado/encontrado que no regalen la solución (conteos antes que nombres; `detalle` solo se ve con `ROGUE_DETALLE=1`) |
| `pista1` | una pregunta socrática, sin comandos |
| `pista2` | dónde leer: `man X` y la búsqueda exacta (`/-size`) |
| `pista3` | el párrafo de `man`: `man_opcion PÁGINA -x` para una opción, o `man_extracto PÁGINA REGEX_INICIO REGEX_FIN [MÁX]` para una sección |
| `solucion` | una solución comentada y la trampa principal de esa variante |
| `resolver` | la solución de referencia ejecutable (la usan las pruebas) |
| `mutante` | un error típico que el verificador tiene que detectar (si `MUTANTE_APLICA=1`) |
| `despues` | conceptos, banderas para explorar y trampas: lo que muestra `rogue dm` |
| `preguntas` | 3 o 4 preguntas de "por qué" |

La dificultad crece con `NIVEL`: el nivel 0 es la versión base, y las trampas (bordes, ocultos, espacios, señuelos) se suman desde el nivel 1–3. Un átomo nuevo va en `desafios/atomos/orden.txt` (y su lección, en `aula/orden.txt`); si usa comandos nuevos, sus banderas van a `banderas/catalogo.tsv` (también los subcomandos sin guion: `apt update`, `systemctl status`).

## Sin root y con root

**Sin root (actos II½ a IV).** Lo que pide `sudo` se escribe en un script y se revisa con `simular SCRIPT CMD…`: corre el script con esos comandos (y `sudo`) reemplazados por grabadoras y sin `PATH`, y devuelve una línea por llamada (`cmd<TAB>arg1<TAB>…`). systemd se practica con `systemctl --user` (unidades `aula-*` y `rogue-*`). Los procesos de una sala se crean con `programa_practica NOMBRE MINUTOS [CUERPO]`, que los termina solos si pasa el tiempo o cambia la sala. Todo lo que se lance en segundo plano desde `generar` o una demo tiene que soltar la terminal y los pipes (`( … ) </dev/null >/dev/null 2>&1 &`, con `exec` adentro).

**Con root (actos V y VI): el contenedor `lab`.** Los pasos se hacen adentro del contenedor LXD `$LAB`. `preparar` y `generar` empiezan con `lab_restaurar` (vuelve al snapshot `limpio` y espera a cloud-init) y arman el escenario con `en_lab "…"`; los verificadores leen el estado con `en_lab`. Las soluciones de referencia son lo que se tipea ADENTRO: `aula reset` y las pruebas las corren con `lxc exec`, con `</dev/null` (`lxc launch` lee una configuración de la entrada estándar si no es una terminal). En una lección LXD no hay pasos `uso`. Docker va en otro contenedor, `$DOCKER`, con `en_docker`. La IP de `lab` se pregunta adentro con `lab_ip` (`lxc list NOMBRE` filtra por prefijo y, después de un reinicio, puede mostrar otra). Para probar que algo dura, el verificador reinicia con `lab_reiniciar`, pero **solo cuando lo que tiene que durar ya está guardado**: un check que reinicia antes borra lo que quien estudia hizo en vivo. En un desafío que pide que todo dure, el verificador reinicia siempre, y la consigna lo avisa. El almacenamiento de LXD tiene que ser btrfs (o zfs): con `dir`, cada snapshot copia el sistema entero.

**El disco de práctica (Acto VII).** `LECCION_DISCO=1` / `ATOMO_DISCO=1`: los pasos se hacen en la VM, con `sudo`, sobre el disco que se eligió con `aula disco` (en las pruebas, `LAB_DISCO`). `$DISCO` es el disco y `$DISCO1`…`$DISCO4` sus particiones (con `p` cuando el nombre termina en número: `nvme0n2p1`, `loop3p1`); en las soluciones se escriben así y `aula ver` los muestra con los nombres reales. `preparar` y `generar` empiezan con `disco_limpiar`, que antes pasa por `disco_problema` (nunca un disco con `/` o `/boot`, ni uno con algo montado fuera de `/mnt/practica`), y de `/etc/fstab` saca solo las líneas de ese disco o de `/mnt/practica` (con copia en `/etc/fstab.aula-respaldo`, y sin tocar nada si el resultado perdiera la línea de `/`). Todo lo que se monta va en `/mnt/practica`, y toda línea de `fstab` lleva `nofail`. Los verificadores no usan root: leen `lsblk` (`disco_info`, que espera a udev), `findmnt`, `swapon --show` y `/etc/fstab`. (Las cuotas son la excepción: `repquota` y `quotaon -p` piden `sudo`.)

**Con sudo en la VM (actos VIII y IX).** `LECCION_SUDO=1` / `ATOMO_SUDO=1`: lo que es del kernel de la VM (módulos, GRUB, NFS, AppArmor) no se puede practicar en un contenedor. `aula` y `rogue` piden que el usuario pueda usar `sudo` (`sudo_falta`); las pruebas exportan `AULA_SUDO_N=1` y necesitan `sudo` **sin contraseña** (`sudo -n`): si no lo hay, omiten esas lecciones y desafíos. Para correrlas, una regla temporal en `/etc/sudoers.d` que se borra al terminar. Todo lo que se crea se llama `practica…` y vive en lugares fijos (`/etc/modprobe.d/practica*.conf`, `/etc/default/grub.d/practica*.cfg`, `/etc/exports.d/practica*.exports`, `/srv/practica-nfs*`, `/etc/apparmor.d/practica*`, `/usr/local/bin/practica-*`); `preparar` y `generar` empiezan con el limpiador del tema (`arranque_limpiar`, `nfs_limpiar`, `apparmor_limpiar`), que solo borra eso. Un verificador puede leer con `sudo` lo que solo lee root (la lista de perfiles de AppArmor, con `aa_modo`); para GRUB, que `update-grub` corrió se comprueba sin root con `grub_al_dia` (la fecha de `grub.cfg` contra la del archivo cambiado).

## Convenciones del código

- Todos los `.sh` en LF (ver `.gitattributes`) y UTF-8 **sin BOM**. En Windows, no edites con `Set-Content`/`Out-File` de PowerShell 5.1: agregan BOM y rompen los `orden.txt`.
- Los motores usan la hora del sistema; `ROGUE_TZ` la cambia (las pruebas que comparan fechas usan la misma).
- **Cambios de texto en muchas lecciones a la vez** (con sed, perl o un script): después corré `bash -n` en cada una, comprobá que todas siguen teniendo `^LECCION_ID=` y que la cantidad de asignaciones de primer nivel es la misma que antes, y mirá en `git diff` que no cambió ninguna línea de código (`PASO_SOL`, `DEMO_CMD`, `verificar_n`).
- **`comando | grep -q` en un verificador**, con una salida larga (`lsmod`, `ps`, `modprobe -c`): las pruebas corren con `pipefail`, `grep -q` corta apenas encuentra y el comando muere por SIGPIPE, así que la tubería falla aunque haya coincidencia. Usá `comando | grep PATRÓN >/dev/null`.
- **Avisos que no son errores.** Si la solución de un paso escribe en stderr algo esperable (en Ubuntu 26.04, cada herramienta de `quota` avisa `Cannot stat() mounted device tmpfs`), poné `PASO_RC_LIBRE[n]=1` y explicale el aviso a quien estudia en la teoría, en vez de esconderlo con `2>/dev/null`.
- **Archivos de configuración que se leen por orden** (`modprobe.d`, `grub.d`, `sysctl.d`…): el nombre decide quién gana. Antes de elegir el nombre de un archivo `practica*`, mirá qué trae el sistema (`modprobe -c`, `ls /usr/lib/modprobe.d`): `systemd.conf` pone `numdummies=0`, y por eso las opciones de dummy van en `zz-practica.conf`.
