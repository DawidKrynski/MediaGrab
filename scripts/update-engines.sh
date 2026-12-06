#!/usr/bin/env bash
# Update the download engines (yt-dlp, yt-dlp-ejs, gallery-dl) in the Linux virtualenv.
# Websites change often and old engines then fail; this keeps them current.
# The tests run after the update; on failure the previous versions are restored.
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
python="$project_dir/.venv/bin/python"
packages=(yt-dlp yt-dlp-ejs gallery-dl curl-cffi)

if pgrep -f "^$python -m (yt_dlp|gallery_dl)( |\$)" >/dev/null; then
    # A download is using the engines right now; the next run updates them.
    echo "A download is in progress; engine update skipped."
    exit 0
fi

versions() {
    "$python" -m pip list --format=freeze 2>/dev/null \
        | grep -iE "^($(IFS='|'; echo "${packages[*]}"))==" || true
}

before="$(versions)"
"$python" -m pip install --quiet --disable-pip-version-check --upgrade \
    "yt-dlp[default,curl-cffi]" yt-dlp-ejs "gallery-dl<2"
after="$(versions)"

if [[ "$before" == "$after" ]]; then
    echo "Engines are current."
    exit 0
fi

if (cd "$project_dir" && QT_QPA_PLATFORM=offscreen "$python" -m pytest --integration -q -p no:cacheprovider >/dev/null 2>&1) \
    && "$python" -m pip check >/dev/null; then
    # One line, so the journal attributes it to the unit before the process exits.
    echo "Engines updated: $(comm -13 <(echo "$before") <(echo "$after") | paste -sd ' ')"
    exit 0
fi

echo "Tests failed after the engine update; restoring the previous versions." >&2
# shellcheck disable=SC2086
"$python" -m pip install --quiet --disable-pip-version-check $before
exit 1
