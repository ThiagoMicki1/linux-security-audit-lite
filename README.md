# Linux Security Audit Lite

A beginner-friendly Bash script that performs a read-only Linux security audit and prints a clean terminal report with findings, evidence, warnings, and recommendations.

This project was built to practice Linux fundamentals, defensive security thinking, and security reporting. It is designed for WSL, Ubuntu, Debian, Kali, or another Linux environment.

## Overview

Linux Security Audit Lite collects basic system information and checks common areas that matter during a first-pass Linux security review:

- Who is running the audit
- What system is being audited
- Which users have administrative access
- Whether important system files have risky permissions
- Whether any non-root accounts have UID `0`
- Whether world-writable files exist in common directories
- Which ports are listening
- Which services are running
- Whether failed SSH login attempts appear in readable logs

The script does not exploit, modify, or harden the system automatically. It only reports what it finds and explains what should be reviewed.

## Features

- Clean terminal report format
- Timestamped audit header
- Sectioned findings for readability
- Status labels: `[OK]`, `[INFO]`, `[WARN]`, and `[HIGH]`
- Evidence lines for audit context
- Recommendation lines for next steps
- Summary count of informational, warning, high-risk, and OK results
- Colorized output when supported
- `NO_COLOR=1` support for plain-text output
- Safe read-only behavior

## Tools Used

This project uses Bash and standard Linux command-line utilities:

| Tool | Purpose |
| --- | --- |
| `whoami` | Shows the current user running the audit |
| `hostname` | Displays the system hostname |
| `/etc/os-release` | Provides Linux distribution information |
| `uname` | Shows the running kernel version |
| `uptime` | Shows how long the system has been running |
| `who` | Lists active login sessions |
| `getent` | Reads system user/group databases |
| `awk` | Checks local account fields such as UID values |
| `stat` | Checks file ownership and permissions |
| `ls` | Displays file permission evidence |
| `find` | Searches for world-writable files |
| `ss` | Lists listening TCP/UDP ports |
| `netstat` | Fallback for open-port checks |
| `systemctl` | Lists running systemd services |
| `grep` | Searches authentication logs |
| `journalctl` | Reads systemd journal logs |

## Installation

Use this project in WSL, Ubuntu, Debian, Kali, or another Linux environment. Git Bash on Windows is not recommended because some Linux audit commands may be missing or behave differently.

Clone the repository:

```bash
git clone https://github.com/ThiagoMicki1/linux-security-audit-lite.git
cd linux-security-audit-lite
```

Make the script executable:

```bash
chmod +x audit.sh
```

No external packages are required for the basic checks. Some systems may need `iproute2` for `ss`, `net-tools` for `netstat`, or `systemd` for `systemctl` and `journalctl`.

If a command is missing, the script reports that limitation and continues with the remaining checks.

## Usage

Run the audit:

```bash
./audit.sh
```

Run with elevated permissions for more complete results:

```bash
sudo ./audit.sh
```

Disable colored output:

```bash
NO_COLOR=1 ./audit.sh
```

Check Bash syntax before running:

```bash
bash -n audit.sh
```

## Sample Output

See the sanitized sample report in [`reports/sample-audit-output.txt`](reports/sample-audit-output.txt).

```text
============================================================
 Linux Security Audit Lite
 Beginner local security review
============================================================
Generated: 2026-08-18 12:30:00 EDT
Mode: read-only audit

== System Information ==
  Current user:      root
  Hostname:          ubuntu-lab
  OS version:        Ubuntu 24.04 LTS
  Environment:       Linux
  Kernel version:    6.6.87.2-microsoft-standard-WSL2
  Uptime:            up 12 minutes
  [INFO] System context collected for this audit report.

== Sudo/Admin Users ==
  [WARN] Admin-capable users found in the sudo group.
         Evidence: thiago_micki
         Recommendation: Verify each listed user still needs administrator privileges.

== Important File Permissions ==
  [OK]   /etc/passwd has restricted write permissions.
         Evidence: mode=644 owner=root group=root
  [OK]   /etc/shadow has restricted write permissions.
         Evidence: mode=640 owner=root group=shadow
  [INFO] /etc/ssh/sshd_config was not found.
         Recommendation: If the related service is not installed, this may be expected.

== Open Ports ==
  [INFO] Listening TCP/UDP ports were found.
         Netid State  Recv-Q Send-Q Local Address:Port Peer Address:Port
         tcp   LISTEN 0      4096   127.0.0.53:53      0.0.0.0:*
         Recommendation: Confirm each listening port belongs to an expected service. Remove or firewall services you do not need.

== Audit Summary ==
  OK results:        6
  Warnings:          1
  High risk:         0
  Info items:        4
  [WARN] Warnings were found. Review the recommendations above.

Audit complete.
```

