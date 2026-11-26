#!/usr/bin/env bash
# Builds all 6 reels: local AI voiceover -> word-level transcript -> HTML composition -> MP4.
# Requires: Node >= 22, FFmpeg, jq, and `npm install hyperframes` (or use npx).
# Run `npx hyperframes tts --list` to see all voices.
set -euo pipefail

VOICE="${VOICE:-af_heart}"
mkdir -p out

for id in $(jq -r '.reels[].id' reels.json); do
  echo "=== $id ==="
  dir="reels/$id"
  mkdir -p "$dir/assets"

  # Narration text for this reel
  jq -r --arg id "$id" '.reels[] | select(.id == $id) | .narration' reels.json > "$dir/script.txt"

  (
    cd "$dir"
    # Generate local AI voiceover
    npx hyperframes tts script.txt --voice "$VOICE" --output assets/voiceover.wav

    # Transcribe the generated audio into word-level JSON timestamps
    npx hyperframes transcribe assets/voiceover.wav --output assets/transcript.json
  )

  # Build the 1080x1920 composition with synced captions
  style=$(jq -r --arg id "$id" '.reels[] | select(.id == $id) | (.style // "classic")' reels.json)
  if [ "$style" = "cartoon" ]; then
    node build-reel-cartoon.js "$id"
  else
    node build-reel-html.js "$id"
  fi

  # Render to MP4 (check `npx hyperframes render --help` if flags differ in your version)
  (
    cd "$dir"
    npx hyperframes render --output "../../out/$id.mp4"
  )
done

echo "Done. Reels are in ./out"
