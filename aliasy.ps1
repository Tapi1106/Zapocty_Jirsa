# Uloha 3: Aliasy np a ct, zaloha do JSON a XML, smazani a obnoveni.
#
# Vytvori alias np -> notepad.exe a ct -> control.exe.
# Oba zazalohuje do souboru JSON i XML, pote je smaze a obnovi z JSON,
# znovu smaze a obnovi z XML. Po kazdem kroku vypise aktualni stav.

$ErrorActionPreference = 'Stop'

# Cesty k zaloham ulozim vedle skriptu.
$slozka   = $PSScriptRoot
if (-not $slozka) { $slozka = (Get-Location).Path }
$jsonFile = Join-Path $slozka 'aliasy.json'
$xmlFile  = Join-Path $slozka 'aliasy.clixml'

$nazvy = 'np', 'ct'

function Zobraz-Stav ($popis) {
    Write-Host ""
    Write-Host "== $popis ==" -ForegroundColor Cyan
    foreach ($n in $nazvy) {
        $a = Get-Alias -Name $n -ErrorAction SilentlyContinue
        if ($a) {
            Write-Host ("  {0} -> {1}" -f $a.Name, $a.Definition)
        } else {
            Write-Host ("  {0} -> (neexistuje)" -f $n) -ForegroundColor DarkGray
        }
    }
}

# 1) Vytvoreni aliasu.
New-Alias -Name np -Value notepad.exe -Scope Global -Force
New-Alias -Name ct -Value control.exe -Scope Global -Force
Zobraz-Stav 'Po vytvoreni aliasu'

# 2) Zaloha do JSON.
#    Ulozim jen nazev a definici, aby se dal alias spolehlive obnovit.
$zaloha = foreach ($n in $nazvy) {
    $a = Get-Alias -Name $n
    [PSCustomObject]@{ Name = $a.Name; Definition = $a.Definition }
}
$zaloha | ConvertTo-Json | Set-Content -Path $jsonFile -Encoding UTF8
Write-Host "`nZaloha JSON ulozena do: $jsonFile" -ForegroundColor Green

# 3) Zaloha do XML (Export-Clixml je nativni XML format PowerShellu).
$zaloha | Export-Clixml -Path $xmlFile
Write-Host "Zaloha XML ulozena do:  $xmlFile" -ForegroundColor Green

# 4) Smazani obou aliasu.
Remove-Item -Path ('Alias:\np', 'Alias:\ct') -Force
Zobraz-Stav 'Po smazani (pred obnovou z JSON)'

# 5) Obnova z JSON.
$zJson = Get-Content -Path $jsonFile -Raw | ConvertFrom-Json
foreach ($polozka in $zJson) {
    New-Alias -Name $polozka.Name -Value $polozka.Definition -Scope Global -Force
}
Zobraz-Stav 'Po obnove z JSON'

# 6) Opetovne smazani.
Remove-Item -Path ('Alias:\np', 'Alias:\ct') -Force
Zobraz-Stav 'Po druhem smazani (pred obnovou z XML)'

# 7) Obnova z XML.
$zXml = Import-Clixml -Path $xmlFile
foreach ($polozka in $zXml) {
    New-Alias -Name $polozka.Name -Value $polozka.Definition -Scope Global -Force
}
Zobraz-Stav 'Po obnove z XML'

Write-Host "`nHotovo. Aliasy np a ct byly zalohovany, smazany a obnoveny z JSON i XML." -ForegroundColor Green
