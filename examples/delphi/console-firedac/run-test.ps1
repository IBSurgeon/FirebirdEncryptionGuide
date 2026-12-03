if (-not (Get-Command dcc32 -ErrorAction SilentlyContinue)) {
    Write-Host "SKIP delphi/console-firedac (dcc32 is not in PATH; open the RAD Studio Command Prompt)" -ForegroundColor Yellow
    exit 0
}
& "$PSScriptRoot\..\..\common\run-test.ps1" -ExampleDir $PSScriptRoot -Build "(if not exist lib mkdir lib) && dcc32 -B -Q -NUlib ConsoleFireDAC.dpr" -Command ".\ConsoleFireDAC.exe"
exit $LASTEXITCODE
