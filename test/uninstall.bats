#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
  mkdir -p "${PYENV_ROOT}/versions"
}

run_uninstall_hook() {
  local before_hooks=()
  before_uninstall() {
    before_hooks["${#before_hooks[@]}"]="$1"
  }
  source "${BATS_TEST_DIRNAME}/../etc/pyenv.d/uninstall/envs.bash"
  local hook
  for hook in "${before_hooks[@]}"; do
    eval "$hook"
  done
}

@test "uninstall regular version deletes its virtualenvs" {
  mkdir -p "${PYENV_ROOT}/versions/3.12.7/envs/venv1"
  mkdir -p "${PYENV_ROOT}/versions/3.12.7/envs/venv2"

  stub pyenv-virtualenv-delete \
    "3.12.7/envs/venv1 : echo deleted venv1" \
    "3.12.7/envs/venv2 : echo deleted venv2"

  FORCE= DEFINITION="3.12.7" VERSION_NAME="3.12.7" PREFIX="${PYENV_ROOT}/versions/3.12.7" \
    run run_uninstall_hook

  assert_success
  assert_output <<OUT
deleted venv1
deleted venv2
OUT

  unstub pyenv-virtualenv-delete
}

@test "uninstall symlinked version deletes its virtualenvs" {
  mkdir -p "${PYENV_ROOT}/binaries/3.14.7-linux/envs/venv1"
  mkdir -p "${PYENV_ROOT}/binaries/3.14.7-linux/envs/venv2"
  ln -s "${PYENV_ROOT}/binaries/3.14.7-linux" "${PYENV_ROOT}/versions/3.14.7"

  stub pyenv-virtualenv-delete \
    "-f 3.14.7/envs/venv1 : echo deleted venv1" \
    "-f 3.14.7/envs/venv2 : echo deleted venv2"

  FORCE=true DEFINITION="3.14.7" VERSION_NAME="3.14.7" PREFIX="${PYENV_ROOT}/versions/3.14.7" \
    run run_uninstall_hook

  assert_success
  assert_output <<OUT
deleted venv1
deleted venv2
OUT

  unstub pyenv-virtualenv-delete
}

@test "uninstall relatively symlinked version deletes its virtualenvs" {
  mkdir -p "${PYENV_ROOT}/binaries/3.14.7-linux/envs/venv1"
  ln -s "../binaries/3.14.7-linux" "${PYENV_ROOT}/versions/3.14.7"

  stub pyenv-virtualenv-delete \
    "-f 3.14.7/envs/venv1 : echo deleted venv1"

  FORCE=true DEFINITION="3.14.7" VERSION_NAME="3.14.7" PREFIX="${PYENV_ROOT}/versions/3.14.7" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted venv1"

  unstub pyenv-virtualenv-delete
}

@test "uninstall symlinked version whose target path contains /envs/ deletes its virtualenvs" {
  mkdir -p "${TMP}/external/envs/python314/envs/venv1"
  ln -s "${TMP}/external/envs/python314" "${PYENV_ROOT}/versions/3.14.7"

  stub pyenv-virtualenv-delete \
    "3.14.7/envs/venv1 : echo deleted venv1"

  DEFINITION="3.14.7" VERSION_NAME="3.14.7" PREFIX="${PYENV_ROOT}/versions/3.14.7" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted venv1"

  unstub pyenv-virtualenv-delete
}

@test "uninstall virtualenv by long name" {
  stub pyenv-virtualenv-delete \
    "-f 3.12.7/envs/venv1 : echo deleted long"

  FORCE=true DEFINITION="3.12.7/envs/venv1" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted long"

  unstub pyenv-virtualenv-delete
}

@test "uninstall virtualenv by short name absolute symlink" {
  mkdir -p "${PYENV_ROOT}/versions/3.12.7/envs/venv1"
  ln -s "${PYENV_ROOT}/versions/3.12.7/envs/venv1" "${PYENV_ROOT}/versions/venv1"

  stub pyenv-virtualenv-delete \
    "3.12.7/envs/venv1 : echo deleted short"

  DEFINITION="venv1" VERSION_NAME="venv1" PREFIX="${PYENV_ROOT}/versions/venv1" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted short"

  unstub pyenv-virtualenv-delete
}

