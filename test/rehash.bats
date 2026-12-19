#!/usr/bin/env bats

load test_helper

setup() {
  export PYENV_ROOT="${TMP}/pyenv root"
  versions="${PYENV_ROOT}/versions"
  mkdir -p "$versions"
}

run_rehash_hook() {
  make_shims() {
    echo "make_shims: $*"
  }
  source "$BATS_TEST_DIRNAME/../etc/pyenv.d/rehash/envs.bash"
}

@test "rehash skips environments already linked from versions" {
  mkdir -p "$versions/3.12/envs/project/bin"
  touch "$versions/3.12/envs/project/bin/tool"
  ln -s 3.12/envs/project "$versions/project"

  run run_rehash_hook
  assert_success ""
}

@test "rehash keeps unlinked environments and distinguishes same-named environments" {
  mkdir -p "$versions/3.11/envs/project/bin" "$versions/3.12/envs/project/bin" "$versions/3.12/envs/other/bin"
  touch "$versions/3.11/envs/project/bin/linked" "$versions/3.12/envs/project/bin/unlinked"
  touch "$versions/3.12/envs/project/bin/project-only"
  touch "$versions/3.12/envs/other/bin/extra" "$versions/3.12/envs/other/bin/unlinked"
  ln -s "$versions/3.11/envs/project" "$versions/project"

  run run_rehash_hook
  assert_success "make_shims: extra project-only unlinked"
}
