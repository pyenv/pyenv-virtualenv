#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
}

@test "delete virtualenv" {
  mkdir -p "${PYENV_ROOT}/versions/venv27"

  stub pyenv-virtualenv-prefix "venv27 : true"
  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "venv27"

  assert_success

  unstub pyenv-virtualenv-prefix
  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/venv27" ]
}

@test "delete virtualenv by symlink" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.11/envs/venv27"
  ln -fs "${PYENV_ROOT}/versions/2.7.11/envs/venv27" "${PYENV_ROOT}/versions/venv27"

  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "venv27"

  assert_success

  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/2.7.11/envs/venv27" ]
  [ ! -L "${PYENV_ROOT}/versions/venv27" ]
}

@test "delete virtualenv with symlink" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.11/envs/venv27"
  ln -fs "${PYENV_ROOT}/versions/2.7.11/envs/venv27" "${PYENV_ROOT}/versions/venv27"

  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "2.7.11/envs/venv27"

  assert_success

  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/2.7.11/envs/venv27" ]
  [ ! -L "${PYENV_ROOT}/versions/venv27" ]
}

@test "not delete virtualenv with different symlink" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.8/envs/venv27"
  mkdir -p "${PYENV_ROOT}/versions/2.7.11/envs/venv27"
  ln -fs "${PYENV_ROOT}/versions/2.7.8/envs/venv27" "${PYENV_ROOT}/versions/venv27"

  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "2.7.11/envs/venv27"

  assert_success

  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/2.7.11/envs/venv27" ]
  [ -L "${PYENV_ROOT}/versions/venv27" ]
}

@test "not delete virtualenv with same name" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.11/envs/venv27"
  mkdir -p "${PYENV_ROOT}/versions/venv27"

  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "2.7.11/envs/venv27"

  assert_success

  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/2.7.11/envs/venv27" ]
  [ -d "${PYENV_ROOT}/versions/venv27" ]
}

@test "delete virtualenv runs hooks" {
  export HOOK_PATH="${TMP}/i has hooks"
  mkdir -p "$HOOK_PATH"
  cat > "${HOOK_PATH}/virtualenv-delete.bash" <<OUT
before_virtualenv_delete 'echo "before: \$VIRTUALENV_NAME \$VIRTUALENV_PATH exists=\$([ -d "\$VIRTUALENV_PATH" ] && echo yes || echo no)"'
after_virtualenv_delete 'echo "after: \$VIRTUALENV_NAME \$VIRTUALENV_PATH exists=\$([ -d "\$VIRTUALENV_PATH" ] && echo yes || echo no)"'
OUT
  mkdir -p "${PYENV_ROOT}/versions/venv27"

  stub pyenv-virtualenv-prefix "venv27 : true"
  stub pyenv-hooks "virtualenv-delete : echo '$HOOK_PATH'/virtualenv-delete.bash"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "venv27"

  assert_success
  assert_output <<OUT
before: venv27 ${PYENV_ROOT}/versions/venv27 exists=yes
after: venv27 ${PYENV_ROOT}/versions/venv27 exists=no
OUT

  unstub pyenv-virtualenv-prefix
  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/venv27" ]
}

@test "delete virtualenv does not run hooks when declined" {
  export HOOK_PATH="${TMP}/i has hooks"
  mkdir -p "$HOOK_PATH"
  cat > "${HOOK_PATH}/virtualenv-delete.bash" <<OUT
before_virtualenv_delete 'echo before'
after_virtualenv_delete 'echo after'
OUT
  mkdir -p "${PYENV_ROOT}/versions/venv27"

  stub pyenv-virtualenv-prefix "venv27 : true"
  stub pyenv-hooks "virtualenv-delete : echo '$HOOK_PATH'/virtualenv-delete.bash"

  run pyenv-virtualenv-delete "venv27" <<<"n"

  assert_failure
  [[ "$output" != *before* ]]
  [[ "$output" != *after* ]]

  unstub pyenv-virtualenv-prefix
  unstub pyenv-hooks

  [ -d "${PYENV_ROOT}/versions/venv27" ]
}

@test "delete virtualenv by full path" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.11/envs/venv27"
  ln -fs "${PYENV_ROOT}/versions/2.7.11/envs/venv27" "${PYENV_ROOT}/versions/venv27"

  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "${PYENV_ROOT}/versions/2.7.11/envs/venv27"

  assert_success

  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/2.7.11/envs/venv27" ]
  [ ! -L "${PYENV_ROOT}/versions/venv27" ]
}

