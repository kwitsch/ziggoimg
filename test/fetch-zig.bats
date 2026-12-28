#!/usr/bin/env bats
# Tests of the download of Zig with a stand-in for wget. SERVES is the server with the archive, FORGES one with a forged
# archive, all others fail. MIRRORS is the content of the list of mirrors.

setup() {
  mkdir "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/wget" << 'EOF'
#!/bin/sh
for url; do :; done
echo "$url" >> requests
case $url in
  */community-mirrors.txt) printf '%s\n' $MIRRORS ;;
  "${SERVES:-none}"/zig-x86_64-linux-1.2.3.tar.xz\?*) printf zig > zig.tar.xz ;;
  "${FORGES:-none}"/*) printf forged > zig.tar.xz ;;
  *) exit 1 ;;
esac
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/wget"
  cd "$BATS_TEST_TMPDIR" || return 1
}

# fetch <variables...>: runs the script with three mirrors, unless the variables say otherwise
fetch() {
  env PATH="$BATS_TEST_TMPDIR/bin:$PATH" MIRRORS="https://a.example https://b.example https://c.example/zig" "$@" \
    "$BATS_TEST_DIRNAME/../fetch-zig.sh" 1.2.3 "$(printf zig | sha256sum | cut -d ' ' -f 1)"
}

@test "takes the archive of the mirror that works, not a forged one" {
  # The order of the mirrors is random.
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    fetch SERVES=https://c.example/zig FORGES=https://a.example
    [ "$(cat zig.tar.xz)" = zig ]
  done
}

@test "asks ziglang.org only if no mirror works" {
  fetch SERVES=https://ziglang.org/download/1.2.3
  [ "$(cat zig.tar.xz)" = zig ]
  [ "$(grep -c example requests)" -eq 3 ]
  [[ "$(tail -n 1 requests)" == https://ziglang.org/* ]]
}

@test "works without the list of mirrors" {
  fetch MIRRORS= SERVES=https://ziglang.org/download/1.2.3
  [ "$(cat zig.tar.xz)" = zig ]
}

@test "fails and leaves no archive if every one is forged" {
  run fetch MIRRORS=https://a.example FORGES=https://a.example
  [ "$status" -eq 1 ]
  [ ! -e zig.tar.xz ]
}
