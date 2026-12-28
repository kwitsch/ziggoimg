#!/bin/sh
# Downloads Zig as zig.tar.xz into the working directory: fetch-zig.sh <version> <sha256>
#
# The Zig project asks automated downloads to use its community mirrors: ziglang.org has no guaranteed speed or uptime, so
# it is the last choice. The checksum makes it irrelevant who runs a mirror.
set -eu

version=$1
sha256=$2
archive=zig-x86_64-linux-$version.tar.xz

# fetch <seconds> <directory>
fetch() {
  echo "Trying $2"
  timeout "$1" wget -q -O zig.tar.xz "$2/$archive?source=docker-build" &&
    echo "$sha256  zig.tar.xz" | sha256sum -c -
}

for mirror in $(timeout 30 wget -q -O - https://ziglang.org/download/community-mirrors.txt | shuf); do
  if fetch 60 "$mirror"; then exit 0; fi
done
if fetch 900 "https://ziglang.org/download/$version"; then exit 0; fi

rm -f zig.tar.xz
echo "Zig $version with the checksum $sha256 is not available" >&2
exit 1
