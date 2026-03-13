# Security Policy

## Overview

This repository contains PowerShell functions that interact with the Dell OpenManage Enterprise API.

These scripts perform administrative password operations and should be used carefully.

---

## Credential Handling

The scripts:

• Accept credentials via PowerShell `PSCredential`
• Do not store credentials on disk
• Do not log credentials
• Use session tokens returned by the OME API

---

## TLS Certificate Validation

The scripts use the PowerShell 7 parameter:

-SkipCertificateCheck

This is required because many OME deployments use self-signed TLS certificates.

Administrators operating in environments with trusted certificates may remove this parameter.

---

## Responsible Usage

Only administrators authorized to manage OpenManage Enterprise systems should use these tools.

---

## Reporting Security Issues

If you discover a security issue related to this repository, please open a GitHub issue describing the concern.