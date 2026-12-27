#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv"
}

@test "display conda root" {
  setup_conda "anaconda-2.3.0"
  stub pyenv-version-name "echo anaconda-2.3.0"

  PYENV_VERSION="anaconda-2.3.0" run pyenv-virtualenv-prefix

  assert_success
  assert_output <<OUT
${PYENV_ROOT}/versions/anaconda-2.3.0
OUT

  unstub pyenv-version-name
  teardown_conda "anaconda-2.3.0"
}

@test "display conda env" {
  setup_conda "anaconda-2.3.0" "foo"
  stub pyenv-version-name "echo anaconda-2.3.0/envs/foo"

  PYENV_VERSION="anaconda-2.3.0/envs/foo" run pyenv-virtualenv-prefix

  assert_success
  assert_output <<OUT
${PYENV_ROOT}/versions/anaconda-2.3.0/envs/foo
OUT

  unstub pyenv-version-name
  teardown_conda "anaconda-2.3.0" "foo"
}

@test "display conda env without bin/activate" {
  setup_conda "anaconda-2.3.0"
  create_executable "anaconda-2.3.0/envs/foo" "python"
  mkdir -p "${PYENV_ROOT}/versions/anaconda-2.3.0/envs/foo/conda-meta"
  stub pyenv-version-name "echo anaconda-2.3.0/envs/foo"

  PYENV_VERSION="anaconda-2.3.0/envs/foo" run pyenv-virtualenv-prefix

  assert_success
  assert_output <<OUT
${PYENV_ROOT}/versions/anaconda-2.3.0
OUT

  unstub pyenv-version-name
  teardown_conda "anaconda-2.3.0"
}
