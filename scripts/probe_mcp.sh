#!/usr/bin/env bash
# Credential-free liveness probe of the hosted Monid MCP server the skill points at.
# Alive = unauthenticated `initialize` answers 401 with an OAuth resource_metadata
# challenge, and that metadata document answers 200. 404/410/5xx/unreachable fail.
set -euo pipefail

URL="${1:-https://mcp.monid.ai/v1}"
INIT='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"hermes-plugin-probe","version":"1"}}}'

headers=$(mktemp)
trap 'rm -f "$headers"' EXIT
code=$(curl -sS -o /dev/null -D "$headers" -w '%{http_code}' --max-time 20 -X POST "$URL" \
  -H 'content-type: application/json' -H 'accept: application/json, text/event-stream' -d "$INIT")
[ "$code" = 401 ] || { echo "FAIL $URL initialize returned $code, expected 401"; exit 1; }

metadata=$(tr -d '\r' < "$headers" | sed -n 's/^[Ww][Ww][Ww]-[Aa]uthenticate:.*resource_metadata="\([^"]*\)".*/\1/p' | head -1)
[ -n "$metadata" ] || { echo "FAIL $URL 401 has no resource_metadata challenge"; exit 1; }

meta_code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 20 "$metadata")
[ "$meta_code" = 200 ] || { echo "FAIL $metadata returned $meta_code, expected 200"; exit 1; }
echo "PASS $URL: 401 + resource_metadata, $metadata: 200"
