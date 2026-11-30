
#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

ROOT_DIR="$PWD"

export CI=true

python3 -m venv .venv
source .venv/bin/activate

python -m pip install \
    -r "Selenium Tests/requirements.txt"

mkdir -p reports

./node_modules/.bin/vite preview \
    --host 127.0.0.1 \
    --port 5173 \
    --strictPort \
    > vite-preview.log 2>&1 &

APP_PID=$!

cleanup() {
    kill "$APP_PID" 2>/dev/null || true
    wait "$APP_PID" 2>/dev/null || true
}

trap cleanup EXIT

READY=0

for i in $(seq 1 60); do

    if ! kill -0 "$APP_PID" 2>/dev/null; then
        cat vite-preview.log
        exit 1
    fi

    if curl -fsS \
        http://127.0.0.1:5173/ > /dev/null; then

        READY=1
        break
    fi

    sleep 1
done

if [ "$READY" -ne 1 ]; then
    cat vite-preview.log
    exit 1
fi

cd "$ROOT_DIR/Selenium Tests"

python -m pytest -v \
    --base-url http://127.0.0.1:5173 \
    --junitxml="$ROOT_DIR/reports/selenium-results.xml"
