resolve_link() {
  $(type -p greadlink readlink | head -1) "$1"
}

_pyenv_virtualenv_normalize_path() {
  local path="$1"
  local prefix=""
  if [[ "$path" == /* ]]; then
    prefix="/"
  fi
  local raw_parts=()
  IFS="/" read -r -a raw_parts <<< "$path" || true
  local parts=()
  local len=0
  local segment
  if [ "${#raw_parts[@]}" -gt 0 ]; then
    for segment in "${raw_parts[@]}"; do
      case "$segment" in
      "" | "." )
        ;;
      ".." )
        if [ "$len" -gt 0 ] && [ "${parts[$((len - 1))]}" != ".." ]; then
          len=$((len - 1))
          unset "parts[$len]"
        elif [ -z "$prefix" ]; then
          parts[$len]=".."
          len=$((len + 1))
        fi
        ;;
      * )
        parts[$len]="$segment"
        len=$((len + 1))
        ;;
      esac
    done
  fi
  local joined=""
  if [ "$len" -gt 0 ]; then
    local IFS="/"
    joined="${parts[*]}"
  fi
  printf '%s\n' "${prefix}${joined}"
}

uninstall_related_virtual_env() {
  if [ -n "${DEFINITION}" ]; then
    if [[ "${DEFINITION}" != "${DEFINITION%/envs/*}" ]]; then
      # Uninstall virtualenv by long name
      pyenv-virtualenv-delete ${FORCE:+-f} "${DEFINITION}"
    else
      VERSION_NAME="${VERSION_NAME:-${DEFINITION##*/}}"
      PREFIX="${PREFIX:-${PYENV_ROOT}/versions/${VERSION_NAME}}"
      if [ -L "${PREFIX}" ]; then
        REAL_PREFIX="$(resolve_link "${PREFIX}" 2>/dev/null || true)"
        if [ -n "${REAL_PREFIX}" ]; then
          local versions_prefix physical_versions_prefix prefix_dir resolved_target
          versions_prefix="$(_pyenv_virtualenv_normalize_path "${PYENV_ROOT}/versions")/"
          physical_versions_prefix="$(cd -P "${PYENV_ROOT}/versions" 2>/dev/null && pwd -P || true)"
          if [ -n "${physical_versions_prefix}" ]; then
            physical_versions_prefix="${physical_versions_prefix%/}/"
          fi
          case "${REAL_PREFIX}" in
          /* )
            resolved_target="$(_pyenv_virtualenv_normalize_path "${REAL_PREFIX}")"
            ;;
          * )
            prefix_dir="${PREFIX%/*}"
            if [ "${prefix_dir}" = "${PREFIX}" ]; then
              prefix_dir="."
            fi
            resolved_target="$(_pyenv_virtualenv_normalize_path "${prefix_dir}/${REAL_PREFIX}")"
            ;;
          esac
          case "${resolved_target}" in
          "${versions_prefix}"?*/envs/?* )
            # Uninstall virtualenv by short name
            REAL_DEFINITION="${resolved_target#"$versions_prefix"}"
            pyenv-virtualenv-delete ${FORCE:+-f} "${REAL_DEFINITION}"
            return
            ;;
          esac
          if [ -n "${physical_versions_prefix}" ] && [ "${physical_versions_prefix}" != "${versions_prefix}" ]; then
            case "${resolved_target}" in
            "${physical_versions_prefix}"?*/envs/?* )
              # Uninstall virtualenv by short name (resolved through symlinked PYENV_ROOT)
              REAL_DEFINITION="${resolved_target#"$physical_versions_prefix"}"
              pyenv-virtualenv-delete ${FORCE:+-f} "${REAL_DEFINITION}"
              return
              ;;
            esac
          fi
        fi
      fi
      # Uninstall all virtualenvs inside `envs` directory too
      local restore_nullglob=
      if ! shopt -q nullglob; then
        shopt -s nullglob
        restore_nullglob=1
      fi
      for virtualenv in "${PREFIX}/envs/"*; do
        pyenv-virtualenv-delete ${FORCE:+-f} "${VERSION_NAME}/envs/${virtualenv##*/}"
      done
      if [ -n "$restore_nullglob" ]; then
        shopt -u nullglob
      fi
    fi
  fi
}

before_uninstall "uninstall_related_virtual_env"
