# Uloha 6: PowerShell providers.
#
#   6a) Co nejpodrobnejsi seznam nainstalovaneho softwaru z alespon 3 ruznych
#       zdroju, BEZ pouziti rozhrani WMI/CIM. Vse spojit a odstranit duplicity.
#   6b) Zjisteni, zda je pred prihlasenim uzivatele zapnuty NumLock,
#       a pripadne zapnuti.
#
# Spoustet ve Windows PowerShellu / PowerShellu 7 na Windows.
# Zmena NumLocku pro prihlasovaci obrazovku vyzaduje spusteni jako Spravce.

param(
    [switch]$Proved   # povoli zapis nastaveni NumLock
)

$ErrorActionPreference = 'Stop'
function Nadpis ($t) { Write-Host "`n=== $t ===" -ForegroundColor Cyan }

# ===========================================================================
# 6a) Seznam nainstalovaneho softwaru ze 3 zdroju pres providery (bez WMI/CIM)
# ===========================================================================
Nadpis '6a) Nainstalovany software (3 zdroje, bez WMI/CIM)'

$seznam = [System.Collections.Generic.List[object]]::new()

# --- Zdroj 1: Registry provider, 64bitove aplikace (HKLM). ---
$cesta1 = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
Get-ItemProperty -Path $cesta1 -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName } |
    ForEach-Object {
        $seznam.Add([PSCustomObject]@{
            Nazev  = $_.DisplayName.Trim()
            Verze  = $_.DisplayVersion
            Vydavatel = $_.Publisher
            Zdroj  = 'Registry HKLM (64bit)'
        })
    }

# --- Zdroj 2: Registry provider, 32bitove aplikace (HKLM Wow6432Node). ---
$cesta2 = 'HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
Get-ItemProperty -Path $cesta2 -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName } |
    ForEach-Object {
        $seznam.Add([PSCustomObject]@{
            Nazev  = $_.DisplayName.Trim()
            Verze  = $_.DisplayVersion
            Vydavatel = $_.Publisher
            Zdroj  = 'Registry HKLM (32bit)'
        })
    }

# --- Zdroj 3: Registry provider, aplikace aktualniho uzivatele (HKCU). ---
$cesta3 = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
Get-ItemProperty -Path $cesta3 -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName } |
    ForEach-Object {
        $seznam.Add([PSCustomObject]@{
            Nazev  = $_.DisplayName.Trim()
            Verze  = $_.DisplayVersion
            Vydavatel = $_.Publisher
            Zdroj  = 'Registry HKCU'
        })
    }

# --- Zdroj 4 (doplnkovy): PackageManagement (Get-Package), stale bez WMI/CIM. ---
if (Get-Command Get-Package -ErrorAction SilentlyContinue) {
    try {
        Get-Package -ErrorAction SilentlyContinue |
            ForEach-Object {
                $seznam.Add([PSCustomObject]@{
                    Nazev  = ($_.Name).Trim()
                    Verze  = $_.Version
                    Vydavatel = $_.Source
                    Zdroj  = 'Get-Package'
                })
            }
    } catch { }
}

# Spojeni vsech zdroju a odstraneni duplicit podle nazvu (a verze).
$bezDuplicit = $seznam |
    Sort-Object Nazev, Verze |
    Group-Object Nazev |
    ForEach-Object { $_.Group | Select-Object -First 1 }

Write-Host ("Celkem nalezeno zaznamu: {0}, po odstraneni duplicit: {1}" -f $seznam.Count, @($bezDuplicit).Count)
$bezDuplicit |
    Sort-Object Nazev |
    Select-Object Nazev, Verze, Vydavatel, Zdroj |
    Format-Table -AutoSize

# ===========================================================================
# 6b) NumLock pred prihlasenim uzivatele.
# ===========================================================================
Nadpis '6b) NumLock pred prihlasenim uzivatele'

# Pri prihlasovaci obrazovce plati profil vychoziho uzivatele: HKU\.DEFAULT.
# Hodnota InitialKeyboardIndicators v Control Panel\Keyboard urcuje stav klaves.
# Bit s hodnotou 2 znamena zapnuty NumLock (napr. "2" nebo "2147483650").
$klic = 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard'
$aktualni = (Get-ItemProperty -Path $klic -Name InitialKeyboardIndicators -ErrorAction SilentlyContinue).InitialKeyboardIndicators

Write-Host ("Hodnota InitialKeyboardIndicators: '{0}'" -f $aktualni)

# Zjisteni, zda je NumLock zapnuty (nejnizsi bit s hodnotou 2).
$cislo = 0
[void][int]::TryParse(($aktualni -as [string]), [ref]$cislo)
$numlockZapnuty = ($cislo -band 2) -eq 2

if ($numlockZapnuty) {
    Write-Host "NumLock je pred prihlasenim ZAPNUTY. Neni treba nic menit." -ForegroundColor Green
} else {
    Write-Host "NumLock je pred prihlasenim VYPNUTY." -ForegroundColor Yellow
    if ($Proved) {
        # Zachovam ostatni bity (Caps/Scroll) a pridam bit 2 pro NumLock.
        $nova = ($cislo -bor 2).ToString()
        Set-ItemProperty -Path $klic -Name InitialKeyboardIndicators -Value $nova
        Write-Host ("NumLock zapnut, nova hodnota: '{0}'. Projevi se pri pristim prihlaseni." -f $nova) -ForegroundColor Green
    } else {
        Write-Host "  (zapnuti se provede pri spusteni s parametrem -Proved jako Spravce)" -ForegroundColor DarkGray
    }
}
