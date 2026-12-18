#!/usr/bin/env bats

load test_helper

@test "detect parent shell" {
  unset PYENV_SHELL
  SHELL=/bin/false run pyenv-virtualenv-init -
  assert_success
  assert_output_contains '  PROMPT_COMMAND="_pyenv_virtualenv_hook${PROMPT_COMMAND:+;${PROMPT_COMMAND}}"'
}

@test "detect parent shell from script (sh)" {
  unset PYENV_SHELL
  printf '#!/bin/sh\necho "$(pyenv-virtualenv-init -)"' > "${TMP}/script.sh"
  chmod +x ${TMP}/script.sh
  run ${TMP}/script.sh
  assert_success
  assert_output_contains_not '  PROMPT_COMMAND="_pyenv_virtualenv_hook${PROMPT_COMMAND:+;${PROMPT_COMMAND}}"'
  rm -f "${TMP}/script.sh"
}

@test "detect parent shell from script (bash)" {
  unset PYENV_SHELL
  printf '#!/bin/bash\necho "$(pyenv-virtualenv-init -)"' > "${TMP}/script.sh"
  chmod +x ${TMP}/script.sh
  run ${TMP}/script.sh
  assert_success
  assert_output_contains '  PROMPT_COMMAND="_pyenv_virtualenv_hook${PROMPT_COMMAND:+;${PROMPT_COMMAND}}"'
  rm -f "${TMP}/script.sh"
}

@test "fish instructions" {
  run pyenv-virtualenv-init fish
  assert [ "$status" -eq 1 ]
  assert_output_contains 'status --is-interactive; and source (pyenv virtualenv-init -|psub)'
}

@test "other shells instructions" {
    run pyenv-virtualenv-init some_other_sh
    assert [ "$status" -eq 1 ]
    assert_output_contains 'eval "$(pyenv virtualenv-init -)"'
}

@test "outputs bash-specific syntax" {
  export PYENV_VIRTUALENV_ROOT="${TMP}/pyenv/plugins/pyenv-virtualenv"
  run pyenv-virtualenv-init - bash
  assert_success
  assert_output <<EOS
PATH="\$(bash --norc -ec 'IFS=:; paths=(\$PATH);
for i in \${!paths[@]}; do
if [[ \${paths[i]} == "''${TMP}/pyenv/plugins/pyenv-virtualenv/shims''" ]]; then unset '\''paths[i]'\'';
fi; done;
echo "\${paths[*]}"')";
export PATH="${TMP}/pyenv/plugins/pyenv-virtualenv/shims:\${PATH}";
export PYENV_VIRTUALENV_INIT=1;
  _pyenv_vh_mtimes() {
    _mtimes="\$(command stat ${_stat_fmt} "\$@" 2>/dev/null)" || true
  }
_pyenv_virtualenv_hook() {
  local ret=\$?
  local _mtimes=""
  if [ -z "\${PYENV_VERSION-}" ]; then
    local _pvh_root="\${PYENV_ROOT:-\${HOME}/.pyenv}" _pvh_d="\${PWD%/}"
    while [ -n "\${_pvh_d}" ] && [ ! -f "\${_pvh_d}/.python-version" ]; do
      _pvh_d="\${_pvh_d%/*}"
    done
    local _pvh_file="\${_pvh_d}/.python-version"
    [ -f "\${_pvh_file}" ] || _pvh_file="\${_pvh_root}/version"
    _pyenv_vh_mtimes "\${_pvh_file}" "\${_pvh_root}/versions"
  fi
  if [ "\${PYENV_VERSION-}" = "\${_PYENV_VH_VERSION-}" ] \\
    && [ "\${VIRTUAL_ENV-}" = "\${_PYENV_VH_VENV-}" ] \\
    && [ "\${_mtimes}" = "\${_PYENV_VH_MTIMES-}" ]; then
    return \$ret
  fi
  if [ -n "\${VIRTUAL_ENV-}" ]; then
    eval "\$(pyenv sh-activate --quiet || pyenv sh-deactivate --quiet || true)" || true
  else
    eval "\$(pyenv sh-activate --quiet || true)" || true
  fi
  _PYENV_VH_VERSION="\${PYENV_VERSION-}"
  _PYENV_VH_VENV="\${VIRTUAL_ENV-}"
  _PYENV_VH_MTIMES="\${_mtimes}"
  return \$ret
};
if ! [[ "\${PROMPT_COMMAND-}" =~ _pyenv_virtualenv_hook ]]; then
  PROMPT_COMMAND="_pyenv_virtualenv_hook\${PROMPT_COMMAND:+;\${PROMPT_COMMAND}}"
fi
EOS
}

