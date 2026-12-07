# Builds the signed App Bundle (.aab) for Google Play.
#
#   powershell -ExecutionPolicy Bypass -File tool\sign_aab.ps1
#
# The first run creates the upload key (alias "aram", every certificate name "aram"). You type the
# password yourself; it is never stored in the repository. BACK UP the .jks file and the password:
# every later update of the app has to be signed with the same key.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$alias = 'aram'
$keystore = Join-Path $HOME 'wigglego-upload.jks'
$propsFile = Join-Path $root 'android\key.properties'

$keytool = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
if (-not (Test-Path $keytool)) { $keytool = (Get-Command keytool).Source }

$secure = Read-Host -AsSecureString 'Mot de passe de la cle (6 caracteres minimum)'
$password = (New-Object System.Net.NetworkCredential('', $secure)).Password
if ($password -notmatch '^[\x21-\x7E]{6,}$') {
    throw 'Mot de passe : 6 caracteres minimum, sans espaces ni accents.'
}

# keytool reads the password from the environment, so it never appears on a command line
$env:WIGGLE_KEY_PASS = $password
try {
    if (Test-Path $keystore) {
        Write-Host "Cle existante : $keystore"
        & $keytool -list -keystore $keystore -alias $alias '-storepass:env' WIGGLE_KEY_PASS | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Mot de passe incorrect, ou alias absent de la cle.' }
    }
    else {
        Write-Host "Creation de la cle : $keystore"
        & $keytool -genkeypair -keystore $keystore -storetype PKCS12 -alias $alias `
            -keyalg RSA -keysize 2048 -validity 10000 `
            -dname 'CN=aram, OU=aram, O=aram, L=aram, ST=aram' `
            '-storepass:env' WIGGLE_KEY_PASS '-keypass:env' WIGGLE_KEY_PASS
        if ($LASTEXITCODE -ne 0) { throw 'keytool a echoue.' }
    }
}
finally {
    Remove-Item Env:\WIGGLE_KEY_PASS
}

# android/key.properties is ignored by git (android/.gitignore)
$escaped = $password.Replace('\', '\\')
$lines = @(
    "storeFile=$($keystore.Replace('\', '/'))"
    "storePassword=$escaped"
    "keyAlias=$alias"
    "keyPassword=$escaped"
)
[System.IO.File]::WriteAllLines($propsFile, [string[]]$lines, [System.Text.Encoding]::ASCII)

Set-Location $root
# works around Gradle's "Unable to establish loopback connection" on this PC
$tmp = Join-Path $root 'build\jtmp'
New-Item -ItemType Directory -Force $tmp | Out-Null
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$tmp"
$env:GRADLE_OPTS = $env:JAVA_TOOL_OPTIONS

flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { throw 'Le build a echoue.' }

$aab = Join-Path $root 'build\app\outputs\bundle\release\app-release.aab'
$cert = & $keytool -printcert -jarfile $aab
if (-not ($cert -match 'CN=aram')) { throw "Le bundle n'est PAS signe avec la cle aram : $aab" }

Write-Host ''
Write-Host "AAB signe : $aab" -ForegroundColor Green
Write-Host "Sauvegardez $keystore et son mot de passe." -ForegroundColor Yellow
