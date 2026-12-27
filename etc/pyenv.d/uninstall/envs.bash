resolve_link() {
  $(type -p greadlink readlink | head -1) "$1"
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
        local versions_prefix="${PYENV_ROOT}/versions/"
        REAL_PREFIX="$(resolve_link "${PREFIX}" 2>/dev/null || true)"
        case "${REAL_PREFIX}" in
        "${versions_prefix}"*/envs/* )
          # Uninstall virtualenv by short name (absolute compat symlink)
          REAL_DEFINITION=${REAL_PREFIX#"$versions_prefix"}
          pyenv-virtualenv-delete ${FORCE:+-f} "${REAL_DEFINITION}"
          return
          ;;
        /* | ../* )
          ;;
        */envs/* )
          # Uninstall virtualenv by short name (relative compat symlink)
          pyenv-virtualenv-delete ${FORCE:+-f} "${REAL_PREFIX}"
          return
          ;;
        esac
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
