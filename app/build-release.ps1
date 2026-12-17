# Gera o APK de release do Meu Foco.
# Uso (na pasta app):  .\build-release.ps1          -> sobe o build (1.0.0+1 -> 1.0.0+2)
#                      .\build-release.ps1 -Versao 1.1.0  -> troca a versão e sobe o build
# O Android só instala por cima se o número de build subir, por isso ele sobe sempre.
param([string]$Versao)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

if (-not (Test-Path 'env.json')) { throw 'Falta o env.json com as chaves do Supabase (copie de env.example.json).' }
$key = Get-Content 'android\key.properties' -Raw -ErrorAction SilentlyContinue
if (-not $key) { throw 'Falta android\key.properties com a chave de assinatura.' }
if ($key -match 'COLE_A_SENHA_AQUI') { throw 'Preencha as senhas em android\key.properties.' }

$pubspec = Get-Content 'pubspec.yaml' -Raw -Encoding UTF8
if ($pubspec -notmatch '(?m)^version:\s*([0-9.]+)\+([0-9]+)') { throw 'Não achei a linha version: X.Y.Z+N no pubspec.yaml.' }
$nome = if ($Versao) { $Versao } else { $Matches[1] }
$build = [int]$Matches[2] + 1
$pubspec = $pubspec -replace '(?m)^version:\s*[0-9.]+\+[0-9]+', "version: $nome+$build"
[IO.File]::WriteAllText("$PSScriptRoot\pubspec.yaml", $pubspec, (New-Object Text.UTF8Encoding $false))
Write-Host "Versão $nome (build $build)" -ForegroundColor Green

fvm flutter build apk --release --dart-define-from-file=env.json
if ($LASTEXITCODE -ne 0) { throw 'O build falhou.' }

New-Item -ItemType Directory -Force 'releases' | Out-Null
$destino = "releases\meu-foco-$nome+$build.apk"
Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' $destino -Force
Write-Host "Pronto: $((Resolve-Path $destino).Path)" -ForegroundColor Green
