# Project Decisions

## Keep It Read-Only

I kept this script read-only on purpose. For a beginner audit tool, I wanted the script to collect evidence and recommendations without changing the system.

## Prefer Common Linux Commands

The script uses commands that are common on Ubuntu, Debian, Kali, and WSL. When a command is missing, the script reports the limitation and continues instead of failing the whole audit.

## No Automatic Remediation

The script does not fix file permissions, disable services, close ports, or edit SSH settings. Those actions can break a system if they are done without context, so this project stops at reporting.

## WSL Is Supported, Git Bash Is Not The Target

Git Bash can run some Bash scripts, but it does not behave like a real Linux environment for checks such as `systemctl`, `ss`, `/etc/shadow`, and authentication logs. WSL or a Linux VM gives more realistic results.
