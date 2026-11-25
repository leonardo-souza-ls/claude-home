---
name: staging-login
description: How to log in to Sales Tool or Admin on LawnStarter staging with the dev test account. Use when a task needs an authenticated page on dev-sales-tool.lawnstarter.com or dev-admin.lawnstarter.com. Never ask Leonardo how to log in. Not for devbox pe-XXXXX namespaces (use devbox-admin-login).
---

# Staging login

Credentials: read `~/Projetos/Lawnstarter/home/vault/Secrets/Staging.md`. Never copy the values into a note, log, ticket or message.

- **Sales Tool (staging)**: `https://dev-sales-tool.lawnstarter.com`. Login is NOT the Google button. Open
  `https://dev-login.lawnstarter.com/?redirectTo=https%3A%2F%2Fdev-sales-tool.lawnstarter.com%2Fauth-callback`,
  fill "Enter email address" and "Enter password", click **Continue**. Lands on Sales Tool home.
- **Admin (staging)**: `https://dev-admin.lawnstarter.com`, same dev-login flow, same account.
- Browser tool: see `How-I-Work/Tools.md` in the vault.
- Devbox (`pe-XXXXX` namespaces) is different: use the `devbox-admin-login` skill.
