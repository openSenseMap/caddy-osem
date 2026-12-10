# caddy-osem

Stock [Caddy](https://github.com/caddyserver/caddy) plus two legacy TLS 1.2 cipher suites, for the openSenseMap gateway (osem-gateway-01):

- `TLS_RSA_WITH_AES_128_CBC_SHA`
- `TLS_RSA_WITH_AES_256_CBC_SHA`

## Why

Legacy ESP8266 devices (e.g. sensor.community) use BearSSL with `setCiphersLessSecure()`, so they offer only RSA key-exchange suites. Current Go treats these suites as insecure, and Caddy rejects their names in `ciphers`. Stock Caddy cannot be configured to accept them, so this repo builds a patched binary.

## The patch

- `legacy_ciphers.go` is copied into `modules/caddytls/`. It is a name → ID map with only the two suites above.
- `build.sh` makes one `sed` edit: in `CipherSuiteID()`, `return 0` becomes `return legacyCipherSuites[name]`. If the edit doesn't apply, the build fails.

Nothing else changes. Caddy's defaults stay modern, and the legacy suites only take effect on sites that list them in `ciphers`.

## Builds

GitHub Actions (`.github/workflows/build.yml`) runs daily and can be started by hand:

1. It takes the latest Caddy release tag and the current stable Go version.
2. If no release `<caddy-tag>-<go-version>` exists yet, it runs `build.sh`, then `test.sh`, which checks that both suites are actually negotiated.
3. It publishes a release with `caddy` (linux/amd64, static) and `caddy.sha256`.

Watch this repo's **releases** to be told about new builds, and treat them as security updates.

Local build: `./build.sh v2.11.9 && ./test.sh` (needs Go, git and openssl).

## Deploying (manual)

The binary is installed alongside the apt `caddy` package with `dpkg-divert` and `update-alternatives`, so the systemd unit, user and paths still come from apt:

```sh
curl -fsSLO https://github.com/<org>/caddy-osem/releases/latest/download/caddy
curl -fsSLO https://github.com/<org>/caddy-osem/releases/latest/download/caddy.sha256
sha256sum -c caddy.sha256 && chmod 0755 caddy
sudo -u caddy -H ./caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile

# first install only
sudo dpkg-divert --divert /usr/bin/caddy.default --rename /usr/bin/caddy
sudo update-alternatives --install /usr/bin/caddy caddy /usr/bin/caddy.default 10
sudo update-alternatives --install /usr/bin/caddy caddy /usr/bin/caddy.custom 50

# updates: keep the previous build for rollback
[ -e /usr/bin/caddy.custom ] && sudo cp -p /usr/bin/caddy.custom /usr/bin/caddy.custom.prev
sudo install -m 0755 caddy /usr/bin/caddy.custom
sudo systemctl restart caddy
```

## Caveats

- **Rollback:** stock `caddy.default` won't load a Caddyfile that names the legacy suites. To go back, reinstall `caddy.custom.prev`, or remove the `tls` block before switching to `caddy.default`.
- **Updates:** unattended-upgrades now updates only `caddy.default`. Security fixes for Caddy and Go reach the gateway only through new builds from this repo.
- **Certificate chain:** an RSA leaf from Let's Encrypt chains to ISRG Root X1, not X2.
- **Retiring this repo:** once the ESP8266 boxes are updated to drop `setCiphersLessSecure()`, delete the `tls` block, switch back to `caddy.default`, and archive this repo.
