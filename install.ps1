# Installs CourseFlix on Windows, or updates it:
#   irm https://raw.githubusercontent.com/TheTahsinShahriar/CourseFlix-Releases/main/install.ps1 | iex
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue' # Its bar makes downloads slow in old versions of PowerShell
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $app = (Invoke-RestMethod 'https://github.com/TheTahsinShahriar/CourseFlix-Releases/releases/latest/download/apps.json')
    if ($app -is [string]) { $app = $app | ConvertFrom-Json }
    $folder = Join-Path ([IO.Path]::GetTempPath()) ('courseflix-' + [guid]::NewGuid())
    New-Item -ItemType Directory $folder | Out-Null
    try {
        $setup = Join-Path $folder 'CourseFlix-Setup.exe'
        Write-Host "Downloading CourseFlix $($app.version)..."
        Invoke-WebRequest $app.windows.url -OutFile $setup -UseBasicParsing
        if ((Get-FileHash $setup -Algorithm SHA256).Hash -ne $app.windows.sha256) { throw 'The download is damaged. Run the command again.' }
        Write-Host 'Installing...'
        $done = Start-Process $setup -ArgumentList '/S' -Wait -PassThru
        if ($done.ExitCode -ne 0) { throw 'CourseFlix could not be installed. Close it if it is open, then run the command again.' }
        Write-Host 'Done. CourseFlix is in the Start menu.'
    } finally {
        Remove-Item $folder -Recurse -Force -ErrorAction SilentlyContinue
    }
}
