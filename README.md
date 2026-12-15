# Antigravity AI Video Editor

Portable Antigravity setup for editing videos with `video-use` (silence/filler/bad-take cutting) and `hyperframes` (1080x1920, 30fps word-by-word captions & hook titles).

## What Is Included in Git

- `.agents/skills/` — `hyperframes`, `video-use`, and `remotion` skills
- `AGENTS.md` — editing workflow rules (`edit my video`)
- `setup.ps1` / `setup.sh` — one-command setup for a new laptop
- `.gitignore` — keeps `.env` (your API key), `.venv/` (OS-specific Python packages), and video files out of GitHub

## Setting Up on a New Laptop

After cloning this repository on your new laptop:

### Option A: Run the setup script (fastest)

**Windows (PowerShell):**
```powershell
.\setup.ps1
```

**macOS / Linux:**
```bash
chmod +x setup.sh && ./setup.sh
```

The script checks/installs Node.js, FFmpeg, Git, and Python, recreates `.venv`, downloads the HyperFrames headless browser, sets up `.env` for your `ELEVENLABS_API_KEY`, and registers the setup globally in `~/.gemini/config/` so future projects on that laptop work too.

### Option B: Let Antigravity do it

Open the cloned folder in Antigravity on your new laptop and ask:
> **Set up this project for my laptop and future projects**

Antigravity will read `AGENTS.md`, install the local dependencies, and ask you for your ElevenLabs API key.

## Usage

Put `clip.mp4` in any project folder, start a new Antigravity chat, and type:
```text
edit my video
```
