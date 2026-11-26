# Mini firmware exposes device identity over HTTP and configuration over the
# authenticated WebRTC RPC channel used by the on-device dashboard.
function Get-JetKvmPlatform {
    param([string]$Address, [string]$Password)
    $uri = Get-JetKvmWebUri -Address $Address
    $request = @{ UseBasicParsing = $true; TimeoutSec = 3; MaximumRedirection = 0; ErrorAction = 'Stop' }
    $status = Invoke-RestMethod -Uri ([uri]::new($uri, '/device/status')) @request
    if ($status.isSetup -isnot [bool]) { throw "No JetKVM status response from $Address." }
    $sku = [string]$status.sku
    $family = 'Unknown'
    $model = switch ($sku) {
        'jetkvm-mini-ethernet' { $family = 'Mini'; 'JetKVM Mini (Ethernet)' }
        'jetkvm-mini-wireless' { $family = 'Mini'; 'JetKVM Mini W (Wi-Fi)' }
        'jetkvm-v2' { $family = 'LegacyCandidate'; 'JetKVM (full-size)' }
        default {
            $caps = $null
            $capUrl = [uri]::new($uri, '/device/capabilities')
            try { $caps = Invoke-RestMethod -Uri $capUrl @request } catch {
                if ([int]$_.Exception.Response.StatusCode -eq 401 -and $status.factoryResetPending -is [bool] -and $Password) {
                    $session = New-JetKvmMiniWebSession $uri $Password
                    $caps = Invoke-RestMethod -Uri $capUrl -WebSession $session @request
                }
            }
            if ($caps.platform -eq 'esp32-p4') { $family = 'Mini'; 'JetKVM Mini (variant unconfirmed)' }
            elseif ($status.factoryResetPending -is [bool]) { $family = 'NeedsIdentity'; 'JetKVM (model unconfirmed)' }
            elseif (!$sku -and !$caps.platform) { $family = 'LegacyCandidate'; 'JetKVM (verify over SSH)' }
            else { "Unrecognized JetKVM ($sku)" }
        }
    }
    [pscustomobject]@{ Family = $family; Model = $model; Sku = $sku; IsSetup = $status.isSetup; Uri = $uri }
}

function New-JetKvmMiniWebSession {
    param([uri]$Uri, [string]$Password)
    $session = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    $body = @{ password = $Password } | ConvertTo-Json -Compress
    $null = Invoke-WebRequest -Uri ([uri]::new($Uri, '/auth/login-local')) -WebSession $session -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 0 -ErrorAction Stop -Method Post -Body $body -ContentType 'application/json; charset=utf-8'
    return $session
}

