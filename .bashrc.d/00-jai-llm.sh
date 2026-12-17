# vim: set autoindent smartindent ts=4 sw=4 sts=4 noet filetype=sh:

# define_llm_alias <name> <binary> <guard-dir> <exempt-dir>...
# <name>: binary/alias to shadow; <binary>: executable added to PATH when <guard-dir> exists;
# remaining arguments: directories exempted from the jai jail (created if missing).
# <NAME>_ARGS (e.g. KILO_ARGS) may hold extra jai arguments evaluated at alias invocation.
function define_llm_alias
{
	local NAME="$1"
	local BIN="$2"
	local GUARD_DIR="$3"
	shift 3
	local BINDIR="${BIN%/*}"
	if [[ -d "$GUARD_DIR" && -x "$BIN" ]]; then
		if [[ ":$PATH:" != *":$BINDIR:"* ]]; then
			PATH="$BINDIR:$PATH"
		fi
	fi
	if [[ ! -v WHENCE_CMD ]]; then
		local -a WHENCE_CMD
		if [[ -v BASH_VERSION ]]; then
			shopt -s extglob
			WHENCE_CMD=(builtin type -P)
		elif [[ -v ZSH_VERSION ]]; then
			setopt extendedglob
			WHENCE_CMD=(builtin whence -p)
		fi
	fi
	if "${WHENCE_CMD[@]}" "$NAME" > /dev/null 2>&1; then
		if "${WHENCE_CMD[@]}" jai > /dev/null 2>&1; then
			local -a DIR_ARGS=()
			local DIR ALIAS_DIR
			for DIR in "$@"; do
				if [[ "$DIR" == "$HOME/"* ]]; then
					ALIAS_DIR='$HOME/'"${DIR#"$HOME"/}"
				else
					ALIAS_DIR="$DIR"
				fi
				DIR_ARGS+=("--dir!=\"$ALIAS_DIR\"")
			done
			local JAI_ARGS=""
			printf -v JAI_ARGS ' %s' "${DIR_ARGS[@]}"
			local ARGS_VAR
			if [[ -v ZSH_VERSION ]]; then
				ARGS_VAR="${(U)NAME}_ARGS"
			else
				ARGS_VAR="${NAME^^}_ARGS"
			fi
			declare -ga "$ARGS_VAR"
			local EXTRA_ARGS="\"\${${ARGS_VAR}[@]}\""
			alias "$NAME=printf '\\033[1;97;40mINFO\\033[0m\\033[92;40m: $NAME is running the agent jailed!\\033[0m\\n'; command $NAME upgrade; jai$JAI_ARGS $EXTRA_ARGS $NAME"
		else
			alias "$NAME=printf '\\033[31;43mWARNING: $NAME is running unjailed!\\033[0m\\n'; command $NAME"
		fi
	fi
}
