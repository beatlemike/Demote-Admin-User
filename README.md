<img src="Demote%20Admin%20User%20Icon.png" alt="Demote Admin User" width="128">

# Demote Admin User
![platform][platform-Jamf-shield] ![language][language-zshell-shield]

**macOS** script for use in **Jamf** that demotes the current console user from admin to standard at login.

---

## Overview

| Script | Demotes Admin User | Skips Standard Users | Exclusion List | Writes Log | Runs at Login |
|--------|--------------------|----------------------|----------------|------------|---------------|
| [Demote Admin User.zsh](Demote%20Admin%20User.zsh) | ✅ | ✅ | ✅ | ✅ | ✅ |

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Identifies the current console user via `/dev/console`
- Skips demotion if the account is already a standard user
- Skips demotion if the account is in the exclusion list supplied via Jamf parameter `$4`
- Removes the user from the `admin` group using `dseditgroup`
- Writes a timestamped log to the user's Logs folder

---

## Where It Looks

**System binary:**
```
/usr/sbin/dseditgroup
```

**System-level paths:**
- `/usr/bin/stat` — identifies the console user
- `/usr/bin/dscl` — resolves the user's home directory

**Log file:**
```
~/Library/Logs/ORG/Demote Admin User <date>.log
```

---

## How It Works

1. **Identify the console user**
   - Reads `/dev/console` via `stat` to get the currently logged-in username

2. **Validate the user**
   - Exits cleanly if no valid user is logged in (root or loginwindow)

3. **Check exclusion list**
   - Parses the comma-separated list in `$4`
   - Skips demotion and exits `0` if the user is found in the list

4. **Check admin membership**
   - Uses `dseditgroup -o checkmember` to confirm the user is in the `admin` group
   - Exits cleanly with a warning if they're already standard

5. **Demote the user**
   - Removes the user from the `admin` group via `dseditgroup -o edit -d`
   - Exits `1` on failure

---

## Usage

Intended to be deployed as a Jamf login policy:

- Must be run as root
- Trigger: **Login** — scoped to managed Mac computers
- No logged-in user requirement — the script validates this itself

**Parameters:**

| Parameter | Variable | Description | Default |
|-----------|----------|-------------|---------|
| `$4` | `exclusions_raw` | Comma-separated list of accounts to exclude from demotion (e.g. `localadmin,svc_jamf`) | _(none)_ |

---

## Notes for Developers

- Exclusion list parsing strips spaces around commas, so `localadmin, svc_jamf` and `localadmin,svc_jamf` both work
- If `$4` is empty, the exclusion check is skipped entirely — all admin users will be demoted
- `dseditgroup` requires root; Jamf login policies run as root by default
- Log ownership is set to the console user when writing to their home directory

[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green