## Security Concepts Learned

### System Enumeration

The script gathers hostname, OS version, kernel version, uptime, and current user information.

Why it matters: analysts need to identify the system they are reviewing and understand whether it may be missing operating system or kernel updates.

### Privilege Review

The script checks common admin groups such as `sudo` and `wheel`.

Why it matters: users with administrative privileges can make system-wide changes. Reviewing privileged accounts is a basic access-control practice.

The script also checks for UID `0` accounts besides `root`.

Why it matters: UID `0` accounts have root-equivalent privileges. Any extra UID `0` account should be investigated because it can bypass normal user separation.

### File Permission Analysis

The script checks ownership and permissions for sensitive files such as:

- `/etc/passwd`
- `/etc/shadow`
- `/etc/sudoers`
- `/etc/ssh/sshd_config`

Why it matters: weak permissions on these files can expose account data, password hashes, sudo rules, or SSH configuration.

### World-Writable File Review

The script searches common directories for files that any local user can modify.

Why it matters: world-writable files can create tampering risk or support privilege-escalation paths if they are used by privileged processes.

### Network Exposure Review

The script lists listening TCP and UDP ports.

Why it matters: open ports represent services that may be reachable locally or over the network. Reducing unnecessary services lowers attack surface.

### Service Review

The script lists running systemd services.

Why it matters: each running service must be patched, configured, and monitored. Unneeded services can create avoidable risk.

### Authentication Log Review

The script searches for failed SSH password attempts.

Why it matters: repeated failures may indicate brute-force attempts, password guessing, exposed SSH access, or user login issues.

### Security Reporting

The script formats results with severity-style labels, evidence, recommendations, and summary counts.

Why it matters: security work is not only about finding issues. Analysts also need to explain findings clearly and recommend practical next steps.

## Status Labels

| Label | Meaning |
| --- | --- |
| `[OK]` | The check did not find an obvious issue |
| `[INFO]` | Useful context, not necessarily a problem |
| `[WARN]` | Something should be reviewed |
| `[HIGH]` | A potentially serious security weakness |

## Project Scope

This is a beginner educational tool, not a full compliance scanner or vulnerability scanner.

It is intended for:

- Linux labs
- WSL environments
- Home virtual machines
- Beginner cybersecurity portfolios
- Defensive scripting practice

It is not intended for:

- Offensive security testing
- Exploitation
- Password cracking
- Malware detection
- Production compliance certification

## What I Struggled With

The main tradeoff was making the script useful without letting it become a risky "fix everything" tool. I kept it read-only because, at this stage, I want to show evidence collection and security reasoning before automated remediation.

See [docs/decisions.md](docs/decisions.md) for a few project choices I made while keeping the script simple.

## Future Improvements

- Add report export to `reports/audit-YYYY-MM-DD-HHMM.txt`
- Add JSON output for parsing results with other tools
- Add command-line flags such as `--help`, `--no-color`, and `--output`
- Add SSH configuration checks for root login and password authentication
- Add firewall checks for `ufw` or `firewalld`
- Add package update checks for Debian/Ubuntu systems
- Add SUID/SGID file checks
- Add a simple scoring system
- Add automated tests with `shellcheck` and a lightweight test script
- Add screenshots showing the script running in a Linux lab

## Disclaimer

This script is for educational and portfolio use. Always get permission before running security tools on systems you do not own or administer.
