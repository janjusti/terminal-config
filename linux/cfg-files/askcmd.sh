# Zsh helper sourced by aliases.zsh. Generates a command and queues it for review.
askcmd() {
  local model='gpt-6-luna'
  local effort='low'
  local answer prompt codex_status
  local -a codex_args

  while (( $# )); do
    case "$1" in
      --model)
        if (( $# < 2 )) || [[ -z "$2" || "$2" == -* ]]; then
          print -u2 -- 'askcmd: --model requires a value.'
          return 2
        fi
        model=$2
        shift 2
        ;;
      --model=*)
        model="${1#--model=}"
        if [[ -z "$model" ]]; then
          print -u2 -- 'askcmd: --model requires a value.'
          return 2
        fi
        shift
        ;;
      --effort)
        if (( $# < 2 )) || [[ -z "$2" || "$2" == -* ]]; then
          print -u2 -- 'askcmd: --effort requires a value.'
          return 2
        fi
        effort=$2
        shift 2
        ;;
      --effort=*)
        effort="${1#--effort=}"
        if [[ -z "$effort" ]]; then
          print -u2 -- 'askcmd: --effort requires a value.'
          return 2
        fi
        shift
        ;;
      --)
        shift
        break
        ;;
      -*)
        print -u2 -- "askcmd: unknown option: $1"
        print -u2 -- 'Usage: askcmd [--model MODEL] [--effort LEVEL] [--] request'
        return 2
        ;;
      *)
        break
        ;;
    esac
  done

  case "$effort" in
    none|minimal|low|medium|high|xhigh|max) ;;
    *)
      print -u2 -- "askcmd: unsupported effort value: $effort"
      return 2
      ;;
  esac

  if (( $# == 0 )); then
    print -u2 -- 'Usage: askcmd [--model MODEL] [--effort LEVEL] [--] request'
    return 2
  fi

  prompt="Gere um único comando de shell para: $*. Responda somente com o comando, sem Markdown. Não execute comandos, leia arquivos ou edite nada."
  codex_args=(
    exec
    --ignore-user-config
    --ephemeral
    --skip-git-repo-check
    --sandbox read-only
    --model "$model"
    -c "model_reasoning_effort=\"$effort\""
  )

  if [[ -t 2 ]]; then
    if [[ "${ASKCMD_VERBOSE:-0}" == '1' ]]; then
      print -u2 -- 'askcmd: consultando o Codex...'
    else
      printf '\r\033[2Kaskcmd: consultando o Codex...' >&2
    fi
  fi

  if [[ "${ASKCMD_VERBOSE:-0}" == '1' ]]; then
    answer=$(command codex "${codex_args[@]}" "$prompt")
    codex_status=$?
  else
    answer=$(command codex "${codex_args[@]}" "$prompt" 2>/dev/null)
    codex_status=$?
  fi

  if [[ -t 2 && "${ASKCMD_VERBOSE:-0}" != '1' ]]; then
    printf '\r\033[2K' >&2
  fi

  if (( codex_status != 0 )); then
    print -u2 -- "askcmd: codex exec failed with status $codex_status. Set ASKCMD_VERBOSE=1 to see details."
    return "$codex_status"
  fi

  [[ -n "$answer" ]] || return 0
  builtin print -z -- "$answer"
}
