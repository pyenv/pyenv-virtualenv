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
    _mtimes="\$(command stat ${_stat_fmt} "\${_PYENV_VH_PATHS[@]}" 2>/dev/null)" || true
  }
_PYENV_VH_RESTORE_PROMPT=--restore-prompt
_pyenv_virtualenv_hook() {
  local ret=\$?
  local _mtimes
  if [ -z "\${_PYENV_VH_RESTORE_PROMPT-}" ] \\
    && [ "\${PYENV_VERSION-}" = "\${_PYENV_VH_VERSION-}" ] \\
    && [ "\${VIRTUAL_ENV-}" = "\${_PYENV_VH_VENV-}" ]; then
    if [ -n "\${PYENV_VERSION-}" ]; then
      return \$ret
    fi
    if [ "\${PWD}" = "\${_PYENV_VH_PWD-}" ]; then
      _pyenv_vh_mtimes
      if [ "\${_mtimes}" = "\${_PYENV_VH_MTIMES-}" ]; then
        return \$ret
      fi
    fi
  fi
  if [ -n "\${VIRTUAL_ENV-}" ]; then
    eval "\$(pyenv sh-activate --quiet \${_PYENV_VH_RESTORE_PROMPT-} || pyenv sh-deactivate --quiet || true)" || true
  else
    eval "\$(pyenv sh-activate --quiet || true)" || true
  fi
  unset _PYENV_VH_RESTORE_PROMPT
  _PYENV_VH_PWD="\${PWD}"
  _PYENV_VH_VERSION="\${PYENV_VERSION-}"
  _PYENV_VH_VENV="\${VIRTUAL_ENV-}"
  local _pvh_d="\${PWD}" _pvh_found_local=0
  _PYENV_VH_PATHS=()
  while :; do
    _PYENV_VH_PATHS+=("\${_pvh_d}/.python-version")
    if [ -f "\${_pvh_d}/.python-version" ]; then
      _pvh_found_local=1
      break
    fi
    [ "\${_pvh_d}" = "/" ] && break
    _pvh_d="\${_pvh_d%/*}"
    [ -z "\${_pvh_d}" ] && _pvh_d="/"
  done
  if [ "\${_pvh_found_local}" = "0" ]; then
    _PYENV_VH_PATHS+=("\${PYENV_ROOT:-\${HOME}/.pyenv}/version")
  fi
  _pyenv_vh_mtimes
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
begin
  set -l _pvh_cmd path
  if builtin -q path 2>/dev/null; and builtin \$_pvh_cmd mtime -q / 2>/dev/null
    function _pyenv_vh_mtimes --inherit-variable _pvh_cmd
      for file in \$_PYENV_VH_PATHS
        builtin \$_pvh_cmd mtime -- "\$file"; or echo -
      end
    end
  else
    function _pyenv_vh_mtimes
      stat ${_stat_fmt} \$_PYENV_VH_PATHS 2>/dev/null
    end
  end
end
set -g _PYENV_VH_RESTORE_PROMPT --restore-prompt
function _pyenv_virtualenv_hook --on-event fish_prompt;
  set -l ret \$status
  if test -z "\$_PYENV_VH_RESTORE_PROMPT" \\
    -a "\$PYENV_VERSION" = "\$_PYENV_VH_VERSION" \\
    -a "\$VIRTUAL_ENV" = "\$_PYENV_VH_VENV"
    if test -n "\$PYENV_VERSION"
      return \$ret
    end
    if test "\$PWD" = "\$_PYENV_VH_PWD"
      set -l mtimes (_pyenv_vh_mtimes)
      if test "\$mtimes" = "\$_PYENV_VH_MTIMES"
        return \$ret
      end
    end
  end
  if [ -n "\$VIRTUAL_ENV" ]
    pyenv activate --quiet \$_PYENV_VH_RESTORE_PROMPT; or pyenv deactivate --quiet; or true
  else
    pyenv activate --quiet; or true
  end
  set -e _PYENV_VH_RESTORE_PROMPT
  set -g _PYENV_VH_PWD "\$PWD"
  set -g _PYENV_VH_VERSION "\$PYENV_VERSION"
  set -g _PYENV_VH_VENV "\$VIRTUAL_ENV"
  set -l d "\$PWD"
  set -l _pvh_found_local 0
  set -g _PYENV_VH_PATHS
  while true
    set -g _PYENV_VH_PATHS \$_PYENV_VH_PATHS "\$d/.python-version"
    if test -f "\$d/.python-version"
      set _pvh_found_local 1
      break
    end
    test "\$d" = "/"; and break
    set d (string replace -r '/[^/]*\$' '' -- "\$d")
    test -z "\$d"; and set d "/"
  end
  if test "\$_pvh_found_local" = "0"
    set -l _pvh_root "\$PYENV_ROOT"
    test -n "\$_pvh_root"; or set _pvh_root "\$HOME/.pyenv"
    set -g _PYENV_VH_PATHS \$_PYENV_VH_PATHS "\$_pvh_root/version"
  end
  set -g _PYENV_VH_MTIMES (_pyenv_vh_mtimes)
  return \$ret
end
EOS
}

