Import-Module ../OmeAdminPasswordReset/OmeAdminPasswordReset.psd1

$omeServer = "ome.example.local"

$cred = Get-Credential

$adminId = Get-OmeAdminAccountId `
    -OmeServerName $omeServer `
    -Credential $cred

Set-OmeAdminPassword `
    -OmeServerName $omeServer `
    -AdminAccountId $adminId `
    -AdminPasswordToSet "NewPassword123!"

Test-OmeAdminPassword `
    -OmeServerName $omeServer `
    -AdminPasswordToTest "NewPassword123!"