#!/bin/sh
set -eu
cd "$(dirname "$0")"
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
port=8766
if [ -d page/cast ]; then port=8767; fi
url=http://127.0.0.1:$port/
if ! curl --max-time 2 -fs "$url" | grep -q '<title>Ghost in the Twelfth Year of Zhao</title>'; then
	command -v node >/dev/null || { echo "Install Node.js 20 or later to play."; exit 1; }
	nohup node serve.mjs page --port "$port" </dev/null >serve.log 2>&1 &
	server=$!
	for attempt in 1 2 3 4 5; do
		sleep 1
		kill -0 "$server" 2>/dev/null || { cat serve.log; exit 1; }
		if curl --max-time 2 -fs "$url" | grep -q '<title>Ghost in the Twelfth Year of Zhao</title>'; then break; fi
		if [ "$attempt" = 5 ]; then kill "$server"; echo "Cannot start Veil."; exit 1; fi
	done
fi
if [ "${1:-}" != quiet ]; then open "$url"; fi
