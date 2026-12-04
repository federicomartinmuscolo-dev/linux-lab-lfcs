# Ruta de estudio · de cero a la LFCS

Esta guía es para el día a día: cómo arrancar, cómo es una sesión de estudio, cómo leer tu progreso y cuánto lleva cada etapa. La instalación está en el [README](../README.md).

## Antes de empezar

- Tené la VM lista y el lab instalado (`aula mapa` muestra las 119 lecciones).
- Trabajá con **dos terminales** abiertas en la VM (dos pestañas por SSH): en una leés la teoría y los resultados (`aula …`, `rogue …`), y en la otra resolvés (`cd ~/aula/sandbox` o `cd ~/rogue/sala`). Así no perdés el enunciado de vista.
- Tené a mano un cuaderno, o usá la bitácora del lab (`aula bitacora`).

## La sesión diaria (una hora, más o menos)

| Orden | Bloque | Tiempo | Qué hacés |
| :-- | :-- | :-- | :-- |
| 1 | **Kata** | 20–30 min | `rogue kata`: los repasos que vencen hoy, sin ayuda |
| 2 | **Aula** | 20–40 min | `aula empezar`: una cápsula nueva (o dos), o terminar la de ayer |
| 3 | **Bitácora** | 5–10 min | `aula bitacora`: respondé sin mirar nada las preguntas armadas con tu día |

**¿Por qué la kata primero?** Si hacés la lección primero, la kata te encuentra con todo fresco y deja de ser un repaso de verdad. Recordar "en frío", con esfuerzo, es lo que fija.

**Una lección por día alcanza.** Al aprobarla se desbloquea su desafío, que va a aparecer en la kata de los días siguientes, cada vez con otra forma y menos tiempo. Los primeros días no hay kata (todavía no desbloqueaste nada): empezá directo por el Aula.

**Si un día la kata te dice que un tema no lo entendiste** (te rendiste o pediste la pista 3), al día siguiente, en vez de una lección nueva, repetí esa: `aula empezar <tema>`.

## Tus primeras dos semanas

| Día | Kata (primero) | Aula (después) |
| :-- | :-- | :-- |
| 1 | — | `primeros-pasos` y `ver-archivos` |
| 2 | lo que venza | `buscar-ayuda` y `secciones` |
| 3 | lo que venza | `mas-ayuda` e `info-doc` |
| 4 | lo que venza | la FHS: `fhs-etc`, `fhs-usr` y `fhs-var` (o dos hoy y una mañana) |
| 5 | lo que venza | `comodines` y `comodines-reglas` |
| 6 | lo que venza | `crear-copiar` y `mover-borrar` |
| 7 | día liviano: solo la kata y releer la bitácora de la semana | — |
| 8–14 | lo que venza + lo desbloqueado | enlaces, find, redirecciones y pipes, tee, tar, integridad: dos cápsulas por día |

## El ciclo de una lección

| Paso | Qué hacés |
| :-- | :-- |
| 1 | `aula empezar`: te muestra lo nuevo de la lección. Leé la teoría con calma, una parte por vez: `aula teoria` |
| 2 | Corré 1 o 2 demos (`aula demo 3`): ves la trampa funcionando de verdad |
| 3 | En la otra terminal: `cd ~/aula/sandbox` y resolvé el paso |
| 4 | `aula check` (si el paso es una pregunta: `aula responder TU_RESPUESTA`). Si pasa, leé el "qué pasó": es la parte que más enseña |
| 5 | Si te trabás: `aula pista` (la explicación), otra vez `aula pista` (cómo funciona por dentro) y, como último recurso, `aula ver` (la solución, que después **tipeás vos**) |
| 6 | Al terminar los pasos: `aula cerrar`, y respondete las preguntas de "por qué" del cierre |

Si rompiste el sandbox: `aula reset` (lo regenera con los pasos que ya hiciste). Si querés dejar una lección sin terminarla: `aula salir` (no la aprueba ni le quita la aprobación).

## El ciclo de una sala

| Paso | Qué hacés |
| :-- | :-- |
| 1 | `rogue kata`: leé la consigna (`rogue consigna` la vuelve a mostrar) |
| 2 | `cd ~/rogue/sala` y resolvé **solo con `man`, `--help` y `apropos`**, como en el examen |
| 3 | `rogue check`. Si falla, te dice qué criterio no se cumple (nunca cómo arreglarlo) |
| 4 | Si pasa: `rogue historial --sala` (¿hubo vueltas de más?) y `rogue dm` (conceptos, banderas para explorar y trampas; elegí una de sus preguntas y respondetela) |
| 5 | `rogue siguiente` |

¿Trabado más de 5 minutos? `rogue pista`: la 1 es una pregunta, la 2 te dice dónde leer en `man` y la 3 te muestra el párrafo. Cuesta nivel, pero mucho menos que rendirse.

## Qué significa tu progreso

```
Aula:      ○ pendiente   ▶ en curso (paso 4/6)   ✔ aprobada → desbloquea el desafío

Desafíos:  nivel 0 ○○○○○ nuevo        → lo ves mañana
           nivel 1 ●○○○○ resuelto     → con ayuda o lento
           nivel 2 ●●○○○ sin ayuda    → desde acá el tiempo objetivo empieza a contar
           nivel 3 ●●●○○ en tiempo    → vuelve en 7 días
           nivel 4 ●●●●○ retenido     → vuelve en 21 días
           nivel 5 ●●●●● dominado     → vuelve en 60 días
```

