function Set-OmeAdminPassword {
    <#
    .SYNOPSIS
        Sets the OME admin password. Prompts the caller for their own OME credentials to authenticate the change.
    .PARAMETER OmeServerName
        DNS name or IP of the OpenManage Enterprise server (e.g., omeSrv01.example.local)
    .PARAMETER AdminPasswordToSet
        The new password to set for the admin account.
    .PARAMETER AdminAccountId
        The OME account ID for admin. You can retrieve this with Get-OmeAdminAccountId. This is required because the API endpoint for updating the password is /api/AccountService/Accounts('<id>').
    .PARAMETER Credential
        The credential used to authenticate to OME. If not provided, the function will prompt.
    .PARAMETER SkipCertificateCheck
        If specified, SSL certificate validation is skipped. Useful for lab environments with self-signed certificates.
    .OUTPUTS
        PSCustomObject with Success, StatusCode (if available), Message
    .EXAMPLE
        Set-OmeAdminPassword -OmeServerName "omeSrv01.example.local" -AdminPasswordToSet "NewP@ssw0rd!" -AdminAccountId 10059 -Verbose

        Prompts for credentials, then attempts to set the admin password to "NewP@ssw0rd!" with verbose output.
    .EXAMPLE
        $cred = Get-Credential
        Set-OmeAdminPassword -OmeServerName "omeSrv01.example.local" -AdminPasswordToSet "NewP@ssw0rd!" -AdminAccountId 10059 -Credential $cred -SkipCertificateCheck -WhatIf

        Uses provided credentials to simulate setting the admin password, skipping certificate validation.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$OmeServerName,

        [Parameter(Mandatory)]
        [string]$AdminPasswordToSet,

        [Parameter(Mandatory)]
        [string]$AdminAccountId,

        [Parameter()]
        [pscredential]$Credential,

        [Parameter()]
        [switch]$SkipCertificateCheck
    )

    if (-not $Credential) {
        $Credential = Get-Credential -Message "Enter YOUR OpenManage Enterprise credentials (used to set the admin password)."
    }

    $baseUri    = "https://$OmeServerName"
    $sessionUri = "$baseUri/api/SessionService/Sessions"
    $accountUri = "$baseUri/api/AccountService/Accounts('$AdminAccountId')"

    # Common splat entries shared across all requests
    $commonParams = @{
        ContentType = 'application/json'
        ErrorAction = 'Stop'
    }
    if ($SkipCertificateCheck) {
        $commonParams['SkipCertificateCheck'] = $true
    }

    #region 1 — Authenticate and retrieve X-Auth-Token
    $sessionBody = @{
        UserName    = $Credential.UserName
        Password    = $Credential.GetNetworkCredential().Password
        SessionType = 'API'
    } | ConvertTo-Json

    $sessionParams = $commonParams + @{
        Uri    = $sessionUri
        Method = 'Post'
        Body   = $sessionBody
    }

    try {
        $null = Invoke-RestMethod @sessionParams -ResponseHeadersVariable sessionRespHeaders

        $token = $sessionRespHeaders['X-Auth-Token']
        if ($token -is [array]) { $token = $token[0] }

        if (-not $token) {
            return [pscustomobject]@{
                Success    = $false
                StatusCode = $null
                Message    = 'Login succeeded but X-Auth-Token was not returned; cannot proceed.'
            }
        }
    }
    catch {
        return [pscustomobject]@{
            Success    = $false
            StatusCode = if ($_.Exception.Response) { $_.Exception.Response.StatusCode.value__ } else { $null }
            Message    = "Authentication failed: $($_.Exception.Message)"
        }
    }
    #endregion

    $headers = @{ 'X-Auth-Token' = $token }

    #region 2 — Retrieve the admin account object
    $getAccountParams = $commonParams + @{
        Uri     = $accountUri
        Method  = 'Get'
        Headers = $headers
    }

    try {
        $account = Invoke-RestMethod @getAccountParams
    }
    catch {
        return [pscustomobject]@{
            Success    = $false
            StatusCode = if ($_.Exception.Response) { $_.Exception.Response.StatusCode.value__ } else { $null }
            Message    = "Failed to retrieve account object: $($_.Exception.Message)"
        }
    }
    #endregion

    #region 3 — Build the update payload
    $odataKeysToRemove = '@odata.context', '@odata.type', '@odata.id',
                         'Permissions@odata.navigationLink', 'Scope@odata.navigationLink'

    $payload = @{}
    $account.PSObject.Properties | ForEach-Object { $payload[$_.Name] = $_.Value }
    $odataKeysToRemove | ForEach-Object { $payload.Remove($_) }
    $payload['Password'] = $AdminPasswordToSet

    $bodyJson = $payload | ConvertTo-Json -Depth 10
    #endregion

    #region 4 — PUT the updated account object
    if (-not $PSCmdlet.ShouldProcess("$OmeServerName admin account id $AdminAccountId", 'Set admin password')) {
        return
    }

    $putParams = $commonParams + @{
        Uri     = $accountUri
        Method  = 'Put'
        Headers = $headers
        Body    = $bodyJson
    }

    try {
        $null = Invoke-RestMethod @putParams -StatusCodeVariable putStatusCode

        return [pscustomobject]@{
            Success    = $true
            StatusCode = $putStatusCode
            Message    = 'Admin password updated successfully.'
        }
    }
    catch {
    $statusCode = if ($_.Exception.Response) { $_.Exception.Response.StatusCode.value__ } else { $null }
    $rawBody    = $_.ErrorDetails.Message

    $omeMessage = $rawBody
    if ($rawBody) {
        try {
            $parsed = $rawBody | ConvertFrom-Json
            $info   = $parsed.error.'@Message.ExtendedInfo'
            if ($info) {
                $omeMessage = ($info | ForEach-Object { "[$($_.MessageId)] $($_.Message)" }) -join ' | '
            }
            else {
                $omeMessage = $parsed.error.message
            }
        }
        catch {
            # body wasn't the expected OData error shape — fall back to raw text
        }
    }

    return [pscustomobject]@{
        Success    = $false
        StatusCode = $statusCode
        Message    = "Failed to update password: $omeMessage"
    }
}
    #endregion
}