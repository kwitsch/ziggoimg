# ziggoimg

Cross-compilation image for Go applications on Linux. A build stage that starts from it compiles for the target platform of `docker build`, cgo code included: [Zig](https://ziglang.org) is the C and C++ compiler, so neither emulation nor a toolchain per platform is needed.

The image contains the current Go version on Alpine, Zig, and `build-base`, `coreutils`, `libcap` and `make`. It is available for `linux/amd64` build machines.

## Usage

```dockerfile
FROM --platform=$BUILDPLATFORM ghcr.io/kwitsch/ziggoimg AS build

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN --mount=type=cache,target=/root/.cache \
    CGO_ENABLED=1 go build -o /bin/app .

FROM scratch
COPY --from=build /bin/app /app
ENTRYPOINT ["/app"]
```

```bash
docker buildx build --platform linux/amd64,linux/arm64,linux/arm/v7,linux/arm/v6 .
```

`--platform=$BUILDPLATFORM` keeps the build stage on the build machine. The image sets `GOARCH` and `GOARM` of `go` for the target platform itself.

The cache mount keeps the build caches of Go and Zig. Without it, Zig compiles its C library anew in every build with cgo, which takes a minute or more per platform.

cgo is off by default. Without `CGO_ENABLED=1` the application is built by Go alone.

## Platforms for cgo

| Platform       | Zig target                                                                                              |
| -------------- | ------------------------------------------------------------------------------------------------------- |
| `linux/amd64`  | `x86_64-linux-musl`                                                                                     |
| `linux/386`    | `x86-linux-musl`                                                                                        |
| `linux/arm64`  | `aarch64-linux-musl`                                                                                    |
| `linux/arm/v7` | `arm-linux-musleabihf`                                                                                  |
| `linux/arm/v6` | `arm-linux-musleabihf` for the CPU `arm1176jzf_s` (Raspberry Pi 1 and Zero)                             |
| `linux/arm/v5` | `arm-linux-musleabi`; the C code needs a CPU with ARMv7, because Zig has no atomic operations for ARMv5 |

Binaries for these targets are static. They run on every distribution and in an empty image. For any other platform `zigcc` reports an error.

`ZIGTARGET` replaces the target, for example to link against glibc or for another platform:

```dockerfile
RUN CGO_ENABLED=1 ZIGTARGET=aarch64-linux-gnu go build -o /bin/app .
```

`go` does not notice a change of `ZIGTARGET`: use `go build -a` or an empty build cache after it.

## Settings of the image

| Variable      | Value    | Description                                                      |
| ------------- | -------- | ---------------------------------------------------------------- |
| `CC`          | `zigcc`  | C compiler, runs `zig cc` for the target platform                |
| `CXX`         | `zigcpp` | C++ compiler, runs `zig c++` for the target platform             |
| `CGO_ENABLED` | `0`      | set it to `1` to use cgo                                         |
| `GOOS`        | `linux`  |                                                                  |
| `ZIGTARGET`   |          | Zig target that `zigcc` and `zigcpp` use instead of their choice |

The working directory is `/go/src`. `zigcc` and `zigcpp` read `GOOS`, `GOARCH` and `GOARM`, which `go` passes to them. If something else calls them, for example `make`, set these variables or `ZIGTARGET`; otherwise they compile for `linux/amd64`.

## Tags

The image is published as `ghcr.io/kwitsch/ziggoimg` and `kwitsch/ziggoimg`.

| Tag                                   | Content                                                      |
| ------------------------------------- | ------------------------------------------------------------ |
| `latest`                              | latest release                                               |
| `<Zig version>`, for example `0.17.1` | latest release with this Zig version; also as `0.17` and `0` |
| `dev`                                 | latest state of the branch `development`                     |

The Go version is not part of the tag: every build of the image takes the current one.

## Development

```bash
npx bats test                                              # scripts, needs no Zig
docker build -t ziggoimg .
.github/scripts/image-test.sh ziggoimg                     # needs QEMU for the foreign platforms
```

[AGENTS.md](AGENTS.md) describes the structure and the rules of the repository.

## License

[The Unlicense](LICENSE)