@test "uninstall virtualenv by short name relative symlink" {
  mkdir -p "${PYENV_ROOT}/versions/3.12.7/envs/venv1"
  ln -s "3.12.7/envs/venv1" "${PYENV_ROOT}/versions/venv1"

  stub pyenv-virtualenv-delete \
    "3.12.7/envs/venv1 : echo deleted relative"

  DEFINITION="venv1" VERSION_NAME="venv1" PREFIX="${PYENV_ROOT}/versions/venv1" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted relative"

  unstub pyenv-virtualenv-delete
}

@test "uninstall relatively symlinked version whose target path contains /envs/ deletes its virtualenvs" {
  mkdir -p "${TMP}/external/envs/python314/envs/venv1"
  ln -s "../../external/envs/python314" "${PYENV_ROOT}/versions/3.14.7"

  stub pyenv-virtualenv-delete \
    "3.14.7/envs/venv1 : echo deleted venv1"

  FORCE= DEFINITION="3.14.7" VERSION_NAME="3.14.7" PREFIX="${PYENV_ROOT}/versions/3.14.7" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted venv1"

  unstub pyenv-virtualenv-delete
}

@test "uninstall virtualenv by short name parent-relative symlink" {
  mkdir -p "${PYENV_ROOT}/versions/3.12.7/envs/venv1"
  ln -s "../versions/3.12.7/envs/venv1" "${PYENV_ROOT}/versions/venv1"

  stub pyenv-virtualenv-delete \
    "3.12.7/envs/venv1 : echo deleted parent-relative"

  FORCE= DEFINITION="venv1" VERSION_NAME="venv1" PREFIX="${PYENV_ROOT}/versions/venv1" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted parent-relative"

  unstub pyenv-virtualenv-delete
}

@test "uninstall version given as definition path uses VERSION_NAME for its virtualenvs" {
  mkdir -p "${PYENV_ROOT}/versions/3.12.7/envs/venv1"

  stub pyenv-virtualenv-delete \
    "3.12.7/envs/venv1 : echo deleted path"

  DEFINITION="/tmp/custom-defs/3.12.7" VERSION_NAME="3.12.7" PREFIX="${PYENV_ROOT}/versions/3.12.7" \
    run run_uninstall_hook

  assert_success
  assert_output "deleted path"

  unstub pyenv-virtualenv-delete
}

@test "uninstall hook preserves caller nullglob option under set -e" {
  mkdir -p "${PYENV_ROOT}/versions/3.12.7"

  run "$BASH" -e -c '
    export PYENV_ROOT="'"${PYENV_ROOT}"'"
    before_hooks=()
    before_uninstall() { before_hooks["${#before_hooks[@]}"]="$1"; }
    source "'"${BATS_TEST_DIRNAME}/../etc/pyenv.d/uninstall/envs.bash"'"
    shopt -s nullglob
    DEFINITION="3.12.7" VERSION_NAME="3.12.7" PREFIX="'"${PYENV_ROOT}/versions/3.12.7"'"
    for hook in "${before_hooks[@]}"; do eval "$hook"; done
    shopt -q nullglob && echo preserved-on
  '

  assert_success
  assert_output "preserved-on"

  run "$BASH" -e -c '
    export PYENV_ROOT="'"${PYENV_ROOT}"'"
    before_hooks=()
    before_uninstall() { before_hooks["${#before_hooks[@]}"]="$1"; }
    source "'"${BATS_TEST_DIRNAME}/../etc/pyenv.d/uninstall/envs.bash"'"
    shopt -u nullglob
    DEFINITION="3.12.7" VERSION_NAME="3.12.7" PREFIX="'"${PYENV_ROOT}/versions/3.12.7"'"
    for hook in "${before_hooks[@]}"; do eval "$hook"; done
    ! shopt -q nullglob && echo preserved-off
  '

  assert_success
  assert_output "preserved-off"
}
