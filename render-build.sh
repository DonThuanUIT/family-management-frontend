#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="${HOME}/flutter"
if [[ ! -x "${FLUTTER_DIR}/bin/flutter" ]]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter config --enable-web
flutter pub get
API_ORIGIN="${API_BASE_URL:?Render must provide the backend host}"
if [[ "${API_ORIGIN}" != http* ]]; then
  API_ORIGIN="https://${API_ORIGIN}"
fi
API_ORIGIN="${API_ORIGIN%/}"
flutter build web --release --dart-define="API_BASE_URL=${API_ORIGIN}/api/v1/"
