#!/bin/bash
# Make the store passphrase and the internal certs, once. Controller and scanner share them.
# NeuVector 5.6.2+ does not start without a passphrase; 5.4.2+ ships no internal certs.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
mkdir -p secrets/certs/internal
[ -s secrets/store_passphrase ] || { openssl rand -base64 48 >secrets/store_passphrase; echo "made secrets/store_passphrase"; }
d=secrets/certs/internal
[ -s "$d/ca.cert" ] && [ -s "$d/cert.key" ] && [ -s "$d/cert.pem" ] && exit 0
cat >"$d/ca.cfg" <<'CFG'
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no
[req_distinguished_name]
CN = Neuvector
[v3_req]
keyUsage = digitalSignature, keyEncipherment, dataEncipherment
extendedKeyUsage = serverAuth, clientAuth
subjectAltName = @alt_names
[alt_names]
DNS.1 = Neuvector
CFG
openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 \
  -keyout "$d/ca.key" -out "$d/ca.cert" -subj '/CN=NeuVector Local CA' 2>/dev/null
openssl req -newkey rsa:2048 -nodes -sha256 -keyout "$d/cert.key" -out "$d/cert.csr" \
  -config "$d/ca.cfg" 2>/dev/null
openssl x509 -req -sha256 -days 3650 -in "$d/cert.csr" -CA "$d/ca.cert" -CAkey "$d/ca.key" \
  -CAcreateserial -out "$d/cert.pem" -extfile "$d/ca.cfg" -extensions v3_req 2>/dev/null
rm -f "$d/cert.csr"
echo "made $d/{ca.cert,cert.key,cert.pem}"
