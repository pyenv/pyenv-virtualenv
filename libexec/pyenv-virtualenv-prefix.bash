#!/usr/bin/env bash
# Summary: Check if a version is a virtualenv and find what it's based on
# Usage: . pyenv-virtualenv-prefix.bash

. "${BASH_SOURCE%/*}/pyenv-virtualenv-realpath"

# Sets PYENV_PREFIX_PATH to the version's prefix and VIRTUALENV_PREFIX_PATH to that of its base version.
# Fails if the version is not a virtualenv.
# `set -e' has no effect here if the caller checks for that, so handle errors explicitly.
find_virtualenv_prefix() {
  local version="$1"
  VIRTUALENV_PREFIX_PATH=

  if [ "$version" = "system" ]; then
    echo "pyenv-virtualenv: version \`${version}' is not a virtualenv" 1>&2
    return 1
  fi

  # In the vast majority of cases, there's a direct match and
  # not spawning `pyenv-prefix' saves about half the invocation time
  # with a single argument which accumulates when called repeatedly
  # (e.g. from `pyenv-virtualenvs').
  # `pyenv-prefix' also does not have hooks to worry about.
  PYENV_PREFIX_PATH="${PYENV_ROOT}/versions/${version}"
  if [[ ! -d "$PYENV_PREFIX_PATH" ]]; then
    PYENV_PREFIX_PATH="$(pyenv-prefix "${version}")" || return 1
  fi

  if [ -x "${PYENV_PREFIX_PATH}/bin/python" ]; then
    if [ -f "${PYENV_PREFIX_PATH}/bin/activate" ]; then
      if [ -f "${PYENV_PREFIX_PATH}/bin/conda" ]; then
        # conda
        VIRTUALENV_PREFIX_PATH="${PYENV_PREFIX_PATH}"
      else
        if [ -f "${PYENV_ROOT}/versions/${version}/pyvenv.cfg" ]; then
          # venv
          virtualenv_binpath="$(cut -b 1-1024 "${PYENV_ROOT}/versions/${version}/pyvenv.cfg" | sed -n '/^ *home *= */s///p' || true)"
          VIRTUALENV_PREFIX_PATH="${virtualenv_binpath%/bin}"
        else
          # virtualenv
          if [ -d "${PYENV_ROOT}/versions/${version}/Lib" ]; then
            # jython
            virtualenv_libpath="${PYENV_ROOT}/versions/${version}/Lib"
          else
            if [ -d "${PYENV_ROOT}/versions/${version}/lib-python" ]; then
              # pypy
              virtualenv_libpath="${PYENV_ROOT}/versions/${version}/lib-python"
            else
              virtualenv_libpath="${PYENV_ROOT}/versions/${version}/lib"
            fi
          fi
          virtualenv_orig_prefix="$(find "${virtualenv_libpath}/" -maxdepth 2 -type f -and -name "orig-prefix.txt" 2>/dev/null | head -1)"
          if [ -f "${virtualenv_orig_prefix}" ]; then
            VIRTUALENV_PREFIX_PATH="$(cat "${virtualenv_orig_prefix}" 2>/dev/null || true)"
          fi
        fi
      fi
    elif [ -d "${PYENV_PREFIX_PATH}/conda-meta" ]; then
      # conda
      VIRTUALENV_PREFIX_PATH="$(realpath "${PYENV_PREFIX_PATH}"/../..)"
    fi
    if [ ! -d "${VIRTUALENV_PREFIX_PATH}" ]; then
      echo "pyenv-virtualenv: version \`${version}' is not a virtualenv" 1>&2
      return 1
    fi
  else
    echo "pyenv-virtualenv: \`python' not found in version \`${version}'" 1>&2
    return 1
  fi
}
