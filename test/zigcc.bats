#!/usr/bin/env bats
# Tests of the compiler wrapper with a stand-in for zig that prints its arguments.

setup() {
  mkdir "$BATS_TEST_TMPDIR/bin"
  cp "$BATS_TEST_DIRNAME/../zigcc" "$BATS_TEST_TMPDIR/bin/zigcc"
  ln -s zigcc "$BATS_TEST_TMPDIR/bin/zigcpp"
  cat > "$BATS_TEST_TMPDIR/bin/zig" << 'EOF'
#!/bin/sh
printf '<%s>' "$@"
exit "${ZIG_EXIT:-0}"
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/zig"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  unset GOOS GOARCH GOARM ZIGTARGET
}

# expect <expected output> <variables...>: runs zigcc with the variables
expect() {
  local want=$1
  shift
  run env "$@" zigcc -c a.c
  [ "$status" -eq 0 ]
  [ "$output" = "$want" ] || { echo "got $output, want $want"; return 1; }
}

@test "every platform has its target" {
  expect "<cc><-target><x86-linux-musl><-c><a.c>" GOARCH=386
  expect "<cc><-target><x86_64-linux-musl><-c><a.c>" GOARCH=amd64
  expect "<cc><-target><aarch64-linux-musl><-c><a.c>" GOARCH=arm64
}

@test "arm depends on GOARM" {
  expect "<cc><-target><arm-linux-musleabi><-c><a.c>" GOARCH=arm GOARM=5
  expect "<cc><-target><arm-linux-musleabihf><-mcpu=arm1176jzf_s><-c><a.c>" GOARCH=arm GOARM=6
  expect "<cc><-target><arm-linux-musleabihf><-mcpu=arm1176jzf_s><-c><a.c>" GOARCH=arm GOARM=6,hardfloat
  expect "<cc><-target><arm-linux-musleabihf><-c><a.c>" GOARCH=arm GOARM=7
  expect "<cc><-target><arm-linux-musleabihf><-c><a.c>" GOARCH=arm
}

@test "without GOOS and GOARCH the target is the platform of the image" {
  expect "<cc><-target><x86_64-linux-musl><-c><a.c>"
}

@test "ZIGTARGET replaces the target" {
  expect "<cc><-target><arm-linux-gnueabihf><-c><a.c>" GOARCH=arm GOARM=6 ZIGTARGET=arm-linux-gnueabihf
}

@test "zigcpp compiles C++" {
  GOARCH=amd64 run zigcpp -c a.cpp
  [ "$output" = "<c++><-target><x86_64-linux-musl><-c><a.cpp>" ]
  ZIGTARGET=x86_64-linux-gnu run zigcpp -c a.cpp
  [ "$output" = "<c++><-target><x86_64-linux-gnu><-c><a.cpp>" ]
}

@test "arguments are passed unchanged" {
  GOARCH=amd64 run zigcc "-DTEXT=a b" "" '*'
  [ "$output" = "<cc><-target><x86_64-linux-musl><-DTEXT=a b><><*>" ]
}

# go asks the compiler which flags it supports. With an exit code that is always 0 it used flags that zig does not know.
@test "the exit code of zig is passed on" {
  ZIG_EXIT=3 GOARCH=amd64 run zigcc -c a.c
  [ "$status" -eq 3 ]
  ZIG_EXIT=3 ZIGTARGET=x86_64-linux-gnu run zigcc -c a.c
  [ "$status" -eq 3 ]
}

@test "an unknown platform is an error" {
  GOARCH=s390x run zigcc -c a.c
  [ "$status" -eq 1 ]
  [ "$output" = "zigcc: no target for linux/s390x, set ZIGTARGET" ]
  GOOS=windows GOARCH=amd64 run zigcc -c a.c
  [ "$status" -eq 1 ]
}
