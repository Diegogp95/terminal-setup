<#
  Reproduce el entorno de terminal. Ejecutar desde la raíz del repo:
      .\bootstrap.ps1
  Opciones: -SkipPackages  -SkipModules  -SkipFont
  Es idempotente: omite lo ya instalado y respalda (.bak) lo que reemplaza.
  Funciona desde Windows PowerShell 5.1 y PowerShell 7.
  (Guardar en UTF-8 con BOM: 5.1 lo necesita para leer los acentos.)
#>
[CmdletBinding()]
param(
    [switch]$SkipPackages,
    [switch]$SkipModules,
    [switch]$SkipFont
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$script:failures = @()

# Ejecuta un paso; si falla, lo anota y continúa con el siguiente
function Invoke-Step($name, [scriptblock]$action) {
    Write-Host "==> $name"
    try { & $action }
    catch {
        $script:failures += "${name}: $($_.Exception.Message)"
        Write-Warning $_.Exception.Message
    }
}

# Incorpora al PATH de esta sesión lo que winget acaba de registrar
function Update-SessionPath {
    $current = $env:Path -split ';'
    $registered = ('Machine', 'User' | ForEach-Object { [Environment]::GetEnvironmentVariable('Path', $_) }) -join ';' -split ';'
    $new = $registered | Where-Object { $_ -and $_ -notin $current } | Select-Object -Unique
    if ($new) { $env:Path = (@($env:Path.TrimEnd(';')) + $new) -join ';' }
}

function Copy-WithBackup($src, $dst) {
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    if (Test-Path $dst) {
        if ((Get-FileHash $src).Hash -eq (Get-FileHash $dst).Hash) {
            Write-Host "  sin cambios: $dst"
            return
        }
        $backup = "$dst.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
        Copy-Item $dst $backup
        Write-Host "  respaldo: $backup"
    }
    Copy-Item $src $dst -Force
    Write-Host "  copiado:  $dst"
}

function Test-FiraCode {
    foreach ($hive in 'HKCU', 'HKLM') {
        $key = Get-Item "${hive}:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts" -ErrorAction SilentlyContinue
        if ($key -and ($key.Property | Where-Object { "$_ $($key.GetValue($_))" -match 'FiraCode ?(Nerd ?Font|NF)' })) { return $true }
    }
    return $false
}

# 1. Paquetes (winget)
if (-not $SkipPackages) {
    Invoke-Step 'Paquetes winget' {
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw 'No encuentro winget. Instala "Instalador de aplicación" desde Microsoft Store.'
        }
        $ids = (Get-Content (Join-Path $root 'packages\winget.json') -Raw | ConvertFrom-Json).Sources.Packages.PackageIdentifier

        # Una sola consulta de lo ya instalado
        $installed = @()
        $tmp = Join-Path ([IO.Path]::GetTempPath()) "winget-$([guid]::NewGuid()).json"
        try {
            winget export -o $tmp --source winget --accept-source-agreements --disable-interactivity | Out-Null
            if (Test-Path $tmp) { $installed = (Get-Content $tmp -Raw | ConvertFrom-Json).Sources.Packages.PackageIdentifier }
        } finally { Remove-Item $tmp -ErrorAction SilentlyContinue }

        # Ya instalado / sin actualización aplicable: no son errores
        $okCodes = 0, -1978335135, -1978335189
        $failed = @()
        foreach ($id in $ids) {
            if ($installed -contains $id) { Write-Host "  ya instalado: $id"; continue }
            Write-Host "  instalando: $id"
            winget install --id $id --exact --source winget --no-upgrade --silent --accept-package-agreements --accept-source-agreements --disable-interactivity | Out-Host
            if ($LASTEXITCODE -notin $okCodes) { $failed += "$id (código $LASTEXITCODE)" }
        }
        if ($failed) { throw "Fallaron: $($failed -join ', ')" }
    }
    Update-SessionPath
}

# 2. Módulos de PowerShell (se instalan desde PowerShell 7)
if (-not $SkipModules) {
    Invoke-Step 'Módulos PowerShell' {
        $pwsh = (Get-Command pwsh -ErrorAction SilentlyContinue | Select-Object -First 1).Source
        if (-not $pwsh) { throw 'No encuentro pwsh. Abre una terminal nueva y reintenta.' }
        & $pwsh -NoProfile -Command {
            $ProgressPreference = 'SilentlyContinue'
            $code = 0
            # Versión mínima: PowerShell 7 ya trae un PSReadLine válido; el 2.0.0 de 5.1 no sirve
            $modules = [ordered]@{ 'PSReadLine' = '2.2.2'; 'posh-git' = '1.0.0'; 'Terminal-Icons' = '0.10.0' }
            foreach ($m in $modules.Keys) {
                if (Get-Module -ListAvailable $m | Where-Object { $_.Version -ge [version]$modules[$m] }) {
                    Write-Host "  ya instalado: $m"; continue
                }
                Write-Host "  instalando: $m"
                try { Install-Module $m -Scope CurrentUser -Force -AllowClobber -AcceptLicense -ErrorAction Stop }
                catch { Write-Host "  ERROR ${m}: $($_.Exception.Message)"; $code = 1 }
            }
            exit $code
        }
        if ($LASTEXITCODE -ne 0) { throw 'No se pudieron instalar todos los módulos.' }
    }
}

# 3. Fuente Nerd Font
if (-not $SkipFont) {
    Invoke-Step 'Fuente FiraCode Nerd Font' {
        if (Test-FiraCode) { Write-Host '  ya instalada'; return }
        if (-not (Get-Command oh-my-posh -ErrorAction SilentlyContinue)) {
            throw 'oh-my-posh no está en PATH aún; abre una terminal nueva y reintenta.'
        }
        oh-my-posh font install FiraCode | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "oh-my-posh font install devolvió $LASTEXITCODE." }
    }
}

# 4. Configuración
Invoke-Step 'Perfil de PowerShell' {
    # Ruta fija: $PROFILE cambia según el host (p. ej. la consola de VS Code)
    $docs = [Environment]::GetFolderPath('MyDocuments')
    Copy-WithBackup (Join-Path $root 'powershell\Microsoft.PowerShell_profile.ps1') (Join-Path $docs 'PowerShell\Microsoft.PowerShell_profile.ps1')
}
Invoke-Step 'Tema de Oh My Posh' {
    Copy-WithBackup (Join-Path $root 'oh-my-posh\theme.omp.json') (Join-Path $HOME '.config\oh-my-posh\theme.omp.json')
}
Invoke-Step 'Ajustes de Windows Terminal' {
    $wt = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe'
    if (-not (Test-Path $wt)) { throw 'Windows Terminal no está instalado o no se ha abierto nunca; ábrelo y vuelve a ejecutar.' }
    Copy-WithBackup (Join-Path $root 'windows-terminal\settings.json') (Join-Path $wt 'LocalState\settings.json')
}

if ($script:failures) {
    Write-Host "`nTerminado con errores:" -ForegroundColor Yellow
    $script:failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
    exit 1
}
Write-Host "`nListo. Abre una terminal nueva. Pasos manuales: ver README.md"
exit 0