function Get-JetKvmMiniDiagnostics {
    param($Device, [string]$Password)
    Add-Type -AssemblyName System.IO.Compression
    $options = @{ UseBasicParsing = $true; TimeoutSec = 12; MaximumRedirection = 0; ErrorAction = 'Stop' }
    $url = [uri]::new($Device.Uri, '/diagnostics')
    try { $response = Invoke-WebRequest -Uri $url @options }
    catch {
        if ([int]$_.Exception.Response.StatusCode -ne 401) { throw }
        if (!$Password) { throw 'Enter the local Web UI password on Setup to read Mini diagnostics.' }
        $session = New-JetKvmMiniWebSession $Device.Uri $Password
        $response = Invoke-WebRequest -Uri $url -WebSession $session @options
    }
    $zip = [IO.Compression.ZipArchive]::new($response.RawContentStream, [IO.Compression.ZipArchiveMode]::Read)
    try {
        $entry = $zip.GetEntry('diagnostics.json')
        if (!$entry -or $entry.Length -gt 1MB) { throw 'Unexpected Mini diagnostics archive.' }
        $reader = [IO.StreamReader]::new($entry.Open())
        try { $data = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
        if (!$data.firmware.version -or !$data.memory) { throw 'Incomplete Mini diagnostics.' }
        return $data
    } finally { $zip.Dispose(); $response.RawContentStream.Dispose() }
}

function Invoke-JetFuelBrowserScript {
    param($Browser, [string]$Script)
    $task = $Browser.ExecuteScriptAsync($Script)
    $deadline = [DateTime]::UtcNow.AddSeconds(5)
    while (!$task.IsCompleted) {
        if ([DateTime]::UtcNow -gt $deadline) { throw 'The embedded browser stopped responding.' }
        [Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 25
    }
    return $task.GetAwaiter().GetResult()
}

function Invoke-JetKvmMiniRpc {
    param($Browser, [uri]$Uri, [string]$Method, [hashtable]$Parameters = @{})
    $origin = ConvertTo-Json $Uri.GetLeftPart([UriPartial]::Authority) -Compress
    $request = ConvertTo-Json @{ method = $Method; params = $Parameters } -Depth 10 -Compress
    $slot = 'jetfuel_' + [guid]::NewGuid().ToString('N')
    # ExecuteScriptAsync serializes its immediate result. Collect the RPC reply
    # separately so a navigation, timeout, or missing reply cannot mean success.
    $script = @"
(() => {
  if (location.origin !== $origin) return false;
  const hooks = window.__kvmTestHooks;
  if (!hooks?.isWebRTCConnected?.() || !hooks.isHidRpcReady?.()) return false;
  const request = $request;
  hooks.sendJsonRpc(request.method, request.params, reply => { window['$slot'] = reply; }, 10000);
  return true;
})()
"@
    if ((Invoke-JetFuelBrowserScript $Browser $script) -ne 'true') {
        throw 'Open this Mini in the JetFUEL Web UI tab, finish setup or sign in, wait for the KVM session to connect, then retry.'
    }
    $poll = "(() => { if (location.origin !== $origin) return null; const r = window['$slot']; delete window['$slot']; return r; })()"
    $deadline = [DateTime]::UtcNow.AddSeconds(12)
    do {
        $json = Invoke-JetFuelBrowserScript $Browser $poll
        if ($json -and $json -ne 'null') {
            $reply = $json | ConvertFrom-Json
            if ($reply.error) { throw "Mini RPC $Method failed: $($reply.error.message)" }
            if (!$reply.PSObject.Properties['result']) { throw "Incomplete Mini RPC reply for $Method." }
            return $reply.result
        }
        [Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 80
    } while ([DateTime]::UtcNow -lt $deadline)
    throw "No acknowledgement for $Method. Check the Mini state before retrying."
}

function Set-JetKvmMiniHostname {
    param([scriptblock]$Rpc, [string]$Name)
    Assert-TailscaleHostname -Value $Name
    $settings = & $Rpc 'getNetworkSettings' @{}
    if (!$settings.hostname -or $settings.ipv4_mode -notin @('dhcp', 'static')) { throw 'Mini network settings unavailable.' }
    if ($settings.hostname -ceq $Name) { return }
    # The firmware requires the current IPv4 mode and static settings on write.
    $settings.hostname = $Name
    $saved = & $Rpc 'setNetworkSettings' @{ settings = $settings }
    if ($saved.hostname -cne $Name) { throw 'Mini did not confirm the requested hostname.' }
}

function Get-JetKvmMiniTailnetState {
    param($Status)
    if (!$Status.PSObject.Properties['backendState']) { throw 'Incomplete Mini Tailscale status.' }
    $health = @($Status.health | Where-Object { $_ })
    $ip = $Status.self.tailscaleIPs | Select-Object -First 1
    $state = [string]$Status.backendState
    if ($Status.running -and $Status.loggedIn -and $ip) { $state = 'Connected' }
    if ($health.Count) { $state += ' with warnings' }
    [pscustomobject]@{ State = $state; Address = $ip; Health = $health; LoginUrl = $Status.authURL }
}
