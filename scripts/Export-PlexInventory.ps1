[CmdletBinding()]
param(
    [switch]$PlexOnly,
    [uri]$PlexUri,
    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

if (-not $PlexUri) {
    if ($PlexOnly) {
        throw 'Specify -PlexUri with -PlexOnly.'
    }
    $PlexUri = [uri]'http://127.0.0.1:32400'
}

if (-not $PlexUri.IsAbsoluteUri -or $PlexUri.Scheme -notin @('http', 'https') -or
    $PlexUri.UserInfo -or $PlexUri.Query -or $PlexUri.Fragment -or $PlexUri.AbsolutePath -ne '/') {
    throw 'Use an HTTP or HTTPS server base address with no credentials, path, query, or fragment.'
}
if (-not $PlexOnly -and -not $PlexUri.IsLoopback) {
    throw 'Use -PlexOnly for a remote Plex server. A host inventory must use a loopback address.'
}
if (-not $PlexOnly -and $env:OS -ne 'Windows_NT') {
    throw 'Host inventory requires Windows. Use -PlexOnly to check another Plex server.'
}
if (-not $OutputPath) {
    $OutputPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'out/inventory.local.json'
}

$warnings = [System.Collections.Generic.List[string]]::new()

function Read-InventoryClass {
    param([string]$ClassName, [string[]]$Properties)

    try {
        Get-CimInstance -ClassName $ClassName -Property $Properties -OperationTimeoutSec 5 |
            Select-Object -Property $Properties
    } catch {
        $warnings.Add("Could not read $ClassName.")
    }
}

$inventory = [ordered]@{
    schema_version = 1
    captured_at_utc = [DateTime]::UtcNow.ToString('o')
    scope = if ($PlexOnly) { 'plex_only' } else { 'windows_host' }
    host = $null
    hardware = $null
    storage = $null
    plex = [ordered]@{ reachable = $false; version = $null; claimed = $null }
    warnings = $warnings
}

if (-not $PlexOnly) {
    $inventory.host = [ordered]@{
        name = [Environment]::MachineName
        os = Read-InventoryClass Win32_OperatingSystem @('Caption', 'Version', 'BuildNumber', 'OSArchitecture')
    }
    $inventory.hardware = [ordered]@{
        system = Read-InventoryClass Win32_ComputerSystem @('Manufacturer', 'Model', 'TotalPhysicalMemory')
        processors = @(Read-InventoryClass Win32_Processor @('Name', 'NumberOfCores', 'NumberOfLogicalProcessors'))
        display_adapters = @(Read-InventoryClass Win32_VideoController @('Name'))
    }
    $inventory.storage = [ordered]@{
        disks = @(Read-InventoryClass Win32_DiskDrive @('Index', 'Model', 'Size', 'InterfaceType'))
        drive_letters = @(Read-InventoryClass Win32_LogicalDisk @('DeviceID', 'DriveType', 'FileSystem', 'Size', 'FreeSpace'))
    }
}

try {
    $identityUri = [uri]::new($PlexUri, '/identity')
    $response = Invoke-WebRequest -Uri $identityUri -UseBasicParsing -TimeoutSec 5 -MaximumRedirection 0
    $identity = ([xml]$response.Content).DocumentElement
    if ($identity.LocalName -ne 'MediaContainer' -or -not $identity.GetAttribute('version')) {
        throw 'Response did not include a Plex identity.'
    }

    $inventory.plex.reachable = $true
    $inventory.plex.version = $identity.GetAttribute('version')
    switch ($identity.GetAttribute('claimed')) {
        '0' { $inventory.plex.claimed = $false }
        '1' { $inventory.plex.claimed = $true }
    }
} catch {
    $warnings.Add('Could not verify Plex through the identity endpoint.')
}

$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
[void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
$json = $inventory | ConvertTo-Json -Depth 8
[IO.File]::WriteAllText($destination, $json + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
Write-Output $destination
