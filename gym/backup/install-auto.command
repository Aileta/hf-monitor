#!/bin/bash
# Включает автоотправку копии Fit на этом Mac: агент launchd раз в 30 минут (и при появлении файла в iCloud Drive)
# запускает backup.command --auto. Отключить: install-auto.command --remove
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
LABEL="ee.atlanta.fit-backup"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/fit-backup.log"
UID_="$(id -u)"
launchctl bootout "gui/$UID_/$LABEL" 2>/dev/null || true
if [ "${1:-}" = "--remove" ]; then rm -f "$PLIST"; echo "✓ Автоотправка выключена."; exit 0; fi
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$HERE/backup.command</string><string>--auto</string></array>
  <key>RunAtLoad</key><true/>
  <key>StartInterval</key><integer>1800</integer>
  <key>WatchPaths</key><array><string>$HOME/Library/Mobile Documents/com~apple~CloudDocs</string></array>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict></plist>
PL
launchctl bootstrap "gui/$UID_" "$PLIST"
echo "✓ Автоотправка включена. Лог: $LOG"
echo "Пробный запуск сейчас..."; launchctl kickstart "gui/$UID_/$LABEL" || true; sleep 5; tail -5 "$LOG" 2>/dev/null || true
echo
echo "Если в логе «Operation not permitted» или файл не находится: Системные настройки → Конфиденциальность и безопасность →"
echo "Полный доступ к диску → «+» → нажать ⌘⇧G, ввести /bin/bash → добавить и включить. Потом запусти этот файл ещё раз."
read -n 1 -s -r -p "Нажми любую клавишу, чтобы закрыть окно..."; echo
