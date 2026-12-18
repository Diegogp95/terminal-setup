# ============================================================
# PowerShell Profile Dependencies
# ============================================================
#
# Required:
#
# Oh My Posh - prompt customization
# Install:
#   winget install JanDeDobbeleer.OhMyPosh
#
# PSReadLine - history predictions and command suggestions
# Install/update:
#   Install-Module PSReadLine -Scope CurrentUser -Force
#
# posh-git - Git integration for PowerShell
# Install:
#   Install-Module posh-git -Scope CurrentUser
#
# Terminal-Icons - File and folder icons
# Install:
#   Install-Module Terminal-Icons -Scope CurrentUser
#
# zoxide - smarter cd command
# Install:
#   winget install ajeetdsouza.zoxide
#
# fzf - required for zoxide's interactive mode (zi)
# Install:
#   winget install fzf
#
#
# Optional:
#
# PSFzf - fuzzy search integration for PowerShell
# Install:
#   Install-Module PSFzf -Scope CurrentUser
#
#
# After installing dependencies:
#   Restart PowerShell
#   Or reload this profile:
#       . $PROFILE
#
# ============================================================


# =====================
# PSReadLine
# =====================
Import-Module PSReadLine

# Predictions need a real console; they fail when output is redirected
if (-not [Console]::IsOutputRedirected) {
    # Enable history-based predictions
    Set-PSReadLineOption -PredictionSource History

    # Show suggestions in a list below the cursor
    Set-PSReadLineOption -PredictionViewStyle ListView
}

# Avoid consecutive duplicate history entries
Set-PSReadLineOption -HistoryNoDuplicates

# Search history using arrow keys
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# Enable completion menu with Tab
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete


# =====================
# Oh My Posh + Icons
# =====================
Import-Module posh-git, Terminal-Icons -ErrorAction SilentlyContinue

# El tema lo copia bootstrap.ps1 a ~\.config\oh-my-posh\theme.omp.json
$ompTheme = Join-Path $HOME '.config\oh-my-posh\theme.omp.json'
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    if (Test-Path $ompTheme) {
        oh-my-posh init pwsh --config $ompTheme | Invoke-Expression
    } else {
        oh-my-posh init pwsh | Invoke-Expression
    }
}


# =====================
# zoxide
# =====================
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell | Out-String) })
}


# =====================
# Basic Aliases
# =====================

Set-Alias ll Get-ChildItem
Set-Alias grep Select-String
Set-Alias which Get-Command


# =====================
# Git
# =====================

# Built-in aliases win over functions, so remove the ones that clash:
# gc (Get-Content), gp (Get-ItemProperty), gps (Get-Process)
Remove-Item Alias:gc, Alias:gp, Alias:gps -Force -ErrorAction SilentlyContinue

function gs { git status }

function gp { git pull }
function gps { git push }

function ga { git add . }

function gc($msg) {
    git commit -m $msg
}

function gco($branch) {
    git checkout $branch
}

function glog {
    git log --oneline --graph --decorate --all
}


# =====================
# Docker
# =====================

function dps {
    docker ps
}

function dpsa {
    docker ps -a
}

function dlogs($container) {
    docker logs -f $container
}

function dexec($container) {
    docker exec -it $container sh
}

function dstopall {
    docker stop $(docker ps -q)
}

function dclean {
    docker system prune -af
}


# =====================
# Docker Compose
# =====================

function dcup {
    docker compose up -d
}

function dcdown {
    docker compose down
}

function dclogs {
    docker compose logs -f
}


# =====================
# Utilities
# =====================

function c {
    code .
}

# Starts a fresh session: dot-sourcing inside a function would be lost on return
function reload {
    pwsh -NoLogo
    exit
}

function ep {
    code $PROFILE
}
