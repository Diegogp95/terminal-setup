# terminal-setup

Entorno de terminal reproducible para Windows: PowerShell 7 + Oh My Posh + PSReadLine (predicción por historial y menú con Tab) + posh-git + Terminal-Icons + zoxide/fzf + Windows Terminal (Dracula, FiraCode Nerd Font).

No contiene datos personales: nada de git, GitHub ni rutas de usuario.

## Uso

```powershell
git clone https://github.com/Diegogp95/terminal-setup.git
cd terminal-setup
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser   # si los scripts están bloqueados
.\bootstrap.ps1
```

Opciones: `-SkipPackages`, `-SkipModules`, `-SkipFont`. El script es idempotente: omite lo que ya está instalado (no lo actualiza) y, si un archivo de configuración es distinto, lo respalda como `<archivo>.<fecha>.bak` antes de reemplazarlo. Si un paso falla, continúa con los demás, muestra un resumen y termina con código 1.

Los alias `gc`, `gp` y `gps` del perfil reemplazan a los nativos de PowerShell (`Get-Content`, `Get-ItemProperty`, `Get-Process`).

Qué hace:
1. Instala con winget lo que falte de `packages/winget.json` (PowerShell, Windows Terminal, Oh My Posh, Git, GitHub CLI, fzf, zoxide).
2. Instala módulos: PSReadLine, posh-git, Terminal-Icons.
3. Instala la fuente FiraCode Nerd Font (`oh-my-posh font install`).
4. Copia el perfil a `$PROFILE`, el tema a `~\.config\oh-my-posh\theme.omp.json` y los ajustes a Windows Terminal.

## Pasos manuales

- Configurar git: `git config --global user.name "..."` y `git config --global user.email "..."`.
- Iniciar sesión en GitHub: `gh auth login`.
- Si la fuente no se aplica, elegir `FiraCode Nerd Font` en Windows Terminal → Ajustes → Valores predeterminados → Apariencia.
- Opcional: instalar VS Code (los alias `c` y `ep` usan `code`) y Docker (los alias `d*`).
- Abrir una terminal nueva al terminar.

## Estructura

```
bootstrap.ps1
packages/winget.json
powershell/Microsoft.PowerShell_profile.ps1
oh-my-posh/theme.omp.json          # tema por defecto de Oh My Posh, exportado
windows-terminal/settings.json     # sin rutas de usuario
```

## Actualizar el repo desde una máquina configurada

- Perfil: copiar `$PROFILE` a `powershell/`.
- Tema: `oh-my-posh config export --output oh-my-posh/theme.omp.json`.
- Terminal: copiar `settings.json` y borrar cualquier `startingDirectory`.
