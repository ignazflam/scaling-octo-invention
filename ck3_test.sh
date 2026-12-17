#!/bin/bash
# CK3 Mod Test Script — Improved
#
# Modes:
#   ./ck3_test.sh                    # Load most recent save (default)
#   ./ck3_test.sh --main-menu        # Main menu (no save), fast mod-loading check
#   ./ck3_test.sh 120                # Same, custom timeout
#   ./ck3_test.sh --save <name>      # Load a specific save (e.g. --save "autosave.ck3")
#   ./ck3_test.sh --save-last        # Load the most recent save
#
# What it does:
# 1. Backs up continue_game.json (so the game doesn't auto-load an old save with a different modlist)
# 2. In --save mode: points continue_game.json at the chosen save
# 3. Launches CK3 with -debug_mode
# 4. Waits for mod loading (error.log stabilizes or main menu reached)
# 5. Kills the game
# 6. Prints new error.log entries, filtered for corruption/mod errors
#
# Usage:
#   ./ck3_test.sh                    # Load most recent save (default), wait 120s
#   ./ck3_test.sh --main-menu        # Main menu (no save), fast mod-loading check
#   ./ck3_test.sh --save autosave    # Load autosave.ck3
#   ./ck3_test.sh --save-last        # Load most recent save
#
# Note: continue_game.json is backed up to test_backups/ and restored after the test
#       (unless you pass --keep-continue-off).

GAME_DIR="$HOME/Library/Application Support/Steam/steamapps/common/Crusader Kings III"
GAME_EXE="$GAME_DIR/binaries/ck3.app/Contents/MacOS/ck3"
CK3_DOCS="$HOME/Documents/Paradox Interactive/Crusader Kings III"
LOG_DIR="$CK3_DOCS/logs"
ERROR_LOG="$LOG_DIR/error.log"
SAVE_DIR="$CK3_DOCS/save games"
CONTINUE_JSON="$CK3_DOCS/continue_game.json"
LAST_SAVE="$CK3_DOCS/last_save.ck3"
BACKUP_DIR="$CK3_DOCS/test_backups"

# Parse args
# Positional: $1=TIMEOUT (default 120), $2=QUIET_PERIOD (default 10)
# Named: --save <name> | --save-last | --keep-continue-off | --timeout=N | --quiet=N
TIMEOUT=120
QUIET_PERIOD=10
SAVE_MODE="last"   # none (main menu) | last (most recent) | <filename>
KEEP_CONTINUE_OFF=false

# Handle positional args first (backward compatible)
if [ -n "$1" ]; then TIMEOUT="$1"; fi
if [ -n "$2" ]; then QUIET_PERIOD="$2"; fi

# Handle named args
for arg in "$@"; do
    case "$arg" in
        --save) SAVE_MODE="next" ;;
        --save-last) SAVE_MODE="last" ;;
        --keep-continue-off) KEEP_CONTINUE_OFF=true ;;
        --timeout=*) TIMEOUT="${arg#*=}" ;;
        --quiet=*) QUIET_PERIOD="${arg#*=}" ;;
        --save=*) SAVE_MODE="${arg#*=}" ;;
    esac
done

mkdir -p "$BACKUP_DIR"

echo "=========================================="
echo "CK3 Mod Test Script (improved)"
echo "=========================================="
echo "Mode:      $([ "$SAVE_MODE" = "none" ] && echo "main menu (no save)" || echo "save: $SAVE_MODE")"
echo "Timeout:   ${TIMEOUT}s"
echo "Quiet:     ${QUIET_PERIOD}s"
echo ""

# Step 1: Back up continue_game.json
if [ -f "$CONTINUE_JSON" ]; then
    cp "$CONTINUE_JSON" "$BACKUP_DIR/continue_game.json.bak"
    echo "Backed up continue_game.json -> $BACKUP_DIR/continue_game.json.bak"
fi

# Step 2: Set up the save (or remove auto-continue for main menu)
if [ "$SAVE_MODE" = "none" ]; then
    # Remove auto-continue so the game goes to main menu (fast, no old save)
    rm -f "$CONTINUE_JSON"
    echo "Removed continue_game.json (game will go to main menu)"
