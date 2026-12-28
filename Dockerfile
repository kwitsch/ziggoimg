# syntax=docker/dockerfile:1

FROM golang:1-alpine AS zig

# Raise both together, see AGENTS.md. The tags of the image come from ZIG_VERSION.
ARG ZIG_VERSION=0.17.1
ARG ZIG_SHA256=3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a

WORKDIR /download
COPY fetch-zig.sh /
RUN /fetch-zig.sh "$ZIG_VERSION" "$ZIG_SHA256" && \
    mkdir /zig && \
    tar -xJf zig.tar.xz -C /zig --strip-components=1 && \
    rm -r /zig/doc /zig/lib/libc/include/*windows* /zig/lib/libc/include/*darwin*

# The version of Go floats on purpose: every build of the image takes the current one.
FROM golang:1-alpine

# hadolint ignore=DL3017,DL3018
RUN apk upgrade --no-cache && \
    apk add --no-cache build-base coreutils libcap make musl-dev

COPY --from=zig /zig /usr/local/bin/zig
COPY zigcc /go/bin/zigcc
RUN ln -s zigcc /go/bin/zigcpp

ENV PATH="/usr/local/bin/zig:${PATH}" \
    CC="zigcc" \
    CXX="zigcpp" \
    CGO_ENABLED=0 \
    GOOS="linux"

WORKDIR /go/src

# An image that is built from this one compiles for its target platform.
ONBUILD ARG TARGETARCH
ONBUILD RUN go env -w GOARCH=$TARGETARCH

ONBUILD ARG TARGETVARIANT
ONBUILD RUN go env -w GOARM=${TARGETVARIANT##*v}
