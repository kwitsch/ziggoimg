#!/usr/bin/env bash
# Checks an image and cross-compiles test/cgo with it for every platform: image-test.sh <image>
#
# Needs QEMU for the foreign platforms (docker/setup-qemu-action) and a builder that sees the local image.
set -euo pipefail

image=$1
cd "$(dirname "$0")/../.."

cleanup() {
  local rc=$?
  docker image rm -f cgo-test > /dev/null 2>&1 || true
  exit "$rc"
}
trap cleanup EXIT

fail() {
  echo "::error::$*"
  exit 1
}

echo "Tools and settings"
docker run --rm -i "$image" sh -eu << 'EOF'
go version
echo "zig $(zig version)"
for tool in zigcc zigcpp gcc g++ make setcap; do command -v "$tool"; done
[ "$PWD" = /go/src ]
[ "$CC $CXX $CGO_ENABLED $GOOS" = "zigcc zigcpp 0 linux" ]
EOF

echo "A compiler error is an error"
if docker run --rm -i "$image" sh -c 'cat > a.c && zigcc -c a.c' <<< 'int broken(void) { return undefined; }'; then
  fail "zigcc succeeded with broken code"
fi

echo "C++"
output=$(docker run --rm -i "$image" sh -c 'cat > a.cpp && zigcpp a.cpp -o a && ./a' << 'EOF'
#include <iostream>
int main() { std::cout << "hello from C++" << std::endl; }
EOF
)
[ "$output" = "hello from C++" ] || fail "zigcpp: got '$output'"

# check <platform> <GOARCH> [CPU for QEMU]: builds test/cgo and runs the result in an empty image
check() {
  local platform=$1 want="linux $2 4 42" got
  echo "cgo for $platform"
  docker build -q --builder default --platform "$platform" --build-arg "IMAGE=$image" -t cgo-test test/cgo > /dev/null
  got=$(docker run --rm --platform "$platform" ${3:+-e "QEMU_CPU=$3"} cgo-test) || fail "$platform: does not run"
  [ "$got" = "$want" ] || fail "$platform: got '$got', want '$want'"
}

check linux/amd64 amd64
check linux/386 386
check linux/arm64 arm64
check linux/arm/v7 arm
# The CPU makes sure that the C code has no instructions of ARMv7.
check linux/arm/v6 arm arm1176
check linux/arm/v5 arm
