#!/usr/bin/env bash
# Prüft eine laufende Installation von außen: Einrichtung, Anmeldung, Firma, Pipeline-Token,
# SBOM-Upload und Abgleich gegen OSV. Nur für eine frische, leere Installation gedacht.
#
#   BASE=http://localhost:8080 test/smoke.sh
set -euo pipefail
BASE=${BASE:-http://localhost:8080}
jar=$(mktemp)
trap 'rm -f "$jar"' EXIT
fail() { echo "FEHLER: $*" >&2; exit 1; }
ok() { echo "ok  $*"; }

for _ in $(seq 1 60); do curl -fsS "$BASE/healthz" >/dev/null 2>&1 && break; sleep 2; done
curl -fsS "$BASE/healthz" | grep -q '"ok"' || fail "healthz"
ok "healthz"

curl -fsS "$BASE/" | grep -q '<app-root>' || fail "App wird nicht ausgeliefert"
ok "App"

curl -fsS -H 'Accept-Language: de' "$BASE/v1/auth/login" | grep -q 'Secupipe einrichten' || fail "Einrichtungsseite fehlt (Installation nicht leer?)"
ok "Einrichtungsseite"

pw="smoke-$(date +%s)-$RANDOM"
code=$(curl -sS -o /dev/null -w '%{http_code}' -c "$jar" -H "Origin: $BASE" \
  --data-urlencode mode=setup --data-urlencode name=Smoke --data-urlencode email=smoke@example.com \
  --data-urlencode "password=$pw" --data-urlencode return=/ "$BASE/v1/auth/login")
[ "$code" = 303 ] || fail "erstes Konto: $code"
ok "erstes Konto"

curl -fsS -b "$jar" "$BASE/v1/me" | grep -q smoke@example.com || fail "/me"
ok "angemeldet"

tenant=$(curl -fsS -b "$jar" -H "Origin: $BASE" -H 'Content-Type: application/json' \
  -d '{"name":"Smoke GmbH"}' "$BASE/v1/tenants" | sed -n 's/.*"id":"\([^"]*\)".*/\1/p')
[ -n "$tenant" ] || fail "Firma anlegen"
ok "Firma $tenant"

token=$(curl -fsS -b "$jar" -H "Origin: $BASE" -H "X-Tenant: $tenant" -H 'Content-Type: application/json' \
  -d '{"name":"Smoke"}' "$BASE/v1/ci-tokens" | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
[ -n "$token" ] || fail "Pipeline-Token"
ok "Pipeline-Token"

sbom='{"bomFormat":"CycloneDX","specVersion":"1.6","version":1,"metadata":{"component":{"type":"application","name":"smoke","version":"1.0.0"}},
"components":[{"type":"library","name":"lodash","version":"4.17.20","purl":"pkg:npm/lodash@4.17.20"}]}'
res=$(curl -sS -w '\n%{http_code}' -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
  --data-binary "$sbom" "$BASE/v1/ci/sboms?asset=smoke&version=1.0.0")
code=${res##*$'\n'}
body=${res%$'\n'*}
[ "${code:0:1}" = 2 ] || fail "SBOM-Upload: $code $body"
echo "$body" | grep -q '"komponenten":1' || fail "SBOM-Upload: $body"
ok "SBOM hochgeladen: $body"

gesamt=$(echo "$body" | sed -n 's/.*"gesamt":\([0-9]*\).*/\1/p')
[ "${gesamt:-0}" -ge 1 ] || fail "keine Befunde für lodash 4.17.20 (OSV nicht erreichbar?)"
ok "$gesamt Befunde"

code=$(curl -sS -o /dev/null -w '%{http_code}' -b "$jar" -H "Origin: $BASE" -X POST "$BASE/v1/auth/logout")
[ "$code" = 200 ] || fail "Abmelden: $code"
code=$(curl -sS -o /dev/null -w '%{http_code}' -b "$jar" "$BASE/v1/me")
[ "$code" = 401 ] || fail "nach Abmelden: $code"
ok "abgemeldet"
echo "Alles in Ordnung."
