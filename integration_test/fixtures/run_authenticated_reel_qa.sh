#!/usr/bin/env bash
set -euo pipefail

app_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fixtures="$app_root/integration_test/fixtures"
api_root="$(cd "${1:?API backend checkout required}" && pwd)"
work="$(mktemp -d)"
python="${QA_PYTHON:-python3}"
mode="${2:-host}"
[[ "$mode" == host || "$mode" == android ]]
declare -a children=()
cleanup() {
  local status=$?
  if (( status != 0 )); then
    tail -60 "$work/firebase.log" "$work/api.log" 2>/dev/null || true
  fi
  for child in "${children[@]}"; do kill "$child" 2>/dev/null || true; done
}
trap cleanup EXIT
wait_for() {
  local uri="$1"
  for _ in $(seq 1 75); do
    if curl -fsS --noproxy '*' "$uri" >/dev/null 2>&1; then return; fi
    sleep 1
  done
  printf 'Isolated service did not start: %s\n' "$uri" >&2
  return 1
}

ffmpeg -v error -f lavfi -i color=c=navy:s=160x288:r=24 -t 2 -c:v libx264 \
  -pix_fmt yuv420p -movflags +faststart -y "$work/fixture.mp4"
(
  cd "$work"
  exec npx --yes firebase-tools@14.22.0 emulators:start --only auth,firestore \
    --project demo-alvenook-smoke --config "$fixtures/alvenook_firebase.json"
) > "$work/firebase.log" 2>&1 &
children+=("$!")
wait_for 'http://127.0.0.1:4400/emulators'
wait_for 'http://127.0.0.1:9099/emulator/v1/projects/demo-alvenook-smoke/config'
(
  cd "$api_root"
  exec env -i PATH="$PATH" HOME="$HOME" PYTHONPATH="$fixtures:$api_root" \
    FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 \
    GCLOUD_PROJECT=demo-alvenook-smoke ENABLE_PRODUCT_SYNC_WORKER=false \
    REQUIRE_COMMUNITY_ACCEPTANCE_ON_UPLOAD=true \
    OFERTIX_ADMIN_EMAILS=owner@qa.invalid STRICT_ROUTE_IMPORTS=true \
    ALVENOOK_QA_MEDIA="$work/media" "$python" -m uvicorn alvenook_qa_api:app \
    --host 127.0.0.1 --port 8765
) > "$work/api.log" 2>&1 &
children+=("$!")
wait_for 'http://127.0.0.1:8765/health/ready'
NO_PROXY=localhost,127.0.0.1 "$python" "$fixtures/alvenook_qa_backend_smoke.py" "$work/fixture.mp4"
if [[ "$mode" == android ]]; then
  cd "$app_root"
  flutter test integration_test/release_android_authenticated_test.dart -d emulator-5554 --no-pub \
    --dart-define=API_URL=http://10.0.2.2:8765 \
    --dart-define="QA_REEL_MP4=$(base64 -w0 "$work/fixture.mp4")"
fi
