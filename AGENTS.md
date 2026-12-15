# AI Video Editor Setup

## Environment Rules

- Always run `video-use` scripts using the Python inside its virtual environment:
  - Windows: `.agents/skills/video-use/.venv/Scripts/python.exe`
  - macOS / Linux: `.agents/skills/video-use/.venv/bin/python`
- Keep all footage, intermediate edits, and rendered outputs in the active project folder (never modify files inside `.agents/skills/`).

## First-Time Setup on a New Laptop (After `git clone`)

If `.agents/skills/video-use/.venv`, `.agents/skills/video-use/.env` (with a non-empty `ELEVENLABS_API_KEY`), FFmpeg, or HyperFrames browser rendering is missing on this machine:

1. Check Node.js (22.19+), FFmpeg, Git, and Python (3.10+). Install any missing tools (`winget` on Windows, `brew` on macOS, or system package manager on Linux).
2. Create `.agents/skills/video-use/.venv` and run `pip install -e .` inside `.agents/skills/video-use`.
3. Run `npx -y hyperframes browser ensure` and `npx -y hyperframes doctor`.
4. Copy `.agents/skills/video-use/.env.example` to `.agents/skills/video-use/.env` if missing, open it for the user, and ask them to paste their `ELEVENLABS_API_KEY` (never print the key).
5. If the user wants this setup available in all future project folders on the new laptop, register `~/.gemini/config/skills.json` and `~/.gemini/config/plugins/ai-video-editor/` pointing to this folder.

## Workflow: "edit my video"

When the user says **"edit my video"**:

1. **Plan first**: Inspect `clip.mp4` in the current folder and show the user the editing plan before making final edits.
2. **Cut with `video-use`**: Use `video-use` (with its `.venv` Python) to cut pauses, filler words, and bad takes from `clip.mp4`.
3. **Style with `hyperframes`**: Use `hyperframes` (`npx -y hyperframes`) to add word-by-word captions and a hook title at **1080x1920** resolution and **30 fps**.
4. **Preview before final render**: Show the user a preview first, and render `reel.mp4` only after the user approves.