Un tema está **automatizado** cuando su desafío llega a 3 o más: lo resolvés sin pistas, en tiempo y con trampas, una semana después de la última vez. `rogue estado` te muestra todos tus átomos; `rogue banderas` qué opciones de cada comando usaste de verdad.

## El mapa del viaje

Los números de lección son los de `aula mapa`. Las duraciones son orientativas, para una hora por día.

| Etapa | Duración aprox. | Lecciones | Cómo sabés que terminaste |
| :-- | :-- | :-- | :-- |
| **Acto 0 · orientarse** | semana 1 | 1–9: moverte (`cd`, `ls`, rutas), mirar archivos, `--help`, `man`, `apropos`, `type`, `help`, `info` y la FHS de todos los días | sus cinco desafíos en nivel ≥ 3: te movés sin pensar y encontrás cualquier opción en un minuto |
| **Acto I · archivos y flujos** | semanas 1–3 | 10–28: comodines, crear y copiar, enlaces, `find`, redirecciones, `tee`, `tar`, huellas, `diff` | sus 9 desafíos en nivel ≥ 3 |
| **Acto II · texto y datos** | semanas 3–6 | 29–45: `grep`, regex, `sort`/`uniq`, `cut`/`tr`, `sed`, `awk`, binarios | ídem |
| **Acto II½ · automatizar** | semanas 6–8 | 46–58: el entorno, scripts, bucles y funciones, `cron`, `git`, `vim` | ídem |
| **Acto III · identidad y permisos** | semanas 8–11 | 59–69: permisos, umask y grupos, bits especiales, ACL, cuentas | ídem |
| **Acto IV · el sistema** | semanas 11–14 | 70–86: `/proc`, `/dev`, `findmnt`, procesos, systemd, paquetes, red, discos | ídem |
| **Acto V · con root** | semanas 14–17 | 87–98: LXD, cuentas, dueños, sudoers, Docker y ssh, en el contenedor `lab` | ídem |
| **Acto VI · el servidor** | semanas 17–19 | 99–106: el servidor ssh (`sshd_config.d`, el puerto, quién entra), el firewall (`ufw` y `nftables`), `sysctl` y el NAT, la hora y los límites, en `lab` | ídem |
| **Acto VII · el almacenamiento** | semanas 19–20 | 107–109: un disco de verdad (particiones, `fstab` con UUID y `nofail`), swap y LVM, con `sudo` en el disco de práctica (README, 2.8) | su desafío en nivel ≥ 3 |
| **Acto VIII · el arranque y los servicios** | semanas 20–22 | 110–115: los *targets*, los módulos del kernel y GRUB (en tu VM, con `sudo`), `netplan` y nginx como proxy inverso (en `lab`) y NFS (en tu VM) | sus cuatro desafíos en nivel ≥ 3 |
| **Acto IX · la seguridad** | semanas 22–23 | 116–119: certificados con `openssl` (sin root), AppArmor y cuotas de disco (en tu VM, con `sudo`) | ídem |
| **Lo que falta del temario** | después | libvirt, *bridge* y *bonding*, `autofs`, LDAP… (ver la sección "Cobertura de la LFCS" del README) | — |
| **Simulacros** | al final | tareas cronometradas como las del examen, sobre una VM limpia | resolver 3 simulacros seguidos con 75 % o más |

Los actos 0 a IV son **sin root**: lo que en un servidor pide `sudo` (useradd, apt install, ip addr add, mount) lo escribís en un script y el lab lo revisa simulado; systemd lo practicás con tu instancia de usuario (`systemctl --user`). Los actos V y VI son con root de verdad, adentro de un contenedor LXD que armás en la lección de LXD: cada lección y cada sala empiezan volviendo a su snapshot `limpio`, así que romper no cuesta nada.

**Antes del Acto III** conviene tener instalados `acl` y `util-linux-extra` (vienen en la lista del README; si no, `aula empezar` te avisa qué falta).

## Modos extra (cuando te sobra un rato)

| Comando | Qué es | Para qué |
| :-- | :-- | :-- |
| `rogue cazar` | una bandera que nunca usaste, de un comando que ya conocés: 3 minutos para leerla en `man` y usarla | leer `man` rápido, que es lo que vas a tener en el examen |
| `rogue inverso` | ves unos archivos y una salida; escribís en `~/rogue/inverso/respuesta.sh` un comando que la produzca | recordar el comando a partir de lo que tiene que salir |

No cambian tu repaso: son práctica libre. Buen momento: después de la bitácora, o un día liviano.

## Respaldar tu progreso

Tu progreso (`progreso/*.json`) y tu bitácora (`bitacora/*.md`) quedan en la carpeta del repo, y git los ignora para que `git pull` nunca los pise. Para no perderlos si rehacés la VM, copialos de vez en cuando fuera de ella, por ejemplo desde tu computadora:

```
scp -r TU_USUARIO@IP_DE_LA_VM:linux-lab-lfcs/progreso TU_USUARIO@IP_DE_LA_VM:linux-lab-lfcs/bitacora .
```
