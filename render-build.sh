#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="${HOME}/flutter"
if [[ ! -x "${FLUTTER_DIR}/bin/flutter" ]]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter config --enable-web
flutter pub get
API_BASE="${API_BASE_URL:?Render must provide the backend host}"
if [[ "${API_BASE}" != http* ]]; then
  API_BASE="https://${API_BASE}"
fi
API_BASE="${API_BASE%/}"
if [[ "${API_BASE}" != */api/v1 ]]; then
  API_BASE="${API_BASE}/api/v1"
fi
flutter build web --release --dart-define="API_BASE_URL=${API_BASE}/"
