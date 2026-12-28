# syntax=docker/dockerfile:1

ARG IMAGE=ghcr.io/kwitsch/ziggoimg:latest
FROM --platform=$BUILDPLATFORM $IMAGE AS build

WORKDIR /go/src
COPY . .
RUN --mount=type=cache,target=/root/.cache \
    CGO_ENABLED=1 go build -o /out/cgo .

FROM scratch

COPY --from=build /out/cgo /cgo

ENTRYPOINT ["/cgo"]
