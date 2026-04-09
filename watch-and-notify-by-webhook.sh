```
#!/bin/bash

show_help() {
  cat << EOF
Usage: $0 [OPTIONS]

Options:
  -w, --webhook URL       Webhook URL (env: WATCH_WEBHOOK)
  -p, --pattern PATTERN   Pattern to search for (env: WATCH_PATTERN,
                          default: XX)
  -c, --command COMMAND   Command to execute (env: WATCH_COMMAND,
                          default: ls)
  -t, --timeout SECONDS   Timeout between checks (env: WATCH_TIMEOUT,
                          default: 3600)
  -m, --message MESSAGE   Message to send (env: WATCH_MESSAGE,
                          default: Le motif 'PATTERN' n'est plus
                          présent dans la sortie de la commande
                          'COMMAND'.)
  -h, --help              Show this help message

Environment variables are used as fallback when options are not provided.

EOF
}

# Default values (environment variables take priority over hardcoded defaults)
WEBHOOK="${WATCH_WEBHOOK}"
PATTERN="${WATCH_PATTERN:-XX}"
COMMAND="${WATCH_COMMAND:-ls}"
TIMEOUT="${WATCH_TIMEOUT:-3600}"
_default_msg="Le motif '{PATTERN}' n'est plus présent"
_default_msg+=" dans la sortie de la commande '{COMMAND}'."
MESSAGE="${WATCH_MESSAGE:-$_default_msg}"
unset _default_msg

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    -h|--help) show_help; exit 0 ;;
    -w|--webhook) WEBHOOK="$2"; shift 2 ;;
    -p|--pattern) PATTERN="$2"; shift 2 ;;
    -c|--command) COMMAND="$2"; shift 2 ;;
    -t|--timeout) TIMEOUT="$2"; shift 2 ;;
    -m|--message) MESSAGE="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; show_help; exit 1 ;;
  esac
done

if ! $COMMAND | grep -q "$PATTERN"; then
  echo "Le motif '$PATTERN' n'est pas présent" \
    "dans la sortie de la commande '$COMMAND'."
  exit 0
fi
sleep $TIMEOUT

while true; do
  if ! $COMMAND | grep -q "$PATTERN"; then
    FINAL_MESSAGE="${MESSAGE//\{PATTERN\}/$PATTERN}"
    FINAL_MESSAGE="${FINAL_MESSAGE//\{COMMAND\}/$COMMAND}"
    curl -s -X POST "$WEBHOOK" \
      -H "Content-Type: application/json" \
      -d "{\"text\":\"$FINAL_MESSAGE\"}"
    break
  fi
  sleep $TIMEOUT
done
