# hook.bash — registra los comandos que tipeás MIENTRAS hay una kata o una lección activa.
# install.sh agrega a tu ~/.bashrc una línea que carga este archivo.
# Formato de ~/.rogue/historial.log: epoch<TAB>código de salida<TAB>directorio<TAB>comando
# Fuera de eso no se registra nada: ~/.rogue/activo marca la kata en curso y
# ~/.rogue/aula-activa la lección del Aula en curso.

[ -n "${__ROGUE_HOOK:-}" ] && return
__ROGUE_HOOK=1

__rogue_log() {
    local rc=$?
    if [ -e "$HOME/.rogue/activo" ] || [ -e "$HOME/.rogue/aula-activa" ]; then
        local h num cmd
        h=$(HISTTIMEFORMAT='' builtin history 1)
        if [[ "$h" =~ ^[[:space:]]*([0-9]+)[*]?[[:space:]]+(.*)$ ]]; then
            num=${BASH_REMATCH[1]}; cmd=${BASH_REMATCH[2]}
            # el primer prompt de la terminal muestra el último comando de la sesión
            # anterior: solo se toma como referencia, no se registra
            if [ -n "${__rogue_ultimo:-}" ] && [ "$num" != "$__rogue_ultimo" ] && [ -n "$cmd" ]; then
                cmd=${cmd//$'\t'/ }; cmd=${cmd//$'\n'/ ⏎ }
                printf '%s\t%s\t%s\t%s\n' "$EPOCHSECONDS" "$rc" "$PWD" "$cmd" >> "$HOME/.rogue/historial.log"
            fi
            __rogue_ultimo=$num
        fi
    fi
    return $rc
}

if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
    PROMPT_COMMAND=(__rogue_log "${PROMPT_COMMAND[@]}")
else
    PROMPT_COMMAND="__rogue_log${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi
