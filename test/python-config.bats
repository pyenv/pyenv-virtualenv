#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
  setup_version "3.5.1"
}

# Source the hook the way `pyenv-which' does when no version has the command:
# the system PATH lookup comes last and leaves PYENV_COMMAND_PATH empty
run_hook() {
  PYENV_COMMAND="$1" PYENV_COMMAND_PATH="${2:-}" run bash -eo pipefail -c \
    'source "$1"; echo "$PYENV_COMMAND_PATH"' - "${BATS_TEST_DIRNAME}/../etc/pyenv.d/which/python-config.bash"
}

create_m_venv() {
  setup_m_venv "venv"
  cat > "${PYENV_ROOT}/versions/venv/pyvenv.cfg" <<EOS
home = ${PYENV_ROOT}/versions/3.5.1/bin
version = 3.5.1
EOS
}

@test "find python-config of the source version of a venv" {
  create_m_venv
  create_executable "3.5.1" "python3.5-config"
  stub pyenv-version-name "echo venv"

  run_hook python3.5-config

  assert_success "${PYENV_ROOT}/versions/3.5.1/bin/python3.5-config"
  unstub pyenv-version-name
}

@test "find python-config of the source version of a virtualenv" {
  setup_virtualenv "venv"
  mkdir -p "${PYENV_ROOT}/versions/venv/lib/python3.5"
  echo "${PYENV_ROOT}/versions/3.5.1" > "${PYENV_ROOT}/versions/venv/lib/python3.5/orig-prefix.txt"
  create_executable "3.5.1" "python3-config"
  stub pyenv-version-name "echo venv"

  run_hook python3-config

  assert_success "${PYENV_ROOT}/versions/3.5.1/bin/python3-config"
  unstub pyenv-version-name
}

@test "find nothing if only another version has python-config" {
  create_m_venv
  create_executable "3.6.0" "python3.5-config"
  stub pyenv-version-name "echo venv"

  run_hook python3.5-config

  assert_success ""
  unstub pyenv-version-name
}

@test "keep python-config already found" {
  create_m_venv
  create_executable "venv" "python3.5-config"
  create_executable "3.5.1" "python3.5-config"

  run_hook python3.5-config "${PYENV_ROOT}/versions/venv/bin/python3.5-config"

  assert_success "${PYENV_ROOT}/versions/venv/bin/python3.5-config"
}

@test "ignore commands other than python-config" {
  create_m_venv
  create_executable "3.5.1" "pycodestyle"

  run_hook pycodestyle

  assert_success ""
}
