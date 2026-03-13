# OME Admin Password Tools

PowerShell functions for retrieving the Admin account ID and resetting the Admin password in Dell OpenManage Enterprise (OME).

These scripts can be used for:

• Regular password rotation  
• Recovery when the default OME Admin password has been lost  

---

## Features

• Retrieve the Admin account ID from OME  
• Reset the Admin password through the OME API  
• Validate that the new password works  

---

## Requirements

• PowerShell 7+
• Network access to the OME server
• An account with the **Administrator role** in OME that is not the default Admin account

Tested against:

OpenManage Enterprise **4.1+**

---

## Installation

Clone the repository:

```bash
git clone https://github.com/KowitzElectric/OmeAdminPasswordReset
```

Import the module:

```powershell
Import-Module ./OmeAdminPasswordReset/OmeAdminPasswordReset.psd1
```

---

## Typical Password Reset Workflow

### 1 Retrieve Admin Account ID

```powershell
$cred = Get-Credential

$id = Get-OmeAdminAccountId `
    -OmeServerName ome.example.local `
    -Credential $cred
```

---

### 2 Set New Admin Password

```powershell
Set-OmeAdminPassword `
    -OmeServerName ome.example.local `
    -AdminAccountId $id `
    -AdminPasswordToSet "NewPassword123!"
```

---

### 3 Test the New Password

```powershell
Test-OmeAdminPassword `
    -OmeServerName ome.example.local `
    -AdminPasswordToTest "NewPassword123!"
```

---

## Recovering a Lost Admin Password

If the Admin password is lost:

1. Retrieve the Admin account ID using **another account with Administrator role**
2. Reset the Admin password using that account
3. Test the new password for Admin

---

## Security Notes

These scripts authenticate using the OpenManage Enterprise API and retrieve a session token (`X-Auth-Token`).

The scripts use:

```
-SkipCertificateCheck
```

This is common in internal OME deployments where the appliance uses a self-signed certificate.

If your environment uses trusted certificates, you don't need to add the parameter to the commands.  If OME has an untrusted certificate, then you should use the parameter in your functions.

The scripts:

• do **not store credentials**  
• use **temporary session tokens**  
• do **not write passwords to disk**

---

## Disclaimer

This project is **not affiliated with or endorsed by Dell Technologies**.

Dell and OpenManage Enterprise are trademarks of Dell Technologies Inc.

---

## License

MIT License