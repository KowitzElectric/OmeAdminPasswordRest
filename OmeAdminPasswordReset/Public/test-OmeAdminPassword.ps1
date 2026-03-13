function Test-OmeAdminPassword {
    <#
    .SYNOPSIS
        Tests the provided admin password by attempting an OME API login.
    .PARAMETER OmeServerName
        DNS name or IP of the OpenManage Enterprise server (e.g., omeSrv01.example.local)
    .PARAMETER AdminPasswordToTest
        Password to test for the admin account.
    .PARAMETER AdminUserName
        Admin username to test (default: admin). Change if your admin account name differs.
    .OUTPUTS
        PSCustomObject with Success, StatusCode (if available), Message, Token (if success)
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$OmeServerName,

        [Parameter(Mandatory)]
        [string]$AdminPasswordToTest,

        [Parameter()]
        [string]$AdminUserName = 'admin',

        [Parameter()]
        [switch]$SkipCertificateCheck
    )

    Begin {
    $uri = "https://$OmeServerName/api/SessionService/Sessions"

    $commonParams = @{
        ContentType = 'application/json'
        ErrorAction = 'Stop'
    }
    if ($SkipCertificateCheck) {
        $commonParams['SkipCertificateCheck'] = $true
    }

    $body = @{
        UserName    = $AdminUserName
        Password    = $AdminPasswordToTest
        SessionType = 'API'
    } | ConvertTo-Json
    }
    Process {
    try {
        # Using Invoke-WebRequest because we need response headers (X-Auth-Token)
        $testPasswordParams = $commonParams + @{
            Uri                = $uri
            Method             = 'Post'
            Body               = $body
        }
        $response = Invoke-WebRequest @testPasswordParams

        $token = $response.Headers['X-Auth-Token']
        if ($token -is [array]) { $token = $token[0] }

        if (-not $token) {
            return [pscustomobject]@{
                Success    = $false
                StatusCode = $null
                Message    = "Login call succeeded but no X-Auth-Token header was returned."
                Token      = $null
            }
        }

        return [pscustomobject]@{
            Success    = $true
            StatusCode = $response.StatusCode
            Message    = "Admin credential test succeeded."
        }
    }
    catch {
        # Try to extract HTTP status if present
        $status = $null
        try { $status = $_.Exception.Response.StatusCode.value__ } catch {}

        return [pscustomobject]@{
            Success    = $false
            StatusCode = $status
            Message    = $_.Exception.Message
        }
    }
} # Process {
End{}
} # Test-OmeAdminPassword {