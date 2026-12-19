virtualenv_make_shims() {
  local env restore_nullglob=
  local files=()
  if ! shopt -q nullglob; then
    shopt -s nullglob
    restore_nullglob=1
  fi
  for env in "$PYENV_ROOT"/versions/*/envs/*; do
    # Pyenv already scanned the top-level link. Environments under
    # different Python versions can share a name, so check the target.
    if [[ "$env" -ef "$PYENV_ROOT/versions/${env##*/}" ]]; then
      continue
    fi
    files+=("$env"/bin/*)
  done
  if [[ -n "$restore_nullglob" ]]; then
    shopt -u nullglob
  fi
  if (( ${#files[@]} )); then
    make_shims $(printf '%s\n' "${files[@]##*/}" | sort -u)
  fi
}

if declare -f make_shims 1>/dev/null 2>&1; then
  virtualenv_make_shims
fi
