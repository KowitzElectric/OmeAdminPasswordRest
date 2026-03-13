# Module manifest for OmeAdminPasswordReset
# Powershell 7+ is required to run this module. The module will check the PowerShell version at import and throw an error if the version is not compatible.
if ($PSVersionTable.PSVersion.Major -lt 7) {

    $current = $PSVersionTable.PSVersion.ToString()

    $installHint =
        if ($IsLinux)  { "Install via your package manager or https://aka.ms/powershell" }
        elseif ($IsMacOS) { "Install with: brew install --cask powershell" }
        else { "Download from https://aka.ms/powershell" }

    throw @"
OmeAdminPasswordReset requires PowerShell 7+.

Detected version: $current

$installHint
Then run the module using the 'pwsh' command.
"@
}

$publicFunctions = Get-ChildItem -Path $PSScriptRoot/Public/*.ps1

foreach ($function in $publicFunctions) {
    . $function.FullName
}

Export-ModuleMember -Function `
    Get-OmeAdminAccountId,
    Set-OmeAdminPassword,
    Test-OmeAdminPassword