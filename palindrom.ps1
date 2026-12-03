# Uloha 4a: Overeni, zda je zadany text palindrom.
#
# Palindrom se cte stejne zleva i zprava. Pro porovnani se nehledi
# na velikost pismen, mezery, diakritiku ani interpunkci.
#
# Pouziti:
#   .\palindrom.ps1                       # spusti vestavene testy
#   .\palindrom.ps1 -Text "Kobyla ma maly bok"

param(
    [string]$Text
)

function Test-Palindrom {
    param([Parameter(Mandatory)][string]$Vstup)

    # 1) Vse na mala pismena.
    $s = $Vstup.ToLower()

    # 2) Odstraneni diakritiky prevodem na rozlozeny tvar (FormD)
    #    a vynechanim znacek (NonSpacingMark).
    $rozlozeny = $s.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = [System.Text.StringBuilder]::new()
    foreach ($ch in $rozlozeny.ToCharArray()) {
        $kat = [System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
        if ($kat -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($ch)
        }
    }
    $bezDiakritiky = $sb.ToString()

    # 3) Ponechani jen pismen a cislic (pryc mezery a interpunkce).
    $ocisteny = -join ($bezDiakritiky.ToCharArray() | Where-Object { [char]::IsLetterOrDigit($_) })

    # 4) Otoceni retezce.
    $pole = $ocisteny.ToCharArray()
    [array]::Reverse($pole)
    $obraceny = -join $pole

    return ($ocisteny -ceq $obraceny)
}

if ($PSBoundParameters.ContainsKey('Text')) {
    $je = Test-Palindrom -Vstup $Text
    if ($je) {
        Write-Host ("'{0}' JE palindrom." -f $Text) -ForegroundColor Green
    } else {
        Write-Host ("'{0}' NENI palindrom." -f $Text) -ForegroundColor Yellow
    }
    return
}

# Vestavene testy ze zadani.
$testy = @(
    'Jelenovi pivo nelej',
    'Kobyla má malý bok',
    'Kupředu udeř puk',
    'Dal kopat Ota poklad',
    'Toto není palindrom'
)

Write-Host "Test palindromu:" -ForegroundColor Cyan
foreach ($t in $testy) {
    $je = Test-Palindrom -Vstup $t
    $vysledek = if ($je) { 'JE palindrom' } else { 'NENI palindrom' }
    $barva    = if ($je) { 'Green' } else { 'Yellow' }
    Write-Host ("  {0,-24} -> {1}" -f $t, $vysledek) -ForegroundColor $barva
}
