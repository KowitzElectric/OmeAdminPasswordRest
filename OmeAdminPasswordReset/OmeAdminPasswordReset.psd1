@{

RootModule        = 'OmeAdminPasswordReset.psm1'
ModuleVersion     = '1.0.0'
GUID              = '5001a1b4-326f-439b-9ab9-88a6aba4efa7'
Author            = 'KowitzElectric'
CompanyName       = 'Community'
Copyright         = '(c) KowitzElectric'

Description       = 'PowerShell utilities for retrieving the Admin account ID and resetting the Admin password in Dell OpenManage Enterprise.'

PowerShellVersion = '7.2'
CompatiblePSEditions = @('Core')

FunctionsToExport = @(
    'Get-OmeAdminAccountId'
    'Set-OmeAdminPassword'
    'Test-OmeAdminPassword'
)

CmdletsToExport   = @()
VariablesToExport = '*'
AliasesToExport   = @()

PrivateData = @{
    PSData = @{
        Tags = @(
            'OpenManage'
            'Dell'
            'OME'
            'PasswordReset'
            'Datacenter'
        )

        ProjectUri = 'https://github.com/KowitzElectric/ome-admin-password-tools'
    }
}

}