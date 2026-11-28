#!/usr/bin/env bash
# RxScan: Google Cloud setup helper.
#
# Run it in Google Cloud Shell (gcloud is already signed in there) by pasting the
# command from RxScan → Google setup. It:
#   1. creates a Google Cloud project (or uses one you name),
#   2. turns on the Google Sheets, Drive and Picker APIs,
#   3. creates an API key restricted to the Picker API and your RxScan address,
#   4. sends the API key and project number back to RxScan (or prints a setup code to paste).
# Safe to run again: it reuses the project and key it made before.
#
# Google offers no API for the consent screen or the sign-in client, so those stay manual;
# the script prints a direct link to each of those pages for your project.
set -euo pipefail

RXSCAN_URL="${RXSCAN_URL:-__RXSCAN_URL__}"
SETUP_TOKEN="${SETUP_TOKEN:-__SETUP_TOKEN__}"
KEY_ID="rxscan-picker"
APIS=(sheets.googleapis.com drive.googleapis.com picker.googleapis.com apikeys.googleapis.com)

bold() { printf '\033[1m%s\033[0m\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
info() { printf '  %s\n' "$*"; }
die()  { printf '\n\033[31m✗ %s\033[0m\n' "$*" >&2; exit 1; }
ask()  { local a=""; { read -r -p "$1" a </dev/tty; } 2>/dev/null || true; printf '%s' "$a"; }

command -v gcloud >/dev/null || die "gcloud isn't installed. Open Google Cloud Shell (https://shell.cloud.google.com) and paste the command there."
ACCOUNT="$(gcloud config get-value account 2>/dev/null || true)"
[ -n "$ACCOUNT" ] || die "gcloud isn't signed in. Run: gcloud auth login"
case "$RXSCAN_URL" in __*|"") die "This script is missing your RxScan address. Copy the command from RxScan → Google setup again.";; esac
ORIGIN="${RXSCAN_URL%/}"
HOST="${ORIGIN#*://}"; HOST="${HOST%%/*}"; HOST="${HOST%%:*}"
# Google wants the main domain (example.com, not rxscan.example.com); handle endings like .co.uk
IFS=. read -r -a LBL <<<"$HOST"; N=${#LBL[@]}
if [[ "$HOST" =~ ^[0-9.]+$ ]] || [ "$N" -lt 2 ]; then DOMAIN="$HOST"
elif [ "$N" -ge 3 ] && [[ "${LBL[N-2]}" =~ ^(co|com|org|net|ac|gov|edu)$ ]]; then DOMAIN="${LBL[N-3]}.${LBL[N-2]}.${LBL[N-1]}"
else DOMAIN="${LBL[N-2]}.${LBL[N-1]}"; fi

bold "RxScan Google setup"
info "Signed in to Google Cloud as $ACCOUNT"
info "RxScan address: $ORIGIN"
echo

# ---- 1. project -------------------------------------------------------------------
PROJECT_ID="${PROJECT_ID:-}"
if [ -z "$PROJECT_ID" ]; then
  PROJECT_ID="$(ask "Use an existing project? Type its ID, or press Enter to create a new one: ")"
fi
if [ -n "$PROJECT_ID" ]; then
  gcloud projects describe "$PROJECT_ID" --format='value(projectId)' >/dev/null 2>&1 \
    || die "Can't open project '$PROJECT_ID'. Check the ID (not the name) and that $ACCOUNT can manage it."
  ok "Using project $PROJECT_ID"
else
  PROJECT_ID="$(printf 'rxscan-%06x' $(( ((RANDOM << 15) | RANDOM) & 0xffffff )))"
  info "Creating project $PROJECT_ID…"
  gcloud projects create "$PROJECT_ID" --name="RxScan" --quiet >/dev/null \
    || die "Couldn't create a project. You may have reached your project limit; rerun and type an existing project ID instead."
  ok "Created project $PROJECT_ID"
fi
PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"
[ -n "$PROJECT_NUMBER" ] || die "Couldn't read the project number."
ok "Project number $PROJECT_NUMBER"

# ---- 2. APIs ------------------------------------------------------------------------
info "Turning on Google Sheets, Drive and Picker (this can take a minute)…"
gcloud services enable "${APIS[@]}" --project="$PROJECT_ID" --quiet >/dev/null \
  || die "Couldn't turn on the APIs. Open https://console.cloud.google.com/apis/library?project=$PROJECT_ID and enable Sheets, Drive and Picker."
ok "APIs on: Sheets, Drive, Picker"

# ---- 3. API key (for the Google file picker) ------------------------------------------
if gcloud services api-keys describe "$KEY_ID" --project="$PROJECT_ID" --format='value(name)' >/dev/null 2>&1; then
  gcloud services api-keys update "$KEY_ID" --project="$PROJECT_ID" \
    --api-target=service=picker.googleapis.com --allowed-referrers="$ORIGIN/*" --quiet >/dev/null 2>&1 || true
  ok "Reusing API key $KEY_ID (restrictions refreshed)"
else
  gcloud services api-keys create --key-id="$KEY_ID" --display-name="RxScan file picker" --project="$PROJECT_ID" \
    --api-target=service=picker.googleapis.com --allowed-referrers="$ORIGIN/*" --quiet >/dev/null \
    || die "Couldn't create the API key."
  ok "Created API key $KEY_ID (only works for the Picker, only from $ORIGIN)"
fi
API_KEY="$(gcloud services api-keys get-key-string "$KEY_ID" --project="$PROJECT_ID" --format='value(keyString)')"
[ -n "$API_KEY" ] || die "Couldn't read the API key."

# ---- 4. hand the values to RxScan ----------------------------------------------------
PAYLOAD="$(printf '{"token":"%s","project_id":"%s","project_number":"%s","api_key":"%s"}' \
  "$SETUP_TOKEN" "$PROJECT_ID" "$PROJECT_NUMBER" "$API_KEY")"
echo
if curl -fsS --max-time 20 -X POST "$ORIGIN/setup/google" -H 'Content-Type: application/json' -d "$PAYLOAD" >/dev/null 2>&1; then
  ok "Sent the API key and project number to RxScan. Its Google setup page updates by itself."
else
  info "Couldn't reach RxScan from Cloud Shell (it may be behind a login or on your home network)."
  info "Paste this setup code into RxScan → Google setup → 'Paste setup code':"
  echo
  printf '    rxscan-setup:%s\n' "$(printf '%s' "$PAYLOAD" | base64 | tr -d '\n')"
fi

# ---- 5. what's left (Google has no API for these) -------------------------------------
C="https://console.cloud.google.com/auth"
echo
bold "Four short pages left in Google Cloud (links open on project $PROJECT_ID):"
info "1. Branding    $C/branding?project=$PROJECT_ID"
info "   App name: RxScan · Support email: $ACCOUNT · Authorized domain: $DOMAIN"
info "2. Audience    $C/audience?project=$PROJECT_ID"
info "   User type External, then press 'Publish app' (otherwise sign-ins expire every 7 days)"
info "3. Data access $C/scopes?project=$PROJECT_ID"
info "   Add scope: https://www.googleapis.com/auth/drive.file"
info "4. Client      $C/clients/create?project=$PROJECT_ID"
info "   Web application · JavaScript origin: $ORIGIN"
info "   Redirect URI: $ORIGIN/auth/google/callback"
echo
info "Then paste the client ID and client secret into RxScan → Google setup. RxScan shows these same links."
