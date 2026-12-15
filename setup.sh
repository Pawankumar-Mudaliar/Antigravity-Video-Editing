#!/usr/bin/env bash
# New-Laptop Setup Script (macOS / Linux)
# Run from the cloned repository root: chmod +x setup.sh && ./setup.sh

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VIDEO_USE_DIR="$REPO_ROOT/.agents/skills/video-use"

echo "==> 1. Checking required tools (Node.js, FFmpeg, Git, Python)..."
OS="$(uname -s)"
if [ "$OS" = "Darwin" ]; then
  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew is not installed. Run the official installer from https://brew.sh first:"
    echo '/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    exit 1
  fi
  for pkg in node ffmpeg git python; do
    command -v "${pkg/python/python3}" >/dev/null 2>&1 || brew install "$pkg"
  done
elif [ "$OS" = "Linux" ]; then
  missing=()
  command -v node >/dev/null 2>&1 || missing+=("nodejs (22.19+)")
  command -v ffmpeg >/dev/null 2>&1 || missing+=("ffmpeg")
  command -v git >/dev/null 2>&1 || missing+=("git")
  command -v python3 >/dev/null 2>&1 || missing+=("python3 (3.10+)")
  if [ ${#missing[@]} -gt 0 ]; then
    echo "Please install missing packages with your Linux package manager: ${missing[*]}"
    exit 1
  fi
fi

echo "==> 2. Setting up video-use virtual environment..."
VENV_DIR="$VIDEO_USE_DIR/.venv"
if [ ! -x "$VENV_DIR/bin/python" ]; then
  python3 -m venv "$VENV_DIR"
fi
"$VENV_DIR/bin/python" -m pip install -e "$VIDEO_USE_DIR"

echo "==> 3. Setting up HyperFrames browser rendering..."
(cd "$REPO_ROOT" && npx -y hyperframes browser ensure && npx -y hyperframes doctor)

echo "==> 4. Checking ElevenLabs API key (.env)..."
ENV_FILE="$VIDEO_USE_DIR/.env"
if [ ! -f "$ENV_FILE" ]; then
  cp "$VIDEO_USE_DIR/.env.example" "$ENV_FILE"
fi
if ! grep -q '^ELEVENLABS_API_KEY=.\+' "$ENV_FILE"; then
  read -r -p "Get a key at https://elevenlabs.io/app/settings/api-keys and paste it here (or press Enter to edit later): " API_KEY
  if [ -n "$API_KEY" ]; then
    printf 'ELEVENLABS_API_KEY=%s\n' "$API_KEY" > "$ENV_FILE"
    chmod 600 "$ENV_FILE"
    echo "Saved ELEVENLABS_API_KEY to .agents/skills/video-use/.env"
  else
    echo "Please open $ENV_FILE and paste your key after ELEVENLABS_API_KEY="
  fi
fi

echo "==> 5. Registering global skills and AI Video Editor plugin for future projects..."
GEMINI_CONFIG="$HOME/.gemini/config"
PLUGIN_DIR="$GEMINI_CONFIG/plugins/ai-video-editor"
mkdir -p "$PLUGIN_DIR/rules"

cat > "$GEMINI_CONFIG/skills.json" <<EOF
{
  "entries": [
    {
      "path": "$REPO_ROOT/.agents/skills"
    }
  ]
}
EOF

cat > "$PLUGIN_DIR/plugin.json" <<EOF
{
  "name": "ai-video-editor",
  "displayName": "AI Video Editor",
  "description": "Cut talking-head clips (pauses, filler words, bad takes) with video-use and render vertical 1080x1920 30fps reels with word-by-word captions and hook titles using hyperframes.",
  "suggestedPrompts": [
    "edit my video",
    "cut pauses and filler words from clip.mp4",
    "preview my reel before rendering reel.mp4"
  ]
}
EOF

cat > "$PLUGIN_DIR/rules/AGENTS.md" <<EOF
# AI Video Editor (Global Setup)

## Environment Rules

- Always run \`video-use\` scripts with the Python inside its shared virtual environment:
  \`$REPO_ROOT/.agents/skills/video-use/.venv/bin/python\`
- \`video-use\` helpers and its configured \`.env\` (\`ELEVENLABS_API_KEY\`) live in:
  \`$REPO_ROOT/.agents/skills/video-use\`
- Keep all project outputs in the current project/footage folder (never modify files inside the shared skill directory).

## Workflow: "edit my video"

When the user says **"edit my video"** in any project folder:

1. **Plan first**: Inspect \`clip.mp4\` (or the user's clip in the current project folder) and show the user the editing plan before making edits.
2. **Cut with \`video-use\`**: Use \`video-use\` (with \`$REPO_ROOT/.agents/skills/video-use/.venv/bin/python\`) to cut pauses, filler words, and bad takes from \`clip.mp4\`.
3. **Style with \`hyperframes\`**: Use \`hyperframes\` (\`npx -y hyperframes\`) to add word-by-word captions and a hook title at **1080x1920** and **30 fps**.
4. **Preview before final render**: Show the user a preview first, and render \`reel.mp4\` only after the user approves.
EOF

echo ""
echo "Setup complete! Put clip.mp4 in any project folder, start a new Antigravity chat, and type: edit my video"
