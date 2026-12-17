#!/bin/bash
# Launch CK3 with the modlist and most recent save, keeping it running for advanced testing.
# Then use computer_use (or manual console) to run scheme tests.

GAME_DIR="$HOME/Library/Application Support/Steam/steamapps/common/Crusader Kings III"
GAME_EXE="$GAME_DIR/binaries/ck3.app/Contents/MacOS/ck3"
CK3_DOCS="$HOME/Documents/Paradox Interactive/Crusader Kings III"
SAVE_DIR="$CK3_DOCS/save games"
CONTINUE_JSON="$CK3_DOCS/continue_game.json"
LAST_SAVE="$CK3_DOCS/last_save.ck3"
BACKUP_DIR="$CK3_DOCS/test_backups"

mkdir -p "$BACKUP_DIR"

echo "=== Launching CK3 for advanced testing ==="

# Back up continue_game.json
if [ -f "$CONTINUE_JSON" ]; then
    cp "$CONTINUE_JSON" "$BACKUP_DIR/continue_game.json.bak"
fi

# Point at the most recent save
LATEST=$(ls -t "$SAVE_DIR"/*.ck3 2>/dev/null | head -1)
if [ -n "$LATEST" ]; then
    cp "$LATEST" "$LAST_SAVE"
    cat > "$CONTINUE_JSON" <<EOF
{
	"title":	"$(basename "$LATEST" .ck3)",
	"desc":	"Advanced test save",
	"date":	"$(date '+%Y-%m-%d %H:%M:%S')",
	"rawGameVersion":	"1.21.1.1"
}
EOF
    echo "Using save: $(basename "$LATEST")"
else
    echo "WARNING: No saves found, will go to main menu"
    rm -f "$CONTINUE_JSON"
fi

# Kill existing CK3
pkill -f "binaries/ck3" 2>/dev/null
sleep 3

# Launch (keep running)
cd "$GAME_DIR"
"$GAME_EXE" -gdpr-compliant -debug_mode &
GAME_PID=$!
echo "CK3 launched (PID $GAME_PID) — keep this running for advanced tests"
echo "Use computer_use to open the console (~) and run scheme tests."
echo "When done, kill PID $GAME_PID or close the game."

wait $GAME_PID
