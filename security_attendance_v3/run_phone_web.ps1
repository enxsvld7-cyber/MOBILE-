param(
    [string]$LanIp,
    [ValidateRange(1, 65535)][int]$Port = 8080
)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    if (!$LanIp) {
        $route = Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' |
            Sort-Object { $_.RouteMetric + $_.InterfaceMetric } | Select-Object -First 1
        if (!$route) { throw 'Use -LanIp with the Wi-Fi IPv4 address shown by ipconfig.' }
        $LanIp = Get-NetIPAddress -InterfaceIndex $route.InterfaceIndex -AddressFamily IPv4 |
            Where-Object { $_.AddressState -eq 'Preferred' -and $_.IPAddress -notlike '169.254.*' } |
            Select-Object -First 1 -ExpandProperty IPAddress
    }
    $address = [System.Net.IPAddress]::None
    if (![System.Net.IPAddress]::TryParse($LanIp, [ref]$address) -or
        $address.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork -or
        [System.Net.IPAddress]::IsLoopback($address)) {
        throw 'Supply the Wi-Fi IPv4 address with -LanIp.'
    }
    $url = "http://${LanIp}:$Port/"
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Flutter dependencies could not be resolved.' }
    dart run tool/phone_qr.dart $url
    if ($LASTEXITCODE -ne 0) { throw 'Unable to create the QR code.' }
    Write-Host "Phone URL: $url"
    Write-Host 'Scan after Flutter reports that the web server is ready. Keep this terminal open.'
    try {
        Start-Process -FilePath (Resolve-Path '.dart_tool/phone-qr.svg').Path
    } catch {
        Write-Host 'Open .dart_tool/phone-qr.svg to display the QR code.'
    }
    flutter run -d web-server --release --no-web-resources-cdn --web-hostname 0.0.0.0 --web-port $Port
} finally {
    Pop-Location
}
