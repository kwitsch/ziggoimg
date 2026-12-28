# Repository instructions

## Language

Keep this repository entirely in English: all text, code, identifiers, comments, log messages, documentation, commit messages, branch names, pull request titles and descriptions, issues, and review comments. This applies even when the conversation with the user is in another language.

## Project

A container image to cross-compile Go applications with cgo, published as `ghcr.io/kwitsch/ziggoimg` and `kwitsch/ziggoimg`. Other projects build with it. `README.md` describes its use.

| Path               | Content                                                                        |
| ------------------ | ------------------------------------------------------------------------------ |
| `Dockerfile`       | the image                                                                      |
| `zigcc`            | compiler wrapper in POSIX shell; selects the Zig target; also runs as `zigcpp` |
| `fetch-zig.sh`     | downloads Zig from a community mirror while the image is built                 |
| `test/*.bats`      | tests of both scripts, without Zig and without a network                       |
| `test/cgo/`        | Go program with C code that the image test cross-compiles                      |
| `.github/scripts/` | test of the image, used by CI                                                  |

## Commands

```bash
npx bats test
shellcheck zigcc fetch-zig.sh test/*.bats .github/scripts/*.sh
actionlint                                   # workflows
hadolint Dockerfile test/cgo/Dockerfile
(cd test/cgo && golangci-lint run)
docker build -t ziggoimg . && .github/scripts/image-test.sh ziggoimg
```

## Behavior to preserve

- The commands `zigcc` and `zigcpp`, the variables `CC`, `CXX`, `CGO_ENABLED`, `GOOS` and `ZIGTARGET`, the working directory, the `ONBUILD` triggers, the installed packages and the tags are the public interface. Do not change them without need, and name a change in the pull request.
- `zigcc` returns the exit code of Zig and writes nothing of its own to the output of a successful call. `go` runs the compiler to find out which flags it supports.
- Every platform of the table in `README.md` that Docker knows is compiled and run by the image test. Add a new platform to `zigcc`, both tests and the table in the same change.
- The version of Go and of the Alpine packages floats, so that a rebuild fixes vulnerabilities. Do not patch the Go installation or hide the Alpine version from scanners.

## New Zig version

1. Download `zig-x86_64-linux-<version>.tar.xz` and its `.minisig` from `https://ziglang.org/download/<version>/` and verify the signature with the public key on `https://ziglang.org/download/`.
2. Set `ZIG_VERSION` and `ZIG_SHA256` in the `Dockerfile`, and the examples in `README.md`.
3. Zig renames targets now and then. The image test shows it.

## Tests

- Write the test before the logic wherever possible. A bug fix starts with a regression test that fails without the fix.
- The logic of the scripts belongs in `test/*.bats`, whatever needs Zig, Go or the image in `image-test.sh`.
- Fix a linter finding instead of silencing it. An exception names the rule and gives the reason.

## CI and releases

- `ci.yml` runs on every pull request: linters, tests of the scripts, and the image test. It needs no secrets.
- `publish.yml` runs the same checks and then pushes to both registries. The other workflows call it: `build-dev.yml` with a push to `development` or by hand, `build-latest.yml` by hand, `scan-latest.yml` every night if the image `latest` has a known vulnerability of severity medium or higher.
- A push to `main` publishes nothing.
- Actions are pinned to a commit with the version as a comment; Dependabot updates them. The versions of Zig, `golangci-lint`, `actionlint`, `hadolint` and `bats` are raised by hand.

## Commits and pull requests

- Do not commit to `main`. Work on a branch and open a pull request.
- State in the description what was tried and what it showed.
- Do not add a `Co-authored-by:` trailer or a `Generated with` footer.
