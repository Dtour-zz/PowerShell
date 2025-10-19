param(
    [string]$ProjectPath = "$env:USERPROFILE\Downloads\tiktok_profile_scraper_playwright\tiktok_profile_scraper",
    [string]$Config = "config.yaml",
    [string]$OutDir = "out",
    [switch]$SkipInstall,
    [switch]$Debug
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $ProjectPath)) {
    throw "Project path '$ProjectPath' does not exist. Use -ProjectPath to point to the TikTok scraper folder."
}

$projectRoot = (Resolve-Path $ProjectPath).ProviderPath

Push-Location $projectRoot
try {
    $venvPython = Join-Path $projectRoot ".venv\Scripts\python.exe"

    if (-not (Test-Path $venvPython)) {
        Write-Host "Virtual environment not found. Creating one under $projectRoot\.venv ..."

        $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
        $pyCmd = Get-Command py -ErrorAction SilentlyContinue

        if ($pythonCmd) {
            python -m venv ".venv"
        }
        elseif ($pyCmd) {
            py -3 -m venv ".venv"
        }
        else {
            throw "Python (python or py) was not found in PATH. Install Python 3.8+ and re-run."
        }

        if (-not (Test-Path $venvPython)) {
            throw "Failed to create the virtual environment at '$projectRoot\.venv'."
        }
    }

    if (-not $SkipInstall) {
        Write-Host "Installing/upgrading dependencies..."
        & $venvPython -m pip install --upgrade pip
        & $venvPython -m pip install -r "requirements.txt"

        Write-Host "Ensuring Playwright browsers are installed..."
        & $venvPython -m playwright install
    }
    else {
        Write-Host "Skipping dependency installation (-SkipInstall supplied)."
    }

    if ([string]::IsNullOrWhiteSpace($Config)) {
        throw "Config path cannot be empty."
    }

    $configPath = if ([System.IO.Path]::IsPathRooted($Config)) { $Config } else { Join-Path $projectRoot $Config }
    if (-not (Test-Path $configPath)) {
        throw "Config file '$configPath' not found."
    }

    if ([string]::IsNullOrWhiteSpace($OutDir)) {
        throw "Output directory cannot be empty. Provide a relative or absolute path."
    }

    $outPath = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path $projectRoot $OutDir }
    if (-not (Test-Path $outPath)) {
        New-Item -ItemType Directory -Path $outPath | Out-Null
    }

    $runArgs = @("scraper.py", "--config", $configPath, "--out", $outPath)
    if ($Debug) {
        $runArgs += "--debug"
    }

    Write-Host ("Running TikTok scraper from {0}`n  Command: {1}" -f $projectRoot, ($runArgs -join " "))
    & $venvPython @runArgs
}
finally {
    Pop-Location
}
