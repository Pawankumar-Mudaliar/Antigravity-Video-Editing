# New-Laptop Setup Script (Windows PowerShell)
# Run from the cloned repository root: .\setup.ps1

$ErrorActionPreference = "Stop"
$RepoRoot = $PSScriptRoot
$RepoRootSlash = $RepoRoot -replace '\\', '/'
$VideoUseDir = Join-Path $RepoRoot ".agents\skills\video-use"

Write-Host "==> 1. Checking required tools (Node.js, FFmpeg, Git, Python)..." -ForegroundColor Cyan

function Refresh-Path {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $user = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path = "$machine;$user"
}

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "Installing Node.js LTS..."
    winget install --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
}
if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
    Write-Host "Installing FFmpeg..."
    winget install --id Gyan.FFmpeg --accept-source-agreements --accept-package-agreements
}
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "Installing Git..."
    winget install --id Git.Git --accept-source-agreements --accept-package-agreements
}

$PythonExe = $null
$Py312Candidate = Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"
if (Test-Path $Py312Candidate) {
    $PythonExe = $Py312Candidate
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
    $ver = & python -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
    if ($ver -and ([version]$ver -ge [version]"3.10")) {
        $PythonExe = (Get-Command python).Source
    }
}

if (-not $PythonExe) {
    Write-Host "Installing Python 3.12..."
    winget install --id Python.Python.3.12 --accept-source-agreements --accept-package-agreements
    Refresh-Path
    if (Test-Path $Py312Candidate) {
        $PythonExe = $Py312Candidate
    } elseif (Get-Command python -ErrorAction SilentlyContinue) {
        $PythonExe = (Get-Command python).Source
    }
}

Refresh-Path
if (-not $PythonExe) {
    Write-Error "Python 3.10+ was installed or not found on PATH yet. Restart your terminal/Antigravity and re-run .\setup.ps1."
}

Write-Host "==> 2. Setting up video-use virtual environment..." -ForegroundColor Cyan
$VenvDir = Join-Path $VideoUseDir ".venv"
$VenvPython = Join-Path $VenvDir "Scripts\python.exe"
if (-not (Test-Path $VenvPython)) {
    & $PythonExe -m venv $VenvDir
}
& $VenvPython -m pip install -e $VideoUseDir

Write-Host "==> 3. Setting up HyperFrames browser rendering..." -ForegroundColor Cyan
Push-Location $RepoRoot
try {
    npx -y hyperframes browser ensure
    npx -y hyperframes doctor
} finally {
    Pop-Location
}

Write-Host "==> 4. Checking ElevenLabs API key (.env)..." -ForegroundColor Cyan
$EnvFile = Join-Path $VideoUseDir ".env"
$EnvExample = Join-Path $VideoUseDir ".env.example"
if (-not (Test-Path $EnvFile)) {
    Copy-Item $EnvExample $EnvFile
}

$HasKey = $false
$Line = Get-Content $EnvFile | Where-Object { $_ -match '^ELEVENLABS_API_KEY=' } | Select-Object -First 1
if ($Line -and $Line.Substring('ELEVENLABS_API_KEY='.Length).Trim().Length -gt 0) {
    $HasKey = $true
}

if (-not $HasKey) {
    $Key = Read-Host "Get a key at https://elevenlabs.io/app/settings/api-keys and paste it here (leave blank to edit .env manually)"
    if ($Key.Trim().Length -gt 0) {
        Set-Content -Path $EnvFile -Value "ELEVENLABS_API_KEY=$($Key.Trim())" -NoNewline
        Write-Host "Saved ELEVENLABS_API_KEY to .agents/skills/video-use/.env" -ForegroundColor Green
    } else {
        Write-Host "Please open $EnvFile and paste your key after ELEVENLABS_API_KEY=" -ForegroundColor Yellow
    }
}

Write-Host "==> 5. Registering global skills and AI Video Editor plugin for future projects..." -ForegroundColor Cyan
$GeminiConfig = Join-Path $env:USERPROFILE ".gemini\config"
New-Item -ItemType Directory -Force -Path $GeminiConfig | Out-Null

$SkillsJsonPath = Join-Path $GeminiConfig "skills.json"
$SkillsJson = @"
{
  "entries": [
    {
      "path": "$RepoRootSlash/.agents/skills"
    }
  ]
}
"@
Set-Content -Path $SkillsJsonPath -Value $SkillsJson -Encoding UTF8

$PluginDir = Join-Path $GeminiConfig "plugins\ai-video-editor"
$PluginRulesDir = Join-Path $PluginDir "rules"
New-Item -ItemType Directory -Force -Path $PluginRulesDir | Out-Null

$PluginJson = @"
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
"@
Set-Content -Path (Join-Path $PluginDir "plugin.json") -Value $PluginJson -Encoding UTF8

$GlobalAgentsMd = @"
# AI Video Editor (Global Setup)

## Environment Rules

- Always run `video-use` scripts with the Python inside its shared virtual environment:
  `$RepoRootSlash/.agents/skills/video-use/.venv/Scripts/python.exe`
- `video-use` helpers and its configured `.env` (`ELEVENLABS_API_KEY`) live in:
  `$RepoRootSlash/.agents/skills/video-use`
- Keep all project outputs in the current project/footage folder (never modify files inside the shared skill directory).

## Workflow: "edit my video"

When the user says **"edit my video"** in any project folder:

1. **Plan first**: Inspect `clip.mp4` (or the user's clip in the current project folder) and show the user the editing plan before making edits.
2. **Cut with `video-use`**: Use `video-use` (with `$RepoRootSlash/.agents/skills/video-use/.venv/Scripts/python.exe`) to cut pauses, filler words, and bad takes from `clip.mp4`.
3. **Style with `hyperframes`**: Use `hyperframes` (`npx -y hyperframes`) to add word-by-word captions and a hook title at **1080x1920** and **30 fps**.
4. **Preview before final render**: Show the user a preview first, and render `reel.mp4` only after the user approves.
"@
Set-Content -Path (Join-Path $PluginRulesDir "AGENTS.md") -Value $GlobalAgentsMd -Encoding UTF8

Write-Host "`nSetup complete! Put clip.mp4 in any project folder, start a new Antigravity chat, and type: edit my video" -ForegroundColor Green
