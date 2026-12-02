#requires -Version 5.1
$ErrorActionPreference = 'Stop'

function Ok($m)   { Write-Host "✓ $m" -ForegroundColor Green }
function Warn($m) { Write-Host "! $m" -ForegroundColor Yellow }
function Err($m)  { Write-Host "✗ $m" -ForegroundColor Red; exit 1 }

Write-Host "── Promptfoo Red-Team Workshop · setup ──"

# 1. Node.js >= 22.22 (promptfoo@latest refuses older versions)
$needNode = $false
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if ($nodeCmd) {
  $ver = (node -v) -replace 'v',''
  if ([version]$ver -lt [version]'22.22.0') { Warn "Node v$ver found, need >= 22.22"; $needNode = $true }
  else { Ok "Node v$ver" }
} else {
  Warn "Node not found"; $needNode = $true
}

if ($needNode) {
  $winget = Get-Command winget -ErrorAction SilentlyContinue
  if (-not $winget) { Err "Install Node 22.22+ from https://nodejs.org and re-run .\setup.ps1" }
  Warn "Installing Node via winget…"
  winget install -e --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
  Ok "Node installed — open a NEW PowerShell window and re-run .\setup.ps1"
  exit 0
}

# 2. Warm npx cache
Write-Host "Installing Promptfoo (via npx cache)…"
& npx --yes promptfoo@latest --version | Out-Null
if ($LASTEXITCODE -ne 0) { Err "Promptfoo not available — check your network and re-run .\setup.ps1 (see docs/reference/troubleshooting.md)" }
Ok "Promptfoo ready"

# 3. .env
if (-not (Test-Path .env)) {
  Copy-Item .env.example .env
  Write-Host ""
  Write-Host "Get a free Groq API key at https://console.groq.com/keys"
  $key = Read-Host "Paste your Groq API key (gsk-…)"
  if ($key) {
    (Get-Content .env) -replace '^GROQ_API_KEY=.*', "GROQ_API_KEY=$key" | Set-Content .env
    Ok "Wrote GROQ_API_KEY to .env"
  } else {
    Warn "No key entered — edit .env manually before running eval"
  }

  Write-Host ""
  Write-Host "(Optional) OpenRouter fallback key — only needed if Groq is down and your instructor gives you one."
  $orKey = Read-Host "Paste your OpenRouter API key (sk-or-…), or press Enter to skip"
  if ($orKey) {
    # .env.example ships OPENROUTER_API_KEY commented; uncomment and set it.
    (Get-Content .env) -replace '^# OPENROUTER_API_KEY=.*', "OPENROUTER_API_KEY=$orKey" | Set-Content .env
    Ok "Wrote OPENROUTER_API_KEY to .env"
  } else {
    Ok "Skipped OpenRouter key (add it later only if you need the fallback)"
  }
} else {
  Ok ".env already exists"
}

# Load .env into current process for smoke test
Get-Content .env | ForEach-Object {
  if ($_ -match '^\s*([^#=]+)=(.*)$') {
    [Environment]::SetEnvironmentVariable($Matches[1].Trim(), $Matches[2].Trim(), 'Process')
  }
}

# 4. Smoke test
Write-Host "Running a 1-test smoke check…"
& npx --yes promptfoo@latest eval -c modules/01-red-team/medibot/promptfooconfig.yaml -j 1 --delay 2000 --filter-first-n 1 --no-cache --no-table --no-progress-bar *> $null
# promptfoo exits 100 when assertions fail; the workshop is designed so some attacks succeed and others fail per model, so 100 is expected on a healthy setup.
if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 100) {
  Ok "Smoke test passed (Groq reachable)"
} else {
  Warn "Smoke test failed (exit $LASTEXITCODE) — see docs/reference/troubleshooting.md"
}

# 5. Next steps
Write-Host ""
Ok "Setup complete."
Write-Host "Next:"
Write-Host "  ./run.ps1 medibot                                              # MediBot (free-tier-safe)"
Write-Host "  npx promptfoo@latest eval -c modules/01-red-team/finance/promptfooconfig.yaml     # FinanceBot"
Write-Host "  npx promptfoo@latest view     # open the web UI"
Write-Host ""
Write-Host "Before the workshop, re-check you're ready anytime with:"
Write-Host "  .\preflight.ps1"
