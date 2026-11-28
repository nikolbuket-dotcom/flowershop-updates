$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Важно: старая Витрина должна быть открыта — берём путь именно её EXE.
$running = Get-Process -Name FlowerShop -ErrorAction SilentlyContinue |
    Where-Object { $_.Path } | Select-Object -First 1
if (-not $running) {
    throw 'Сначала откройте старую Витрину, затем запустите этот файл ещё раз.'
}
$targetExe = $running.Path
$targetDir = Split-Path $targetExe -Parent
Write-Output "Обновляемая копия: $targetExe"

$version = '1.16.5'
$setup = Join-Path $env:TEMP "FlowerShop-Setup-$version.exe"
$url = "https://github.com/nikolbuket-dotcom/flowershop-updates/releases/download/v$version/FlowerShop-Setup-$version.exe"
$expectedSetupHash = '9ACC2C8C1D5FF95A8D9C80B5917B78466BB0FA86291E02B6379DBFCA7F25F048'
$expectedExeHash = '7483C8580A91514450DA8F3E32C6C796D1510F0AB57B854397E88A98D7D15331'

Remove-Item $setup -Force -ErrorAction SilentlyContinue
Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $setup
$actualSetupHash = (Get-FileHash $setup -Algorithm SHA256).Hash
if ($actualSetupHash -ne $expectedSetupHash) {
    Remove-Item $setup -Force -ErrorAction SilentlyContinue
    throw "Контрольная сумма установщика не совпала: $actualSetupHash"
}

Stop-Process -Name FlowerShop -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$log = Join-Path $targetDir 'update_installer_manual.log'
$arguments = @(
    '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/FORCECLOSEAPPLICATIONS',
    "/DIR=$targetDir", "/LOG=$log"
)
$installer = Start-Process -FilePath $setup -ArgumentList $arguments -Wait -PassThru
if ($installer.ExitCode -ne 0) {
    throw "Установщик завершился с кодом $($installer.ExitCode). Журнал: $log"
}
$actualExeHash = (Get-FileHash $targetExe -Algorithm SHA256).Hash
if ($actualExeHash -ne $expectedExeHash) {
    throw "EXE после установки отличается от версии $version. Журнал: $log"
}
if (-not (Get-Process -Name FlowerShop -ErrorAction SilentlyContinue)) {
    Start-Process $targetExe
}
Write-Output "UPDATE_OK: Витрина $version установлена поверх $targetExe"