elif [ "$SAVE_MODE" = "last" ]; then
    # Find the most recent save
    LATEST=$(ls -t "$SAVE_DIR"/*.ck3 2>/dev/null | head -1)
    if [ -z "$LATEST" ]; then
        echo "ERROR: No saves found in $SAVE_DIR"
        exit 1
    fi
    cp "$LATEST" "$LAST_SAVE"
    # Write continue_game.json pointing to the latest save
    cat > "$CONTINUE_JSON" <<EOF
{
	"title":	"$(basename "$LATEST" .ck3)",
	"desc":	"Test save",
	"date":	"$(date '+%Y-%m-%d %H:%M:%S')",
	"rawGameVersion":	"1.21.1.1"
}
EOF
    echo "Pointed continue_game.json at most recent save: $(basename "$LATEST")"
else
    # Specific save filename
    SAVE_FILE="$SAVE_DIR/$SAVE_MODE"
    if [ ! -f "$SAVE_FILE" ]; then
        # Try with .ck3 extension
        SAVE_FILE="$SAVE_DIR/$SAVE_MODE.ck3"
    fi
    if [ ! -f "$SAVE_FILE" ]; then
        echo "ERROR: Save not found: $SAVE_MODE (looked in $SAVE_DIR)"
        ls "$SAVE_DIR"/*.ck3 2>/dev/null | head -20
        exit 1
    fi
    cp "$SAVE_FILE" "$LAST_SAVE"
    cat > "$CONTINUE_JSON" <<EOF
{
	"title":	"$(basename "$SAVE_FILE" .ck3)",
	"desc":	"Test save",
	"date":	"$(date '+%Y-%m-%d %H:%M:%S')",
	"rawGameVersion":	"1.21.1.1"
}
EOF
    echo "Pointed continue_game.json at save: $(basename "$SAVE_FILE")"
fi

# Step 3: Kill existing CK3
echo ""
echo "=== Killing existing CK3 ==="
EXISTING_PIDS=$(pgrep -f "binaries/ck3" 2>/dev/null)
if [ -n "$EXISTING_PIDS" ]; then
    for PID in $EXISTING_PIDS; do kill "$PID" 2>/dev/null; done
    sleep 3
fi

# Step 4: Launch the game
echo ""
echo "=== Launching CK3 with -debug_mode ==="
cd "$GAME_DIR"
"$GAME_EXE" -gdpr-compliant -debug_mode &
GAME_PID=$!
echo "  Game PID: $GAME_PID"

# Step 5: Wait for loading (error.log grows then stabilizes)
echo ""
echo "=== Waiting for mod loading (timeout: ${TIMEOUT}s, quiet: ${QUIET_PERIOD}s) ==="
ELAPSED=0
LAST_SIZE=0
QUIET_COUNT=0
LOG_STARTED=false
STABLE_AT=0

while [ $ELAPSED -lt $TIMEOUT ]; do
    if ! kill -0 "$GAME_PID" 2>/dev/null; then
        echo "  Game process exited at ${ELAPSED}s"
        break
    fi

    CURRENT_SIZE=$(stat -f%z "$ERROR_LOG" 2>/dev/null || echo 0)

    if [ "$CURRENT_SIZE" -gt 0 ]; then
        LOG_STARTED=true
    fi

    if [ "$CURRENT_SIZE" -ne "$LAST_SIZE" ]; then
        if [ "$LOG_STARTED" = true ]; then
            echo "  ${ELAPSED}s: log growing ($CURRENT_SIZE bytes)"
        fi
        QUIET_COUNT=0
        LAST_SIZE=$CURRENT_SIZE
    else
        QUIET_COUNT=$((QUIET_COUNT + 1))
        # Stable when log hasn't grown for QUIET_PERIOD seconds AND we've seen growth
        if [ "$LOG_STARTED" = true ] && [ $QUIET_COUNT -ge $((QUIET_PERIOD / 2)) ]; then
            STABLE_AT=$ELAPSED
            echo "  ${ELAPSED}s: log stable at $CURRENT_SIZE bytes (main menu / load complete)"
            break
        fi
    fi

    sleep 2
    ELAPSED=$((ELAPSED + 2))
done

if [ $ELAPSED -ge $TIMEOUT ]; then
    echo "  Timeout reached at ${ELAPSED}s"
fi

# Step 6: Kill the game
echo ""
echo "=== Killing CK3 ==="
if kill -0 "$GAME_PID" 2>/dev/null; then
    kill "$GAME_PID" 2>/dev/null
    WAIT_COUNT=0
    while kill -0 "$GAME_PID" 2>/dev/null && [ $WAIT_COUNT -lt 10 ]; do
        sleep 1
        WAIT_COUNT=$((WAIT_COUNT + 1))
    done
    if kill -0 "$GAME_PID" 2>/dev/null; then
        kill -9 "$GAME_PID" 2>/dev/null
    fi
fi
sleep 2

# Step 7: Check the error log
echo ""
echo "=== Checking error.log ==="
if [ -f "$ERROR_LOG" ]; then
    # Count corruption/hypnosis/mod errors specifically
    CORR_ERRORS=$(grep -iE "corrpitch|corruption|hypnosis|pitch_scheme" "$ERROR_LOG" | grep -icE "error|orphan|not found|never set|never used" || echo 0)
    echo ""
    echo "=========================================="
    echo "CORRUPTION/HYPNOTISM ERRORS: $CORR_ERRORS"
    echo "=========================================="
    if [ "$CORR_ERRORS" -gt 0 ]; then
        echo "--- Corruption/hypnosis/mod errors (details) ---"
        grep -iE "corrpitch|corruption|hypnosis|pitch_scheme" "$ERROR_LOG" | grep -iE "error|orphan|not found|never set|never used" | tail -40
    else
        echo "  No corruption/hypnosis/mod errors detected. PASS"
    fi
    echo ""
    echo "--- Recent error.log (last 30 lines) ---"
    tail -30 "$ERROR_LOG"
else
    echo "  Error log not found"
    CORR_ERRORS=-1
fi

# Step 8: Restore continue_game.json (unless --keep-continue-off)
if [ "$KEEP_CONTINUE_OFF" = false ] && [ -f "$BACKUP_DIR/continue_game.json.bak" ]; then
    # Restore the original auto-continue
    # But if we tested a save, leave it pointing at that save? The user may want their original.
    # Default: restore original (main menu / their save)
    mv "$BACKUP_DIR/continue_game.json.bak" "$CONTINUE_JSON"
    echo ""
    echo "Restored continue_game.json (original auto-continue)"
fi

echo ""
echo "=========================================="
echo "Test complete"
echo "=========================================="
