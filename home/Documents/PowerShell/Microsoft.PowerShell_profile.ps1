# mise puts its tools (starship, zoxide, atuin, ...) on PATH for this session.
$mise = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\mise.exe'
if (Test-Path -LiteralPath $mise) {
  (& $mise env -s pwsh) | Out-String | Invoke-Expression
  (& $mise activate pwsh) | Out-String | Invoke-Expression
}

if (Get-Command starship -ErrorAction SilentlyContinue) {
  Invoke-Expression (&starship init powershell)
}
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
  Invoke-Expression (& { (zoxide init powershell | Out-String) })
}
if (Get-Command atuin -ErrorAction SilentlyContinue) {
  atuin init powershell --disable-up-arrow | Out-String | Invoke-Expression
}

Set-PSReadLineKeyHandler -Chord 'Ctrl+u' -Function BackwardKillLine

# Remove background highlight from directory names in Get-ChildItem / ls output.
# Default PowerShell uses a bright background on directories which clashes with most themes.
$PSStyle.FileInfo.Directory = $PSStyle.Foreground.BrightCyan