@test "fish tracks moved version files and symlink targets using path mtime where available" {
  fish --no-config -c true 2>/dev/null || skip "fish --no-config not available"

  create_path_executable pyenv <<'SH'
#!/bin/sh
[ "$1" != activate ] || echo "$step"
SH
  mkdir -p "${TMP}/project/src"
  pyenv-virtualenv-init - fish > "${TMP}/hook.fish"
  # Record only stat calls made at prompt time, after initialization.
  create_path_executable stat <<SH
#!/bin/sh
: > "\$TMP/stat.called"
exec "$(command -v stat)" "\$@"
SH
  cat >> "${TMP}/hook.fish" <<'FISH'
function prompt
  set -gx step $argv[1]
  _pyenv_virtualenv_hook
end
cd "$TMP/project/src"
prompt initial
prompt unchanged
touch -t 200001010000 ../target
ln -s "$TMP/project/target" ../.python-version
prompt parent
mv ../.python-version .
prompt moved
touch -t 200101010000 ../target
prompt edited
rm ../target
prompt removed
prompt unchanged
FISH

  PYENV_ROOT="${TMP}/root" PYENV_VERSION= VIRTUAL_ENV= run fish --no-config "${TMP}/hook.fish"
  assert_success
  assert_output <<OUT
initial
parent
moved
edited
removed
OUT
  if fish --no-config -c 'builtin -q path; and path mtime -q /' 2>/dev/null; then
    assert [ ! -e "${TMP}/stat.called" ]
  fi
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
    builtin zstat -n -A _m +mtime -- \${^_PYENV_VH_PATHS[@]}(N) 2>/dev/null || true
    _mtimes="\${_m[*]-}"
  }
else
  _pyenv_vh_mtimes() {
    _mtimes="\$(command stat ${_stat_fmt} "\${_PYENV_VH_PATHS[@]}" 2>/dev/null)" || true
  }
fi
_PYENV_VH_RESTORE_PROMPT=--restore-prompt
_pyenv_virtualenv_hook() {
  local ret=\$?
  local _mtimes
  if [ -z "\${_PYENV_VH_RESTORE_PROMPT-}" ] \\
    && [ "\${PYENV_VERSION-}" = "\${_PYENV_VH_VERSION-}" ] \\
    && [ "\${VIRTUAL_ENV-}" = "\${_PYENV_VH_VENV-}" ]; then
    if [ -n "\${PYENV_VERSION-}" ]; then
      return \$ret
    fi
    if [ "\${PWD}" = "\${_PYENV_VH_PWD-}" ]; then
      _pyenv_vh_mtimes
      if [ "\${_mtimes}" = "\${_PYENV_VH_MTIMES-}" ]; then
        return \$ret
      fi
    fi
  fi
  if [ -n "\${VIRTUAL_ENV-}" ]; then
    eval "\$(pyenv sh-activate --quiet \${_PYENV_VH_RESTORE_PROMPT-} || pyenv sh-deactivate --quiet || true)" || true
  else
    eval "\$(pyenv sh-activate --quiet || true)" || true
  fi
  unset _PYENV_VH_RESTORE_PROMPT
  _PYENV_VH_PWD="\${PWD}"
  _PYENV_VH_VERSION="\${PYENV_VERSION-}"
  _PYENV_VH_VENV="\${VIRTUAL_ENV-}"
  local _pvh_d="\${PWD}" _pvh_found_local=0
  _PYENV_VH_PATHS=()
  while :; do
    _PYENV_VH_PATHS+=("\${_pvh_d}/.python-version")
    if [ -f "\${_pvh_d}/.python-version" ]; then
      _pvh_found_local=1
      break
    fi
    [ "\${_pvh_d}" = "/" ] && break
    _pvh_d="\${_pvh_d%/*}"
    [ -z "\${_pvh_d}" ] && _pvh_d="/"
  done
  if [ "\${_pvh_found_local}" = "0" ]; then
    _PYENV_VH_PATHS+=("\${PYENV_ROOT:-\${HOME}/.pyenv}/version")
  fi
  _pyenv_vh_mtimes
  _PYENV_VH_MTIMES="\${_mtimes}"
  return \$ret
};
typeset -g -a precmd_functions
if [[ -z "\${(M)precmd_functions[@]:#_pyenv_virtualenv_hook}" ]]; then
  precmd_functions=(_pyenv_virtualenv_hook "\${precmd_functions[@]}");
