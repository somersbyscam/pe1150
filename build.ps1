$ErrorActionPreference = 'Stop'
if (!$args.Count -or ($args | Where-Object { $_ -in '-h','--help','-?','/?','/h','help' })) {
@'
[synonim]
.\build.ps1 -a original.apk [-p platform] [-o directory] [options...]
-a, --apk       > original 1.1.5.0 APK
-o, --output    > release output directory
                  default > build/<platform>
-p, --platform  > build platform
                  default > win-x64
                  options > windows: win-x64, win-x86
                            android: android-armv8, android-armv7, android-armv6, android-armv5, android-x64, android-x86
    --package   > android package id
                  default > from apk
    --minsdk    > minimum android api
                  default > 23 (9 for armv5/v6)
    --targetsdk > target android api
                  default > 35 (armv5/v6: 24 for min API 9-13, 27 for 14+)
-?, -h, --help  > get help
missing tools are downloaded to %TEMP%\synonim\
'@
    exit 0
}

foreach ($name in 'python','python3') {
    $commands = Get-Command $name -All -CommandType Application -ErrorAction SilentlyContinue
    foreach ($command in $commands) {
        if ($command.Source -like '*\Microsoft\WindowsApps\*') { continue }
        $python = & $command.Source -c 'import sys; print(sys.executable if sys.version_info >= (3,10) else str())' 2>$null
        if ($LASTEXITCODE -eq 0 -and $python -and (Test-Path -LiteralPath $python -PathType Leaf)) {
            & $python "$PSScriptRoot/tools/release.py" @args
            exit $LASTEXITCODE
        }
    }
}
[Console]::Error.WriteLine('[!] error: Python 3.10+ required on PATH')
exit 1
