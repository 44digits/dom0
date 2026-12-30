<#
.SYNOPSIS
    Sets the static network settings of a Windows qube and maps the shared drive.

.DESCRIPTION
    Set-QubesNetwork.ps1
    Date: 2026.12.30

    For Windows qubes without Qubes Windows Tools, whose net qube is
    windows-support. Asks for administrator rights, then sets the address, gateway
    and DNS servers. After that it maps the share on windows-support to a drive,
    asking for the share's password, which Windows then remembers.

    Both addresses come from dom0:
        qvm-prefs <windows qube> ip
        qvm-prefs windows-support ip

    The old settings are saved in C:\ProgramData\Qubes first. Safe to run again.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File Set-QubesNetwork.ps1 -Address 10.137.0.39 -Gateway 10.137.0.50
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ipaddress]$Address,
    [Parameter(Mandatory = $true)][ipaddress]$Gateway,
    [ipaddress[]]$Dns = @('10.139.1.1', '10.139.1.2'),  # Qubes' own DNS addresses
    [ValidateRange(8, 30)][int]$PrefixLength = 16,      # covers every 10.137.x.x qube
    [string]$InterfaceAlias = '',                       # needed only with several adapters
    [string]$ShareName = 'windows',
    [string]$ShareUser = 'user',
    [ValidatePattern('^[D-Zd-z]?$')][string]$DriveLetter = 'S',  # '' maps no drive
    [switch]$NetworkOnly                                # used by the administrator half
)

$ErrorActionPreference = 'Stop'

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# The adapter to configure: the named one, or the only one that is connected
function Get-QubesAdapter {
    if ($InterfaceAlias) { return Get-NetAdapter -Name $InterfaceAlias }
    $adapters = @(Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' })
    if ($adapters.Count -ne 1) {
        Get-NetAdapter | Format-Table Name, Status, InterfaceDescription | Out-Host
        throw "Found $($adapters.Count) connected adapters, expected 1. Use -InterfaceAlias."
    }
    return $adapters[0]
}

function Set-StaticNetwork {
    $adapter = Get-QubesAdapter
    $index = $adapter.ifIndex

    $folder = Join-Path $env:ProgramData 'Qubes'
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $saved = Join-Path $folder ('network-{0:yyyyMMdd-HHmmss}.txt' -f (Get-Date))
    ipconfig /all | Out-File $saved
    Write-Host "Old settings saved in $saved"

    Write-Host "Setting $($adapter.Name): $Address/$PrefixLength, gateway $Gateway"
    Set-NetIPInterface -InterfaceIndex $index -AddressFamily IPv4 -Dhcp Disabled
    # Cleared in both stores, or an old address or gateway comes back after a restart
    foreach ($store in 'ActiveStore', 'PersistentStore') {
        Get-NetRoute -InterfaceIndex $index -DestinationPrefix '0.0.0.0/0' `
            -PolicyStore $store -ErrorAction SilentlyContinue |
            Remove-NetRoute -Confirm:$false -ErrorAction SilentlyContinue
        Get-NetIPAddress -InterfaceIndex $index -AddressFamily IPv4 `
            -PolicyStore $store -ErrorAction SilentlyContinue |
            Remove-NetIPAddress -Confirm:$false -ErrorAction SilentlyContinue
    }
    New-NetIPAddress -InterfaceIndex $index -IPAddress $Address.IPAddressToString `
        -PrefixLength $PrefixLength -DefaultGateway $Gateway.IPAddressToString | Out-Null
    Set-DnsClientServerAddress -InterfaceIndex $index `
        -ServerAddresses ($Dns | ForEach-Object { $_.IPAddressToString })
}

# True once windows-support answers on the file sharing port
function Wait-Share {
    foreach ($attempt in 1..10) {
        if (Test-NetConnection $Gateway.IPAddressToString -Port 445 `
                -InformationLevel Quiet -WarningAction SilentlyContinue) { return $true }
        Start-Sleep -Seconds 2
    }
    return $false
}

function Connect-Share {
    $server = $Gateway.IPAddressToString
    $drive = "$($DriveLetter.ToUpper()):"
    $share = "\\$server\$ShareName"

    if (Test-Path "$drive\") {
        Write-Host "$drive is already in use; no drive was mapped"
        return
    }
    Write-Host "Mapping $drive to $share. Enter the share's password:"
    cmdkey "/add:$server" "/user:$ShareUser" /pass
    net use $drive $share /persistent:yes
    if ($LASTEXITCODE -ne 0) { throw "Could not map $drive to $share" }
}

if ($NetworkOnly) {
    if (-not (Test-Administrator)) { throw 'This part needs administrator rights.' }
    try {
        Set-StaticNetwork
    } catch {
        Write-Host "ERROR: $_" -ForegroundColor Red
        Read-Host 'Press Enter to close'
        exit 1
    }
    exit 0
}

# The administrator half runs from a local copy: an administrator session does
# not share this session's connection to the network share.
$copy = Join-Path $env:TEMP 'Set-QubesNetwork.ps1'
if ($PSCommandPath -ne $copy) { Copy-Item -Force $PSCommandPath $copy }
$arguments = @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command',
    ('"& ''{0}'' -NetworkOnly -Address {1} -Gateway {2} -Dns {3} -PrefixLength {4} -InterfaceAlias ''{5}''; exit $LASTEXITCODE"' -f
        $copy.Replace("'", "''"), $Address, $Gateway, ($Dns -join ','), $PrefixLength,
        $InterfaceAlias.Replace("'", "''"))
)
$process = Start-Process powershell.exe -Verb RunAs -Wait -PassThru -ArgumentList $arguments
if ($process.ExitCode -ne 0) { throw 'The network settings were not completed.' }

if (-not (Wait-Share)) {
    throw "Settings applied, but $Gateway does not answer on port 445. Is windows-support this qube's net qube?"
}
Write-Host 'Network: connected to windows-support'
if ($DriveLetter) { Connect-Share }
Write-Host 'Done.'
