#!/usr/bin/env bash
# install.sh — prepara tu Linux (VM o WSL2) para estudiar y jugar. Se puede correr varias veces.
#   bash install.sh
# Hace tres cosas:
#   1. crea los lanzadores ~/.local/bin/aula y ~/.local/bin/rogue (apuntan a este repo)
#   2. crea ~/aula/sandbox (el Aula), ~/rogue/sala (los Desafíos) y ~/.rogue (tu historial local)
#   3. agrega a ~/.bashrc una línea que registra tus comandos SOLO durante una lección o una kata
set -euo pipefail

RAIZ=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
echo "Repo: $RAIZ"

faltan=()
for c in jq man tar gzip xz find awk; do command -v "$c" >/dev/null || faltan+=("$c"); done
if (( ${#faltan[@]} )); then
    echo "Faltan programas: ${faltan[*]}"
    echo "Instalalos con:  sudo apt install jq man-db xz-utils"
    exit 1
fi
man -w find >/dev/null 2>&1 || echo "Aviso: no encuentro las páginas man (las pistas las usan). Probá: sudo apt install man-db manpages"

mkdir -p "$HOME/.local/bin" "$HOME/.rogue" "$HOME/rogue/sala" "$HOME/aula/sandbox"
for motor in aula rogue; do
    printf '#!/usr/bin/env bash\nexec bash "%s/bin/%s" "$@"\n' "$RAIZ" "$motor" > "$HOME/.local/bin/$motor"
    chmod +x "$HOME/.local/bin/$motor"
    echo "✔ lanzador: ~/.local/bin/$motor"
done

touch "$HOME/.bashrc"
# el bloque propio, si ya estaba (por ejemplo, si el repo cambió de lugar)
for viejo in 'linux-lab-lfcs'; do
    INI="# >>> $viejo >>>"; FIN="# <<< $viejo <<<"
    if grep -qF "$INI" "$HOME/.bashrc"; then
        awk -v a="$INI" -v b="$FIN" '$0 == a {skip = 1} !skip {print} $0 == b {skip = 0}' "$HOME/.bashrc" > "$HOME/.bashrc.tmp"
        cat "$HOME/.bashrc.tmp" > "$HOME/.bashrc"
        rm -f "$HOME/.bashrc.tmp"
        echo "✔ saqué el bloque viejo: $viejo"
    fi
done
{
    echo "# >>> linux-lab-lfcs >>>"
    echo "[ -f \"$RAIZ/motor/hook.bash\" ] && . \"$RAIZ/motor/hook.bash\""
    echo "# <<< linux-lab-lfcs <<<"
} >> "$HOME/.bashrc"
echo "✔ registro de comandos en ~/.bashrc (solo mientras hay una lección o una kata activa)"

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) echo "Aviso: ~/.local/bin no está en tu PATH; abrí una terminal nueva o agregalo." ;;
esac

echo
echo "Listo. Abrí una terminal NUEVA (para cargar el registro) y probá:  aula mapa"
