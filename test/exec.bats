#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
  setup_version "3.5.1"
  create_executable "3.5.1" "tool"
  setup_m_venv "venv"
  configure_venv "true"
}

configure_venv() {
  cat > "${PYENV_ROOT}/versions/venv/pyvenv.cfg" <<EOS
home = ${PYENV_ROOT}/versions/3.5.1/bin
include-system-site-packages = $1
version = 3.5.1
EOS
}

# Source the hook and set PATH the way `pyenv-exec' does
run_hook() {
  PYENV_VERSION="$1" PYENV_COMMAND_PATH="$2" PYENV_BIN_PATH="${2%/*}" run bash -eo pipefail -c \
    'source "$1"; echo "${PYENV_BIN_PATH}:${PATH}"' - "${BATS_TEST_DIRNAME}/../etc/pyenv.d/exec/system-site-packages.bash"
}

@test "put the virtualenv before the source version for an inherited command" {
  run_hook "venv" "${PYENV_ROOT}/versions/3.5.1/bin/tool"

  assert_success "${PYENV_ROOT}/versions/venv/bin:${PYENV_ROOT}/versions/3.5.1/bin:${PATH}"
}

@test "put the virtualenv before the source version regardless of spacing in pyvenv.cfg" {
  cat > "${PYENV_ROOT}/versions/venv/pyvenv.cfg" <<EOS
home=${PYENV_ROOT}/versions/3.5.1/bin
 include-system-site-packages  =  True
EOS

  run_hook "venv" "${PYENV_ROOT}/versions/3.5.1/bin/tool"

  assert_success "${PYENV_ROOT}/versions/venv/bin:${PYENV_ROOT}/versions/3.5.1/bin:${PATH}"
}

@test "keep PATH for a command of the virtualenv itself" {
  run_hook "venv" "${PYENV_ROOT}/versions/venv/bin/tool"

  assert_success "${PYENV_ROOT}/versions/venv/bin:${PATH}"
}

@test "keep PATH if the virtualenv does not include system site packages" {
  for value in false true-ish; do
    configure_venv "$value"

    run_hook "venv" "${PYENV_ROOT}/versions/3.5.1/bin/tool"

    assert_success "${PYENV_ROOT}/versions/3.5.1/bin:${PATH}"
  done
}

@test "keep PATH for a command of a version other than the source version" {
  run_hook "venv" "${PYENV_ROOT}/versions/3.5.10/bin/tool"

  assert_success "${PYENV_ROOT}/versions/3.5.10/bin:${PATH}"
}

@test "keep PATH if the selected version is not a virtualenv" {
  setup_version "3.6.0"

  run_hook "3.6.0" "${PYENV_ROOT}/versions/3.5.1/bin/tool"

  assert_success "${PYENV_ROOT}/versions/3.5.1/bin:${PATH}"
}

@test "keep PATH if several versions are selected" {
  run_hook "venv:3.5.1" "${PYENV_ROOT}/versions/3.5.1/bin/tool"

  assert_success "${PYENV_ROOT}/versions/3.5.1/bin:${PATH}"
}

@test "keep PATH if the source version is not managed by Pyenv" {
  sed -i.bak "s:^home = .*:home = /usr/bin:" "${PYENV_ROOT}/versions/venv/pyvenv.cfg"

  run_hook "venv" "/usr/bin/tool"

  assert_success "/usr/bin:${PATH}"
}
