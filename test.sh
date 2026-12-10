#!/usr/bin/env bash
set -euo pipefail
cfg="$(mktemp)"
cat >"$cfg" <<'EOF'
{
	admin off
	skip_install_trust
	http_port 8080
	https_port 8443
}
localhost {
	tls internal {
		key_type rsa2048
		ciphers TLS_RSA_WITH_AES_128_CBC_SHA TLS_RSA_WITH_AES_256_CBC_SHA
	}
	respond "ok"
}
EOF
./caddy run --config "$cfg" --adapter caddyfile &
pid=$!
trap 'kill $pid' EXIT
sleep 5
for c in AES128-SHA AES256-SHA; do
  echo | openssl s_client -connect localhost:8443 -servername localhost -tls1_2 \
    -cipher "$c:@SECLEVEL=0" 2>/dev/null | grep -q "Cipher is $c" ||
    {
      echo "FAIL: $c not negotiated" >&2
      exit 1
    }
  echo "ok: $c"
done
