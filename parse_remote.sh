#!/bin/bash
# Usage: ./parse_remote.sh <file.pdf|file.jpg|file.png> [prompt_mode]
# Example: ./parse_remote.sh invoice.pdf
# Example: ./parse_remote.sh photo.jpg prompt_ocr
#
# Prompt modes:
#   prompt_layout_all_en  (default) - full layout + OCR to JSON/Markdown
#   prompt_layout_only_en           - layout detection only (no text)
#   prompt_ocr                      - plain text extraction
#   prompt_scene_spotting           - scene text detection
#   prompt_web_parsing              - web screenshot parsing
#   prompt_image_to_svg             - convert image to SVG code

set -euo pipefail

VM_IP="163.192.33.193"
PORT="80"
BASE_URL="http://$VM_IP:$PORT"

FILE="$1"
PROMPT_MODE="${2:-prompt_layout_all_en}"

if [ ! -f "$FILE" ]; then
    echo "Error: file '$FILE' not found"
    exit 1
fi

BASENAME=$(basename "$FILE")
STEM="${BASENAME%.*}"
OUTPUT_DIR="./ocr_output/$STEM"
mkdir -p "$OUTPUT_DIR"

echo ">>> Submitting $BASENAME (mode: $PROMPT_MODE)..."
JOB=$(curl -s --max-time 120 -X POST "$BASE_URL/parse?async=true" \
    -F "file=@$FILE" \
    -F "prompt_mode=$PROMPT_MODE")

JOB_ID=$(echo "$JOB" | python3 -c "import sys,json; print(json.load(sys.stdin)['job_id'])")
echo ">>> Job ID: $JOB_ID — polling for results..."

while true; do
    RESULT=$(curl -s --max-time 10 "$BASE_URL/jobs/$JOB_ID")
    STATUS=$(echo "$RESULT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('status','unknown'))")

    if [ "$STATUS" = "done" ]; then
        echo "$RESULT" > "$OUTPUT_DIR/response.json"
        echo ">>> Done! Results in $OUTPUT_DIR/response.json"
        PAGES=$(echo "$RESULT" | python3 -c "import sys,json; print(len(json.load(sys.stdin).get('pages',[])))")
        echo ">>> Parsed $PAGES page(s)"
        break
    elif [ "$STATUS" = "failed" ]; then
        echo ">>> Job failed!"
        echo "$RESULT" | python3 -m json.tool 2>/dev/null || echo "$RESULT"
        exit 1
    else
        echo "    status: $STATUS ..."
        sleep 10
    fi
done
