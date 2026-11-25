---
name: devbox-admin-login
description: Log into sales-tool/admin on a LawnStarter devbox as yourself (Google-SSO-only). Use when devbox login fails with "Invalid user provided" or 401 "Valid admin/sales agent token required", or when a real Google account needs admin promotion in a pe-XXXXX namespace. Personal local skill (gitignored).
---

# Devbox: log into sales-tool/admin as yourself (Google-SSO-only)

To log into **sales-tool** or **admin** on a LawnStarter devbox as a real person, the Google
account must already exist in `{ns}-api`'s `lawnstarter` DB **as an admin**. Devbox login is
Google-SSO-only. The default `admin-devbox@lawnstarter.com` (email/password) can't be used via SSO.

## Failure modes

- Account not in DB → `getJWT` → `"Invalid user provided"`.
- Account exists but not admin → `401 "Valid admin/sales agent token required for sales-tool context"`
  (`signup-api .../IdentifyClient.php` → `jwt_admin` guard).

## Fix

Promote the real Google account. Idempotent — flips a customer row or creates one:

```bash
export AWS_PROFILE=delivery-team   # kubeconfig default profile has no creds
kubectl get deploy -n pe-XXXXX | grep api-web   # usually pe-XXXXX-api-web (Type-1); -full = master
AWS_PROFILE=delivery-team kubectl exec -n pe-XXXXX deploy/pe-XXXXX-api-web -c web -- \
  php artisan tinker --execute='$u=App\User::withTrashed()->firstOrNew(["email"=>"you@lawnstarter.com"]); $u->forceFill(["type"=>App\Enums\User\UserType::ADMIN->value,"fname"=>"First","lname"=>"Last","phone"=>"0000000000","brand_id"=>App\Enums\BrandEnum::LAWNSTARTER->value,"is_admin"=>true,"is_lawnstarter"=>true,"password"=>Illuminate\Support\Facades\Hash::make(config("devbox.admin_password") ?? Illuminate\Support\Str::random(32)),"email_verified_at"=>now(),"deleted_at"=>null])->save(); echo $u->fresh()->type;'
```

Then "Sign in with Google" in a fresh/incognito window.

Ephemeral: re-run after a DB pod restart/reseed.

Full runbook: `local/devbox-promote-google-account-to-admin.md`.
