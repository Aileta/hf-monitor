#!/bin/bash
# Fit: копия данных с телефона -> репозиторий hf-monitor (gym/backup/fit-backup.json).
# Вручную: двойной клик. Автоматически: запускается агентом launchd с флагом --auto (см. install-auto.command).
set -e
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin:/opt/homebrew/bin:$PATH"
AUTO=0; [ "${1:-}" = "--auto" ] && AUTO=1
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$REPO/gym/backup/fit-backup.json"
ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
cd "$REPO"

say(){ echo "$1"; }
notify(){ [ "$AUTO" = 1 ] && command -v osascript >/dev/null && osascript -e "display notification \"$1\" with title \"Fit\"" >/dev/null 2>&1 || true; }
pause(){ [ "$AUTO" = 1 ] && return 0; echo; read -n 1 -s -r -p "Нажми любую клавишу, чтобы закрыть окно..."; echo; }
fail(){ echo; echo "✗ $1"; notify "Копия не отправлена: $1"; pause; exit 1; }

find_newest(){
  local newest="" f
  while IFS= read -r -d '' f; do
    if [ -z "$newest" ] || [ "$f" -nt "$newest" ]; then newest="$f"; fi
  done < <(find "$ICLOUD" "$HOME/Downloads" -maxdepth 3 -name 'fit-backup-*.json' -print0 2>/dev/null)
  printf '%s' "$newest"
}

SRC="$(find_newest)"
if [ -z "$SRC" ]; then
  # файл мог ещё не скачаться из iCloud (в Finder он с облачком)
  PH="$(find "$ICLOUD" -maxdepth 3 -name '.fit-backup-*.json.icloud' 2>/dev/null | head -1)"
  [ -n "$PH" ] && command -v brctl >/dev/null && { say "Скачиваю из iCloud..."; brctl download "$PH" 2>/dev/null || true; sleep 8; SRC="$(find_newest)"; }
fi
if [ -z "$SRC" ]; then
  [ "$AUTO" = 1 ] && { echo "$(date '+%F %T') файла копии нет"; exit 0; }
  fail "Не нашёл файл fit-backup-....json в iCloud Drive или Загрузках. На телефоне: Fit → Сохранить → Сохранить в Файлы."
fi

# если файл не новее уже отправленной копии — в авто-режиме выходим тихо
if [ "$AUTO" = 1 ] && [ -f "$DEST" ] && cmp -s "$SRC" "$DEST"; then echo "$(date '+%F %T') без изменений"; exit 0; fi

say "Файл: $SRC"
if command -v python3 >/dev/null; then
  python3 - "$SRC" 2>/dev/null <<'PY' || fail "Файл не похож на копию Fit."
import json,sys
o=json.load(open(sys.argv[1],encoding="utf-8"))
assert o.get("app")=="fit" and isinstance(o["data"]["ex"],dict) and isinstance(o["data"]["log"],list)
print("Копия от", o.get("saved","?")[:10], "· записей:", len(o["data"]["log"]))
PY
fi

git pull --rebase -q || fail "git pull не прошёл"
cp "$SRC" "$DEST"
git add "$DEST"
if git diff --cached --quiet -- "$DEST"; then
  say "✓ В репозитории уже эта же копия, менять нечего."
else
  git commit -q -m "Fit: копия данных $(date +%Y-%m-%d)" -- "$DEST"
  git push -q || fail "git push не прошёл (нет входа в GitHub?)"
  say "✓ Копия отправлена в репозиторий: gym/backup/fit-backup.json"
  notify "Копия данных отправлена в GitHub"
fi
pause
