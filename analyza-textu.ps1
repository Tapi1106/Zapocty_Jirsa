# Uloha 4b: Rozbor textu zadaneho v terminalu.
#
# Vypise:
#   - pocet znaku s mezerami,
#   - pocet znaku bez mezer,
#   - pocet samohlasek (vcetne ceske diakritiky),
#   - pocet slov.
#
# Pouziti:
#   .\analyza-textu.ps1                 # text zada uzivatel v terminalu
#   .\analyza-textu.ps1 -Text "..."    # text jako parametr
#   .\analyza-textu.ps1 -Test          # kontrolni text ze zadani

param(
    [string]$Text,
    [switch]$Test
)

$kontrolniText = 'Lewis Powell působil jako právník specializující se na tabákový průmysl ve společnosti Philip Morris. Byl pověřen, aby pro Americkou obchodní komoru vypracoval důvěrný dokument s cílem obnovit a rozšířit vliv korporací.'

if ($Test) {
    $Text = $kontrolniText
} elseif (-not $PSBoundParameters.ContainsKey('Text')) {
    $Text = Read-Host 'Zadej text'
}

# Znaky.
$znakuSMezerami = $Text.Length
$znakuBezMezer  = ($Text -replace '\s', '').Length

# Samohlasky: kratke i dlouhe, vcetne y/ý a e s hackem.
$samohlasky = 'aeiouyáéíóúůýě'
$pocetSamohlasek = 0
foreach ($ch in $Text.ToLower().ToCharArray()) {
    if ($samohlasky.IndexOf($ch) -ge 0) { $pocetSamohlasek++ }
}

# Slova: posloupnosti oddelene bilymi znaky.
$slova = $Text -split '\s+' | Where-Object { $_ -ne '' }
$pocetSlov = $slova.Count

Write-Host ""
Write-Host "Rozbor textu:" -ForegroundColor Cyan
Write-Host ("  Pocet znaku s mezerami : {0}" -f $znakuSMezerami)
Write-Host ("  Pocet znaku bez mezer  : {0}" -f $znakuBezMezer)
Write-Host ("  Pocet samohlasek       : {0}" -f $pocetSamohlasek)
Write-Host ("  Pocet slov             : {0}" -f $pocetSlov)
