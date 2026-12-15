#!/bin/bash
# CK3 Mod Test Script
# Launches CK3 with -debug_mode, waits for it to load, then kills it.
# Checks error.log for corruption-related errors.
#
# Usage:
#   ./ck3_test.sh                    # Launch, wait 60s, kill, check log
#   ./ck3_test.sh 120                # Launch, wait 120s, kill, check log
#
# The script:
# 1. Records the current error.log size
# 2. Kills any existing CK3 process
# 3. Launches CK3 with -debug_mode
# 4. Waits for the error.log to be written, then waits for it to stop growing
# 5. Kills the game
# 6. Prints the new error.log entries

GAME_DIR="$HOME/Library/Application Support/Steam/steamapps/common/Crusader Kings III"
GAME_EXE="$GAME_DIR/binaries/ck3.app/Contents/MacOS/ck3"
LOG_DIR="$HOME/Documents/Paradox Interactive/Crusader Kings III/logs"
ERROR_LOG="$LOG_DIR/error.log"

# Timeout in seconds (default: 120)
TIMEOUT="${1:-120}"
# Quiet period: how long the error.log must stop growing before we consider loading done
QUIET_PERIOD="${2:-10}"

echo "=========================================="
echo "CK3 Mod Test Script"
echo "=========================================="
echo "Game:      $GAME_EXE"
echo "Error log: $ERROR_LOG"
echo "Timeout:   ${TIMEOUT}s"
echo "Quiet:     ${QUIET_PERIOD}s"
echo ""

# Step 1: Record the current error.log size
if [ -f "$ERROR_LOG" ]; then
    LOG_SIZE_BEFORE=$(stat -f%z "$ERROR_LOG" 2>/dev/null || echo 0)
    LOG_MTIME_BEFORE=$(stat -f%m "$ERROR_LOG" 2>/dev/null || echo 0)
else
    LOG_SIZE_BEFORE=0
    LOG_MTIME_BEFORE=0
fi
echo "Error log before: $LOG_SIZE_BEFORE bytes, mtime: $LOG_MTIME_BEFORE"
echo ""

# Step 2: Kill any existing CK3 process
echo "=== Step 2: Killing existing CK3 processes ==="
EXISTING_PIDS=$(pgrep -f "binaries/ck3" 2>/dev/null)
if [ -n "$EXISTING_PIDS" ]; then
    echo "  Found existing CK3 processes: $EXISTING_PIDS"
    for PID in $EXISTING_PIDS; do
        kill "$PID" 2>/dev/null
        echo "  Killed $PID"
    done
    sleep 3
else
    echo "  No existing CK3 processes"
fi
echo ""

# Step 3: Launch the game
echo "=== Step 3: Launching CK3 with -debug_mode ==="
cd "$GAME_DIR"
"$GAME_EXE" -gdpr-compliant -debug_mode &
GAME_PID=$!
echo "  Game PID: $GAME_PID"
echo ""

# Step 4: Wait for the game to load
echo "=== Step 4: Waiting for game to load (timeout: ${TIMEOUT}s, quiet: ${QUIET_PERIOD}s) ==="
ELAPSED=0
LAST_SIZE=$LOG_SIZE_BEFORE
QUIET_COUNT=0
LOG_STARTED=false

while [ $ELAPSED -lt $TIMEOUT ]; do
    # Check if the game process is still running
    if ! kill -0 "$GAME_PID" 2>/dev/null; then
        echo "  Game process exited at ${ELAPSED}s"
        break
    fi

    CURRENT_SIZE=$(stat -f%z "$ERROR_LOG" 2>/dev/null || echo 0)

    if [ "$CURRENT_SIZE" -gt 0 ]; then
        LOG_STARTED=true
    fi

    if [ "$CURRENT_SIZE" != "$LAST_SIZE" ]; then
        if [ "$LOG_STARTED" = true ]; then
            echo "  Error log growing at ${ELAPSED}s: $CURRENT_SIZE bytes (last: $LAST_SIZE)"
        fi
        QUIET_COUNT=0
        LAST_SIZE=$CURRENT_SIZE
    else
        QUIET_COUNT=$((QUIET_COUNT + 1))
        if [ "$LOG_STARTED" = true ] && [ $QUIET_COUNT -ge $((QUIET_PERIOD / 2)) ]; then
            echo "  Error log stopped growing at ${ELAPSED}s: $CURRENT_SIZE bytes (${QUIET_COUNT} quiet checks)"
            break
        fi
    fi

    sleep 2
    ELAPSED=$((ELAPSED + 2))
done

if [ $ELAPSED -ge $TIMEOUT ]; then
    echo "  Timeout reached at ${ELAPSED}s"
fi
echo ""

# Step 5: Kill the game
echo "=== Step 5: Killing CK3 ==="
if kill -0 "$GAME_PID" 2>/dev/null; then
    kill "$GAME_PID"
    echo "  Sent SIGTERM to $GAME_PID"

    # Wait for the game to exit
    WAIT_COUNT=0
    while kill -0 "$GAME_PID" 2>/dev/null && [ $WAIT_COUNT -lt 10 ]; do
        sleep 1
        WAIT_COUNT=$((WAIT_COUNT + 1))
    done

    if kill -0 "$GAME_PID" 2>/dev/null; then
        echo "  Game still running, sending SIGKILL"
        kill -9 "$GAME_PID" 2>/dev/null
    fi
    echo "  Game exited"
else
    echo "  Game already exited"
fi

# Give the game a moment to flush
sleep 2
echo ""

# Step 6: Check the error log
echo "=== Step 6: Checking error.log ==="
if [ -f "$ERROR_LOG" ]; then
    LOG_SIZE_AFTER=$(stat -f%z "$ERROR_LOG" 2>/dev/null || echo 0)
    LOG_MTIME_AFTER=$(stat -f%m "$ERROR_LOG" 2>/dev/null || echo 0)
    echo "  Error log after: $LOG_SIZE_AFTER bytes, mtime: $LOG_MTIME_AFTER"

    if [ "$LOG_MTIME_AFTER" != "$LOG_MTIME_BEFORE" ] || [ "$LOG_SIZE_AFTER" != "$LOG_SIZE_BEFORE" ]; then
        echo ""
        echo "  === Corruption-related errors ==="
        # Filter for corruption-related errors
        grep -i "corruption\|corrpitch\|pitch_scheme\|pitching\|scheme" "$ERROR_LOG" | tail -50
        echo ""
        echo "  === All new error.log entries (last 200 lines) ==="
        tail -200 "$ERROR_LOG"
    else
        echo "  Error log was not updated"
    fi
else
    echo "  Error log not found"
fi

echo ""
echo "=========================================="
echo "Test complete"
echo "=========================================="
