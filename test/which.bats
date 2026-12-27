#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
  setup_m_venv "env"
  create_executable "base" "tool"
}

which_hook() {
  local PYENV_COMMAND="tool" PYENV_COMMAND_PATH="$1"
  source "${BATS_TEST_DIRNAME}/../etc/pyenv.d/which/system-site-packages.bash"
  echo "$PYENV_COMMAND_PATH"
}

configure_venv() {
  cat > "${PYENV_ROOT}/versions/env/pyvenv.cfg" <<OUT
home = ${PYENV_ROOT}/versions/base/bin
include-system-site-packages = $1
OUT
}

@test "find a base command after the system PATH lookup failed" {
  configure_venv true
  stub pyenv-version-name "echo env"

  run which_hook ""

  assert_success "${PYENV_ROOT}/versions/base/bin/tool"
  unstub pyenv-version-name
}

@test "do not inherit a base command in an isolated venv" {
  configure_venv false
  stub pyenv-version-name "echo env"

  run which_hook ""

  assert_success ""
  unstub pyenv-version-name
}

@test "keep the command already found in the venv" {
  configure_venv true
  create_executable "env" "tool"

  run which_hook "${PYENV_ROOT}/versions/env/bin/tool"

  assert_success "${PYENV_ROOT}/versions/env/bin/tool"
}

@test "ignore a directory with the requested command name" {
  configure_venv true
  stub pyenv-version-name "echo env"
  remove_executable "base" "tool"
  mkdir "${PYENV_ROOT}/versions/base/bin/tool"

  run which_hook ""

  assert_success ""
  unstub pyenv-version-name
}

@test "ignore a non-executable file with the requested command name" {
  configure_venv true
  stub pyenv-version-name "echo env"
  chmod -x "${PYENV_ROOT}/versions/base/bin/tool"

  run which_hook ""

  assert_success ""
  unstub pyenv-version-name
}
