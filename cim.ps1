# Uloha 5: Reseni pomoci CIM rozhrani.
#
#   5a) Vlastnosti tridy pro spravu tiskaren + zmena umisteni faxu.
#   5b) Zjisteni a pripadne prejmenovani popisku disku C: na "System".
#   5c) Vypis nepouzitych (nikdy neprihlasenych) a uzamcenych uctu
#       a porovnani CIM reseni s beznym prikazem PowerShellu.
#
# Spoustet ve Windows PowerShellu / PowerShellu 7 na Windows.
# Zapis (zmeny) vyzaduje spusteni jako Spravce.
# Skript nic nemeni bez parametru -Proved; ve vychozim stavu jen vypisuje.

param(
    [switch]$Proved   # povoli zapisove operace (zmena faxu, prejmenovani disku)
)

$ErrorActionPreference = 'Stop'

function Nadpis ($t) { Write-Host "`n=== $t ===" -ForegroundColor Cyan }

# ---------------------------------------------------------------------------
# 5a) Trida pro spravu tiskaren: Win32_Printer. Zjisteni jejich vlastnosti.
# ---------------------------------------------------------------------------
Nadpis '5a) Vlastnosti tridy Win32_Printer'

# Vypis definice tridy a jejich vlastnosti (nazev + datovy typ).
$tridaTiskarny = Get-CimClass -ClassName Win32_Printer
$tridaTiskarny.CimClassProperties |
    Select-Object Name, CimType |
    Sort-Object Name |
    Format-Table -AutoSize

Write-Host "Aktualni tiskarny a jejich umisteni (vlastnost Location):"
Get-CimInstance -ClassName Win32_Printer |
    Select-Object Name, Location, Default, PortName |
    Format-Table -AutoSize

# Zmena umisteni (Location) faxu. Fax je tiskarna, jejiz nazev obsahuje "Fax".
$fax = Get-CimInstance -ClassName Win32_Printer |
    Where-Object { $_.Name -match 'Fax' } |
    Select-Object -First 1

if ($null -eq $fax) {
    Write-Host "Fax nebyl na tomto pocitaci nalezen (ocekavana tiskarna 'Fax')." -ForegroundColor Yellow
} else {
    Write-Host ("Nalezen fax: {0}, soucasne umisteni: '{1}'" -f $fax.Name, $fax.Location)
    if ($Proved) {
        Set-CimInstance -InputObject $fax -Property @{ Location = 'Serverovna A, 1. patro' }
        $faxPo = Get-CimInstance -ClassName Win32_Printer -Filter ("Name='{0}'" -f $fax.Name)
        Write-Host ("Nove umisteni faxu: '{0}'" -f $faxPo.Location) -ForegroundColor Green
    } else {
        Write-Host "  (zmena umisteni faxu se provede pri spusteni s parametrem -Proved)" -ForegroundColor DarkGray
    }
}

# ---------------------------------------------------------------------------
# 5b) Popisek (VolumeName) disku C: a jeho prejmenovani na "System".
# ---------------------------------------------------------------------------
Nadpis '5b) Popisek disku C:'

$diskC = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
Write-Host ("Disk C: se aktualne jmenuje: '{0}'" -f $diskC.VolumeName)

if ($diskC.VolumeName -ne 'System') {
    if ($Proved) {
        Set-CimInstance -InputObject $diskC -Property @{ VolumeName = 'System' }
        $diskCpo = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
        Write-Host ("Disk C: byl prejmenovan na: '{0}'" -f $diskCpo.VolumeName) -ForegroundColor Green
    } else {
        Write-Host "  Popisek neni 'System'; prejmenovani se provede s parametrem -Proved." -ForegroundColor DarkGray
    }
} else {
    Write-Host "Popisek uz je 'System', neni treba nic menit." -ForegroundColor Green
}

# ---------------------------------------------------------------------------
# 5c) Nepouzite a uzamcene ucty: reseni pres CIM i pres bezny prikaz.
# ---------------------------------------------------------------------------
Nadpis '5c-CIM) Uzamcene ucty (Win32_UserAccount, lokalni)'

# Uzamcene ucty: vlastnost Lockout tridy Win32_UserAccount.
$cimUcty = Get-CimInstance -ClassName Win32_UserAccount -Filter "LocalAccount=True"
$cimUzamcene = $cimUcty | Where-Object { $_.Lockout -eq $true }
if ($cimUzamcene) {
    $cimUzamcene | Select-Object Name, Lockout, Disabled | Format-Table -AutoSize
} else {
    Write-Host "Zadny lokalni ucet neni uzamceny." -ForegroundColor Green
}

Nadpis '5c-CIM) Nikdy neprihlasene ucty (Win32_NetworkLoginProfile)'

# Nepouzity ucet = nikdy se neprihlasil -> prazdne LastLogon.
# Win32_NetworkLoginProfile eviduje profily; chybejici/nulove LastLogon
# znaci, ze se uzivatel nikdy neprihlasil.
$profily = Get-CimInstance -ClassName Win32_NetworkLoginProfile
$nikdyPrihlaseni = $profily | Where-Object { -not $_.LastLogon -or $_.LastLogon.Year -le 1601 }
if ($nikdyPrihlaseni) {
    $nikdyPrihlaseni | Select-Object Name, LastLogon | Format-Table -AutoSize
} else {
    Write-Host "Vsechny evidovane profily maji zaznam o prihlaseni." -ForegroundColor Green
}

Nadpis '5c-PowerShell) Porovnani beznymi prikazy pro uctu (Get-LocalUser)'

# Bezny prikaz PowerShellu pro lokalni ucty: Get-LocalUser.
# LastLogon = $null znaci ucet, ke kteremu se nikdo nikdy neprihlasil.
if (Get-Command Get-LocalUser -ErrorAction SilentlyContinue) {
    $lokalni = Get-LocalUser
    Write-Host "Nikdy neprihlasene ucty (Get-LocalUser, LastLogon je prazdne):"
    $lokalni | Where-Object { $null -eq $_.LastLogon } |
        Select-Object Name, Enabled, LastLogon | Format-Table -AutoSize

    # Get-LocalUser neukazuje stav zamknuti primo; pro porovnani pouziji
    # vystup prikazu 'net user', ktery u uctu uvadi "Account active" a zamknuti.
    Write-Host "Stav zamknuti uctu (net user) pro porovnani s CIM vlastnosti Lockout:"
    foreach ($u in $lokalni) {
        $info = net user $u.Name 2>$null | Select-String 'Account active|Account locked|Ucet je aktivni|Ucet je uzamcen'
        Write-Host ("  {0}: {1}" -f $u.Name, ($info -join '; '))
    }
} else {
    Write-Host "Modul Get-LocalUser neni dostupny (napr. na starsim systemu)." -ForegroundColor Yellow
}

Write-Host "`nPorovnani: CIM (Win32_UserAccount.Lockout, Win32_NetworkLoginProfile.LastLogon)"
Write-Host "poskytuje stejnou informaci jako bezny prikaz Get-LocalUser (LastLogon)"
Write-Host "a doplnkove 'net user'. CIM umoznuje dotaz i vzdalene a filtrovat na urovni dotazu."
