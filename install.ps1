# Installs CourseFlix on Windows, or updates it:
#   irm https://courseflix.tgclasses.com/app-files/install.ps1 | iex
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue' # Its bar makes downloads slow in old versions of PowerShell
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $app = (Invoke-RestMethod 'https://courseflix.tgclasses.com/app-files/apps.json')
    if ($app -is [string]) { $app = $app | ConvertFrom-Json }
    $isNew = -not (Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\CourseFlix')
    $folder = Join-Path ([IO.Path]::GetTempPath()) ('courseflix-' + [guid]::NewGuid())
    New-Item -ItemType Directory $folder | Out-Null
    try {
        $setup = Join-Path $folder 'CourseFlix-Setup.exe'
        Write-Host "Downloading CourseFlix $($app.version)..."
        Invoke-WebRequest 'https://courseflix.tgclasses.com/app-files/latest/CourseFlix-Setup.exe' -OutFile $setup -UseBasicParsing
        if ((Get-FileHash $setup -Algorithm SHA256).Hash -ne $app.windows.sha256) { throw 'The download is damaged. Run the command again.' }
        $webview = 'Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}'
        $hasWebview = "HKLM:\SOFTWARE\WOW6432Node\$webview", "HKCU:\Software\$webview" | Where-Object { (Get-ItemProperty $_ -ErrorAction SilentlyContinue).pv }
        if ($hasWebview) { Write-Host 'Installing...' }
        else { Write-Host 'Installing, also Microsoft Edge WebView2, which is missing here. This can take a few minutes...' }
        $done = Start-Process $setup -ArgumentList '/S' -Wait -PassThru
        if ($done.ExitCode -ne 0) { throw 'CourseFlix could not be installed. Close it if it is open, then run the command again.' }
        Write-Host 'Done. CourseFlix is in the Start menu.'
        # An update asks nothing
        if ($isNew) {
            $answer = 'n'
            try { $answer = Read-Host 'Put it on the desktop too? [Y/n]' } catch { } # Nobody is there to answer
            if ($answer -notmatch '^\s*n') {
                $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'CourseFlix.lnk'))
                $link.TargetPath = Join-Path $env:LOCALAPPDATA 'Programs\CourseFlix\courseflix.exe'
                $link.Save()
            }
            # Windows lets no program do this by itself
            Write-Host 'To keep it on the taskbar, right-click its icon there while it is open, then choose "Pin to taskbar".'
        }
    } finally {
        Remove-Item $folder -Recurse -Force -ErrorAction SilentlyContinue
    }
}
