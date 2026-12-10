#!/usr/bin/env bash
# build.sh <caddy-tag> — stock Caddy + 2 legacy RSA-kex suites (ESP8266/BearSSL)
set -euo pipefail
TAG="${1:?usage: $0 v2.11.9}"
here="$(cd "$(dirname "$0")" && pwd)"
src="$(mktemp -d)"

git clone --quiet --depth 1 --branch "$TAG" https://github.com/caddyserver/caddy.git "$src"
cp "$here/legacy_ciphers.go" "$src/modules/caddytls/"
sed -i '/^func CipherSuiteID/,/^}/ s/^\treturn 0$/\treturn legacyCipherSuites[name]/' "$src/modules/caddytls/values.go"
grep -A8 '^func CipherSuiteID' "$src/modules/caddytls/values.go" | grep -q 'legacyCipherSuites\[name\]' ||
  {
    echo "patch did not apply to $TAG" >&2
    exit 1
  }

(cd "$src/cmd/caddy" && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 GOTOOLCHAIN=local \
  go build -trimpath -ldflags '-s -w' -o "$here/caddy" .)