@test "delete virtualenv by full path of symlink" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.11/envs/venv27"
  ln -fs "${PYENV_ROOT}/versions/2.7.11/envs/venv27" "${PYENV_ROOT}/versions/venv27"

  stub pyenv-hooks "virtualenv-delete : true"
  stub pyenv-rehash "true"

  run pyenv-virtualenv-delete -f "${PYENV_ROOT}/versions/venv27"

  assert_success

  unstub pyenv-hooks
  unstub pyenv-rehash

  [ ! -d "${PYENV_ROOT}/versions/2.7.11/envs/venv27" ]
  [ ! -L "${PYENV_ROOT}/versions/venv27" ]
}

@test "not delete virtualenv by full path that does not exist" {
  run pyenv-virtualenv-delete "${PYENV_ROOT}/versions/2.7.11/envs/venv27"

  assert_failure
  assert_output "pyenv-virtualenv: virtualenv \`${PYENV_ROOT}/versions/2.7.11/envs/venv27' not installed"
}

@test "not delete virtualenv by full path of symlink that does not exist" {
  stub pyenv-virtualenv-prefix "venv27 : false"

  run pyenv-virtualenv-delete "${PYENV_ROOT}/versions/venv27"

  assert_failure
  assert_output "pyenv-virtualenv: virtualenv \`${PYENV_ROOT}/versions/venv27' not installed"

  unstub pyenv-virtualenv-prefix
}

@test "not delete a directory outside versions via .." {
  mkdir -p "${PYENV_ROOT}/versions/3.8.0/envs/keepme"
  echo keep > "${PYENV_ROOT}/versions/3.8.0/envs/keepme/marker"
  mkdir -p "${PYENV_ROOT}/../outside-escape/envs/victim"
  echo victim > "${PYENV_ROOT}/../outside-escape/envs/victim/marker"

  # versions/3.8.0/envs/../../../.. is the parent of $PYENV_ROOT
  run pyenv-virtualenv-delete -f "3.8.0/envs/../../../../outside-escape/envs/victim"

  assert_failure
  assert_output "pyenv-virtualenv: \`3.8.0/envs/../../../../outside-escape/envs/victim' is not a virtualenv."

  [ -f "${PYENV_ROOT}/../outside-escape/envs/victim/marker" ]
  [ -f "${PYENV_ROOT}/versions/3.8.0/envs/keepme/marker" ]
}

@test "not delete base install files via envs/.." {
  mkdir -p "${PYENV_ROOT}/versions/3.8.0/bin"
  mkdir -p "${PYENV_ROOT}/versions/3.8.0/envs/keepme"
  echo py > "${PYENV_ROOT}/versions/3.8.0/bin/python"

  run pyenv-virtualenv-delete -f "3.8.0/envs/../bin"

  assert_failure
  assert_output "pyenv-virtualenv: \`3.8.0/envs/../bin' is not a virtualenv."

  [ -f "${PYENV_ROOT}/versions/3.8.0/bin/python" ]
  [ -d "${PYENV_ROOT}/versions/3.8.0/envs/keepme" ]
}

@test "not delete base install via full path with .." {
  mkdir -p "${PYENV_ROOT}/versions/3.8.0/bin"
  echo py > "${PYENV_ROOT}/versions/3.8.0/bin/python"

  run pyenv-virtualenv-delete -f "${PYENV_ROOT}/versions/3.8.0/envs/.."

  assert_failure
  assert_output "pyenv-virtualenv: \`${PYENV_ROOT}/versions/3.8.0/envs/..' is not a virtualenv."

  [ -f "${PYENV_ROOT}/versions/3.8.0/bin/python" ]
}

@test "not delete through a symlink that points outside versions" {
  mkdir -p "${TMP}/outside-link/envs/victim"
  echo victim > "${TMP}/outside-link/envs/victim/marker"
  mkdir -p "${PYENV_ROOT}/versions"
  ln -s "${TMP}/outside-link" "${PYENV_ROOT}/versions/evil-link"

  run pyenv-virtualenv-delete -f "evil-link/envs/victim"

  assert_failure
  assert_output "pyenv-virtualenv: \`evil-link/envs/victim' is not a virtualenv."

  [ -f "${TMP}/outside-link/envs/victim/marker" ]
}

@test "not delete version by full path that is not a virtualenv" {
  mkdir -p "${PYENV_ROOT}/versions/2.7.11"

  stub pyenv-virtualenv-prefix "2.7.11 : false"

  run pyenv-virtualenv-delete "${PYENV_ROOT}/versions/2.7.11"

  assert_failure
  assert_output "pyenv-virtualenv: \`${PYENV_ROOT}/versions/2.7.11' is not a virtualenv."

  unstub pyenv-virtualenv-prefix

  [ -d "${PYENV_ROOT}/versions/2.7.11" ]
}