@test "outputs fish-specific syntax" {
  export PYENV_VIRTUALENV_ROOT="${TMP}/pyenv/plugins/pyenv-virtualenv"
  run pyenv-virtualenv-init - fish
  assert_success
  assert_output <<EOS
while set index (contains -i -- "${TMP}/pyenv/plugins/pyenv-virtualenv/shims" \$PATH)
set -eg PATH[\$index]; end; set -e index
set -gx PATH '${TMP}/pyenv/plugins/pyenv-virtualenv/shims' \$PATH;
set -gx PYENV_VIRTUALENV_INIT 1;
function _pyenv_virtualenv_hook --on-event fish_prompt;
  set -l ret \$status
  set -l mtimes
  if test -z "\$PYENV_VERSION"
    set -l root "\$PYENV_ROOT"
    test -n "\$root"; or set root "\$HOME/.pyenv"
    set -l d (string replace -r '/\$' '' -- "\$PWD")
    while test -n "\$d"; and not test -f "\$d/.python-version"
      set d (string replace -r '/[^/]*\$' '' -- "\$d")
    end
    set -l version_file "\$d/.python-version"
    test -f "\$version_file"; or set version_file "\$root/version"
    set mtimes (stat ${_stat_fmt} "\$version_file" "\$root/versions" 2>/dev/null)
  end
  if test "\$PYENV_VERSION" = "\$_PYENV_VH_VERSION" \\
    -a "\$VIRTUAL_ENV" = "\$_PYENV_VH_VENV" \\
    -a "\$mtimes" = "\$_PYENV_VH_MTIMES"
    return \$ret
  end
  if [ -n "\$VIRTUAL_ENV" ]
    pyenv activate --quiet; or pyenv deactivate --quiet; or true
  else
    pyenv activate --quiet; or true
  end
  set -g _PYENV_VH_VERSION "\$PYENV_VERSION"
  set -g _PYENV_VH_VENV "\$VIRTUAL_ENV"
  set -g _PYENV_VH_MTIMES \$mtimes
  return \$ret
end
EOS
}

@test "outputs zsh-specific syntax" {
  export PYENV_VIRTUALENV_ROOT="${TMP}/pyenv/plugins/pyenv-virtualenv"
  run pyenv-virtualenv-init - zsh
  assert_success
  assert_output <<EOS
export PATH="${TMP}/pyenv/plugins/pyenv-virtualenv/shims:\${PATH}";
export PYENV_VIRTUALENV_INIT=1;
if zmodload -F zsh/stat b:zstat 2>/dev/null; then
  _pyenv_vh_mtimes() {
    local -a _m
    builtin zstat -n -A _m +mtime -- \${^@}(N) 2>/dev/null || true
    _mtimes="\${(j: :)_m}"
  }
else
  _pyenv_vh_mtimes() {
    _mtimes="\$(command stat ${_stat_fmt} "\$@" 2>/dev/null)" || true
  }
fi
_pyenv_virtualenv_hook() {
  local ret=\$?
  local _mtimes=""
  if [ -z "\${PYENV_VERSION-}" ]; then
    local _pvh_root="\${PYENV_ROOT:-\${HOME}/.pyenv}" _pvh_d="\${PWD%/}"
    while [ -n "\${_pvh_d}" ] && [ ! -f "\${_pvh_d}/.python-version" ]; do
      _pvh_d="\${_pvh_d%/*}"
    done
    local _pvh_file="\${_pvh_d}/.python-version"
    [ -f "\${_pvh_file}" ] || _pvh_file="\${_pvh_root}/version"
    _pyenv_vh_mtimes "\${_pvh_file}" "\${_pvh_root}/versions"
  fi
  if [ "\${PYENV_VERSION-}" = "\${_PYENV_VH_VERSION-}" ] \\
    && [ "\${VIRTUAL_ENV-}" = "\${_PYENV_VH_VENV-}" ] \\
    && [ "\${_mtimes}" = "\${_PYENV_VH_MTIMES-}" ]; then
    return \$ret
  fi
  if [ -n "\${VIRTUAL_ENV-}" ]; then
    eval "\$(pyenv sh-activate --quiet || pyenv sh-deactivate --quiet || true)" || true
  else
    eval "\$(pyenv sh-activate --quiet || true)" || true
  fi
  _PYENV_VH_VERSION="\${PYENV_VERSION-}"
  _PYENV_VH_VENV="\${VIRTUAL_ENV-}"
  _PYENV_VH_MTIMES="\${_mtimes}"
  return \$ret
};
typeset -g -a precmd_functions
if [[ -z \$precmd_functions[(r)_pyenv_virtualenv_hook] ]]; then
  precmd_functions=(_pyenv_virtualenv_hook \$precmd_functions);
fi
EOS
}

@test "outputs other shells syntax" {
  export PYENV_VIRTUALENV_ROOT="${TMP}/pyenv/plugins/pyenv-virtualenv"
  run pyenv-virtualenv-init - some_other_sh
  assert_success
  assert_output <<EOS
export PATH="${TMP}/pyenv/plugins/pyenv-virtualenv/shims:\${PATH}";
export PYENV_VIRTUALENV_INIT=1;
EOS
}

@test "prompt hook only reruns activate when a version file changes" {
  create_path_executable pyenv <<SH
#!/bin/sh
[ "\$1" != "sh-activate" ] || echo "activate"
SH
  mkdir -p "${TMP}/project/src" "${TMP}/project/docs" "${TMP}/root/versions"
  # Creating files in them gives a different mtime even within the same second
  touch -t 200001010000 "${TMP}/project" "${TMP}/project/src" "${TMP}/root/versions"
  cat > "${TMP}/hook.bash" <<"SH"
eval "$(pyenv-virtualenv-init - bash)"
activate() { echo "$step"; }
prompt() { step="$1"; _pyenv_virtualenv_hook; }
cd "${TMP}/project/src"
prompt "first prompt"
prompt "unchanged"
cd ../docs
prompt "other directory, same version file"
cd ../src
touch file ../file
prompt "unrelated files"
touch ../.python-version
prompt "version file created in parent"
mv ../.python-version .
prompt "version file moved"
touch -t 200001010000 .python-version
prompt "version file changed"
rm .python-version
prompt "version file deleted"
mkdir "${PYENV_ROOT}/versions/venv"
prompt "version installed"
SH

  PYENV_ROOT="${TMP}/root" PYENV_VERSION= run bash -e "${TMP}/hook.bash"

  assert_success
  assert_output <<OUT
first prompt
version file created in parent
version file moved
version file changed
version file deleted
version installed
OUT
}
