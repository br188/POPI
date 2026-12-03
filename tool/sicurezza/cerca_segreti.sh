#!/usr/bin/env bash
# Cerca possibili segreti nei file tracciati e in tutta la cronologia Git di POPI.
#
# Stampa SOLO percorso e numero di riga (o commit e file): MAI il valore trovato.
# Ogni risultato va poi aperto a mano per capire se è un segreto vero o un
# valore finto dei test (es. password di prova sull'emulatore).
#
# Uso (dalla radice del repository):
#   bash tool/sicurezza/cerca_segreti.sh
# Esce con codice 1 se trova qualcosa, 0 se è tutto pulito.
#
# Non invia nulla all'esterno: usa solo git e grep in locale.

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# Espressioni mirate (POSIX estese). Aggiungerne qui, mai valori reali.
SCHEMI=(
  'AIza[0-9A-Za-z_-]{35}'                       # chiave API Google
  '-----BEGIN [A-Z ]*PRIVATE KEY'               # chiave privata PEM
  '"private_key(_id)?"[[:space:]]*:'            # service account Google
  'ghp_[0-9A-Za-z]{30,}|github_pat_[0-9A-Za-z_]{20,}' # token GitHub
  'sk-[A-Za-z0-9_-]{20,}'                       # chiavi "sk-" (vari servizi)
  'xox[baprs]-[0-9A-Za-z-]{10,}'                # token Slack
  'AKIA[0-9A-Z]{16}'                            # chiave AWS
  'ya29\.[0-9A-Za-z_-]{20,}'                    # token OAuth Google
  'https?://[^/[:space:]:@]+:[^/[:space:]@]+@'  # URL con utente:password
  '(storePassword|keyPassword)[[:space:]]*='    # firma Android
  'client_secret'                               # OAuth
  '(password|passwd|secret|token|api[_-]?key)[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"']{6,}'
)
SCHEMA=$(IFS='|'; echo "${SCHEMI[*]}")

# File che non devono MAI essere tracciati (nome).
FILE_VIETATI='(^|/)(\.env(\..*)?|key\.properties|local\.properties|google-services\.json|GoogleService-Info\.plist|settings\.local\.json|.*-adminsdk-.*\.json|service-?account.*\.json)$|\.(jks|keystore|p12|p8|pem|key|mobileprovision)$'

trovato=0

echo "== 1. File vietati tracciati oggi"
if git ls-files | grep -E "$FILE_VIETATI" | grep -v '\.esempio$'; then trovato=1; else echo "nessuno"; fi

echo "== 2. File vietati in tutta la cronologia"
if git log --all --name-only --pretty=format: | sort -u | grep -E "$FILE_VIETATI" | grep -v '\.esempio$'; then trovato=1; else echo "nessuno"; fi

echo "== 3. Schemi sospetti nei file tracciati (percorso:riga, valore omesso)"
if git grep -nIE -e "$SCHEMA" | cut -d: -f1,2; then trovato=1; else echo "nessuno"; fi

echo "== 4. Schemi sospetti nella cronologia (commit e file, valore omesso)"
risultati=$(git log -p --all -E -G"$SCHEMA" --pretty=format:'commit %h' \
  | grep -E '^commit |^\+\+\+ b/' | sed 's/^+++ b\//  /' || true)
if [[ -n "$risultati" ]]; then echo "$risultati"; trovato=1; else echo "nessuno"; fi

if git rev-parse --is-shallow-repository | grep -q true; then
  echo "ATTENZIONE: clone shallow, la cronologia è incompleta (git fetch --unshallow)."
fi

exit "$trovato"
