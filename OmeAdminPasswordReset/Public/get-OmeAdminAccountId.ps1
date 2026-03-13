function Get-OmeAdminAccountId {
    <#
    .SYNOPSIS
    Retrieves the OpenManage Enterprise (OME) Admin account ID from the Accounts API.

    .DESCRIPTION
    Authenticates to an OpenManage Enterprise server using the SessionService endpoint,
    then queries /api/AccountService/Accounts and returns the Account ID for the account
    whose Name matches "Admin" (the default admin account).

    You can use this function to find the Admin account ID needed for the set-OmeAdminPassword function.

    .PARAMETER OmeServerName
    The DNS name or IP address of the OpenManage Enterprise server (example: omeSrv01.example.local).

    .PARAMETER Credential
    The credential used to authenticate to OME. If not provided, the function will prompt.

    .PARAMETER AdminAccountName
    The account "Name" value to match. Default is "Admin".

    .PARAMETER ReturnAccountObject
    If specified, returns the full matched account object(s) instead of only the Id and name.

    .PARAMETER skipCertificateCheck
    If specified, adds -SkipCertificateCheck to the Invoke-WebRequest calls. This is helpful for internal OME servers that use self-signed certificates.

    .EXAMPLE
    Get-OmeAdminAccountId -OmeServerName "omeSrv01.example.local" -skipCertificateCheck

    Prompts for credentials, queries accounts, and returns the Id for the "Admin" account.

    .EXAMPLE
    $cred = Get-Credential
    Get-OmeAdminAccountId -OmeServerName "omeSrv01.example.local" -Credential $cred -Verbose

    Uses the supplied credential and writes verbose output.

    .EXAMPLE
    Get-OmeAdminAccountId -OmeServerName "omeSrv01.example.local" -ReturnAccountObject |
      Select-Object Id, Name, UserName

    Returns the full Admin account object, then selects a few fields.

    .OUTPUTS
    By default: [int] (or [string] depending on API) Admin account Id
    With -ReturnAccountObject: PSCustomObject representing the OME account record

    .NOTES
    Uses -SkipCertificateCheck to match common internal OME deployments with self-signed certs.
     #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$OmeServerName,

        [Parameter(Mandatory)]
        [pscredential]$Credential,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$AdminAccountName = 'Admin',

        [Parameter()]
        [switch]$ReturnAccountObject,

        [Parameter()]
        [switch]$skipCertificateCheck
    )

    if (-not $Credential) {
        $Credential = Get-Credential -Message "Enter your OME credentials for $OmeServerName"
    }

    $sessionUri  = "https://$OmeServerName/api/SessionService/Sessions"
    $accountsUri = "https://$OmeServerName/api/AccountService/Accounts"

    # Common splat entries shared across all requests
    $commonParams = @{
        ContentType = 'application/json'
        ErrorAction = 'Stop'
    }
    if ($SkipCertificateCheck) {
        $commonParams['SkipCertificateCheck'] = $true
    }

    $sessionBody = @{
        UserName    = $Credential.UserName
        Password    = $Credential.GetNetworkCredential().Password
        SessionType = 'API'
    } | ConvertTo-Json

    $params = $commonParams + @{
        Uri                 = $sessionUri
        Method              = 'Post'
        Body                = $sessionBody
    }

    # We use Invoke-WebRequest here because the auth token is returned in headers
    try{
    $sessionResp = Invoke-WebRequest @params
    }
    catch {
        $messageFromShell = $_.ErrorDetails.Message;
        if ($messageFromShell -match 'No route'){
            $detailedErrorMessage = "Can not connect to OME server at $OmeServerName. The error message is: $messageFromShell. Please verify the server name is correct and that the server is reachable from this machine."
            write-Error $detailedErrorMessage
            return
        }
        else{
            $generalErrorMessage = ($_ | ConvertFrom-Json ).error.message
            $detailedErrorMessage = ($_ | ConvertFrom-Json ).error.'@Message.ExtendedInfo'.message
            $detailedErrorMessageId = ($_ | ConvertFrom-Json ).error.'@Message.ExtendedInfo'.messageId
            $detailedErrorMessageResolution = ($_ | ConvertFrom-Json ).error.'@Message.ExtendedInfo'.resolution
            switch($detailedErrorMessageId) {
                "CUSR2003" {
                    $detailedOutput = "Authentication failed: $generalErrorMessage Details: $detailedErrorMessage Resolution: $detailedErrorMessageResolution"
                    Write-Error $detailedOutput
                    return
                }
                default {
                    $detailedOutput = "There was an error with ID: $generalErrorMessageId.  Message: $generalErrorMessage. Details: $detailedErrorMessage. Resolution: $detailedErrorMessageResolution"
                    Write-Error $detailedOutput
                    return
                }
            }
        }
    }

    $token = $sessionResp.Headers['X-Auth-Token']
    if ($token -is [array]) { $token = $token[0] }

    if (-not $token) {
        throw "Authentication succeeded but no X-Auth-Token header was returned."
    }

    $header = @{ "X-Auth-Token" = $token }

    Write-Verbose "Querying Accounts endpoint: $accountsUri"
    $accountsParams = $commonParams + @{
        Uri                 = $accountsUri
        Method              = 'Get'
        Headers             = $header
    }

    $c = Invoke-WebRequest @accountsParams

    $accounts = ($c.Content | ConvertFrom-Json).value

    if (-not $accounts) {
        throw "Accounts response did not contain a .value collection."
    }

    # Name match is case-insensitive by default in PowerShell
    $adminMatches = $accounts | Where-Object { $_.Name -eq $AdminAccountName }

    if (-not $adminMatches) {
        $available = ($accounts | Select-Object -ExpandProperty Name -Unique | Sort-Object) -join ', '
        throw "No account found with Name '$AdminAccountName'. Available account names include: $available"
    }

    if ($ReturnAccountObject) {
        return $adminMatches
    }

    # If multiple matches exist, return all IDs (rare but possible)
    return ($adminMatches | Select-Object Id, Name)
}