fi
EOS
}

@test "zsh prompt hook works with nounset and ksh_arrays" {
  command -v zsh >/dev/null || skip "zsh not available"

  create_path_executable pyenv <<'SH'
#!/bin/sh
[ "$1" != "sh-activate" ] || echo 'echo "$step"'
SH
  mkdir -p "${TMP}/project/src"
  cat > "${TMP}/hook.zsh" <<'ZSH'
setopt ${=OPTIONS}
[[ -z "$EXISTING" ]] || precmd_functions=(${=EXISTING})
init="$(pyenv-virtualenv-init - zsh)"
eval "$init"
eval "$init"
echo "${precmd_functions[@]}"
prompt() { step="$1"; _pyenv_virtualenv_hook; }
cd "${TMP}/project/src"
prompt "first prompt"
prompt "unchanged"
touch ../.python-version
prompt "version file created in parent"
ZSH

  for options in nounset ksh_arrays "nounset ksh_arrays"; do
    for existing in "" "first_hook second_hook"; do
      OPTIONS="$options" EXISTING="$existing" PYENV_ROOT="${TMP}/root" PYENV_VERSION= run zsh -f "${TMP}/hook.zsh"

      assert_success
      assert_output <<OUT
_pyenv_virtualenv_hook${existing:+ $existing}
first prompt
version file created in parent
OUT
      rm "${TMP}/project/.python-version"
    done
  done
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
  mkdir -p "${TMP}/project/src"
  # Creating files in them gives a different mtime even within the same second
  touch -t 200001010000 "${TMP}/project" "${TMP}/project/src"
  cat > "${TMP}/hook.bash" <<"SH"
eval "$(pyenv-virtualenv-init - bash)"
activate() { echo "$step"; }
prompt() { step="$1"; _pyenv_virtualenv_hook; }
cd "${TMP}/project/src"
prompt "first prompt"
prompt "unchanged"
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
SH

  PYENV_ROOT="${TMP}/root" PYENV_VERSION= run bash -e "${TMP}/hook.bash"

  assert_success
  assert_output <<OUT
first prompt
version file created in parent
version file moved
version file changed
version file deleted
OUT
}

@test "prompt hook restores the prompt once after each init if a virtualenv is active" {
  create_path_executable pyenv <<'SH'
#!/bin/sh
[ "$1" != "sh-activate" ] || echo "echo '$step:$*'"
SH
  cat > "${TMP}/hook.sh" <<"SH"
prompt() { export step="$1"; _pyenv_virtualenv_hook; }
cd "${TMP}"
eval "$init"
prompt "first prompt"
prompt "unchanged"
eval "$init"
prompt "init again"
prompt "unchanged"
touch .python-version
prompt "version file created"
SH

  for shell in bash zsh; do
    command -v "$shell" >/dev/null || continue
    init="$(pyenv-virtualenv-init - "$shell")" PYENV_ROOT="${TMP}/root" PYENV_VERSION= \
      VIRTUAL_ENV="${TMP}/venv" run "$shell" -e "${TMP}/hook.sh"

    assert_success
    assert_output <<OUT
first prompt:sh-activate --quiet --restore-prompt
init again:sh-activate --quiet --restore-prompt
version file created:sh-activate --quiet
OUT
    rm "${TMP}/.python-version"
  done
}

@test "prompt hook restores the prompt once after each init if a virtualenv is active (fish)" {
  fish --no-config -c true 2>/dev/null || skip "fish --no-config not available"

  create_path_executable pyenv <<'SH'
#!/bin/sh
[ "$1" != activate ] || echo "$step:$*"
SH
  pyenv-virtualenv-init - fish > "${TMP}/init.fish"
  cat > "${TMP}/hook.fish" <<'FISH'
function prompt
  set -gx step $argv[1]
  _pyenv_virtualenv_hook
end
cd "$TMP"
source init.fish
prompt "first prompt"
prompt "unchanged"
source init.fish
prompt "init again"
prompt "unchanged"
touch .python-version
prompt "version file created"
FISH

  PYENV_ROOT="${TMP}/root" PYENV_VERSION= VIRTUAL_ENV="${TMP}/venv" run fish --no-config "${TMP}/hook.fish"

  assert_success
  assert_output <<OUT
first prompt:activate --quiet --restore-prompt
init again:activate --quiet --restore-prompt
version file created:activate --quiet
OUT
}
