$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $hostPath = '卡牌战斗\host'
    $sdk = 'runtime/WebView2'
    if (!(Test-Path "$sdk/lib/net462/Microsoft.Web.WebView2.Core.dll")) {
        Invoke-WebRequest 'https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/1.0.2903.40/microsoft.web.webview2.1.0.2903.40.nupkg' -OutFile runtime/WebView2.zip
        Expand-Archive runtime/WebView2.zip $sdk -Force
    }
    New-Item -ItemType Directory -Path $hostPath -Force | Out-Null
    Copy-Item "$sdk/lib/net462/Microsoft.Web.WebView2.Core.dll","$sdk/lib/net462/Microsoft.Web.WebView2.WinForms.dll","$sdk/runtimes/win-x64/native/WebView2Loader.dll","$sdk/LICENSE.txt","$sdk/NOTICE.txt" $hostPath -Force
    & "$env:SystemRoot/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /target:winexe /platform:x64 "/out:$hostPath\Table.exe" "/r:$hostPath\Microsoft.Web.WebView2.Core.dll" "/r:$hostPath\Microsoft.Web.WebView2.WinForms.dll" card_host\Table.cs
    if ($LASTEXITCODE) { throw 'WebView2 host build failed' }
} finally { Pop-Location }

