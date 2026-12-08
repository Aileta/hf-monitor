#!/bin/bash
# Fit: копия данных с телефона -> репозиторий hf-monitor (gym/backup/fit-backup.json).
# На телефоне: Fit -> «Сохранить» -> «Сохранить в Файлы» (iCloud Drive). Дома на Mac: двойной клик по этому файлу.
set -e
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$REPO/gym/backup/fit-backup.json"
cd "$REPO"

pause(){ echo; read -n 1 -s -r -p "Нажми любую клавишу, чтобы закрыть окно..."; echo; }
fail(){ echo; echo "✗ $1"; pause; exit 1; }

find_newest(){
  local newest="" f
  while IFS= read -r -d '' f; do
    if [ -z "$newest" ] || [ "$f" -nt "$newest" ]; then newest="$f"; fi
  done < <(find "$HOME/Library/Mobile Documents/com~apple~CloudDocs" "$HOME/Downloads" -maxdepth 3 -name 'fit-backup-*.json' -print0 2>/dev/null)
  printf '%s' "$newest"
}

SRC="$(find_newest)"
if [ -z "$SRC" ]; then
  # файл мог ещё не скачаться из iCloud (в Finder он с облачком)
  PH="$(find "$HOME/Library/Mobile Documents/com~apple~CloudDocs" -maxdepth 3 -name '.fit-backup-*.json.icloud' 2>/dev/null | head -1)"
  [ -n "$PH" ] && command -v brctl >/dev/null && { echo "Скачиваю из iCloud..."; brctl download "$PH" 2>/dev/null || true; sleep 8; SRC="$(find_newest)"; }
fi
[ -n "$SRC" ] || fail "Не нашёл файл fit-backup-....json в iCloud Drive или Загрузках. На телефоне: Fit → Сохранить → Сохранить в Файлы."

echo "Файл: $SRC"
if command -v python3 >/dev/null; then
  python3 - "$SRC" 2>/dev/null <<'PY' || fail "Файл не похож на копию Fit."
import json,sys
o=json.load(open(sys.argv[1],encoding="utf-8"))
assert o.get("app")=="fit" and isinstance(o["data"]["ex"],dict) and isinstance(o["data"]["log"],list)
print("Копия от", o.get("saved","?")[:10], "· записей:", len(o["data"]["log"]))
PY
fi

git pull --rebase -q || fail "git pull не прошёл. Открой Claude Code в папке репозитория и скажи, что не так."
cp "$SRC" "$DEST"
git add "$DEST"
if git diff --cached --quiet -- "$DEST"; then
  echo "✓ В репозитории уже эта же копия, менять нечего."
else
  git commit -q -m "Fit: копия данных $(date +%Y-%m-%d)" -- "$DEST"
  git push -q || fail "git push не прошёл (нет входа в GitHub?)."
  echo "✓ Копия отправлена в репозиторий: gym/backup/fit-backup.json"
fi
pause
