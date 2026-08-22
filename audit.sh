#!/usr/bin/env bash

# linux-security-audit-lite
# Beginner Linux security audit script.
# This script only reads system information. It does not change settings.

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  BLUE=$'\033[34m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  RED=$'\033[31m'
  BOLD=$'\033[1m'
  RESET=$'\033[0m'
else
  BLUE=""
  GREEN=""
  YELLOW=""
  RED=""
  BOLD=""
  RESET=""
fi

INFO_COUNT=0
OK_COUNT=0
WARN_COUNT=0
HIGH_COUNT=0

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

get_current_user() {
  if command_exists whoami; then
    whoami
  elif [[ -n "${USER:-}" ]]; then
    echo "$USER"
  else
    echo "Unknown - whoami command not available"
  fi
}

get_hostname() {
  if command_exists hostname; then
    hostname
  else
    echo "Unknown - hostname command not available"
  fi
}

get_kernel_version() {
  if command_exists uname; then
    uname -r
  else
    echo "Unknown - uname command not available"
  fi
}

get_environment_name() {
  if command_exists uname; then
    uname -s
  else
    echo "Unknown - uname command not available"
  fi
}

is_linux_environment() {
  [[ "$(get_environment_name)" == "Linux" ]]
}

get_uptime() {
  if command_exists uptime; then
    uptime -p 2>/dev/null || uptime
  else
    echo "Unknown - uptime command not available"
  fi
}

print_banner() {
  echo "============================================================"
  echo " Linux Security Audit Lite"
  echo " Beginner local security review"
  echo "============================================================"
  echo "Generated: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "Mode: read-only audit"
}

print_section() {
  echo
  printf "%s%s== %s ==%s\n" "$BOLD" "$BLUE" "$1" "$RESET"
}

print_field() {
  printf "  %-18s %s\n" "$1:" "$2"
}

print_result() {
  local level="$1"
  local message="$2"

  case "$level" in
    OK)
      OK_COUNT=$((OK_COUNT + 1))
      printf "  ${GREEN}[OK]${RESET}   %s\n" "$message"
      ;;
    WARN)
      WARN_COUNT=$((WARN_COUNT + 1))
      printf "  ${YELLOW}[WARN]${RESET} %s\n" "$message"
      ;;
    HIGH)
      HIGH_COUNT=$((HIGH_COUNT + 1))
      printf "  ${RED}[HIGH]${RESET} %s\n" "$message"
      ;;
    *)
      INFO_COUNT=$((INFO_COUNT + 1))
      printf "  ${BLUE}[INFO]${RESET} %s\n" "$message"
      ;;
  esac
}

print_evidence() {
  echo "         Evidence: $1"
}

print_recommendation() {
  echo "         Recommendation: $1"
}

print_command_output() {
  local output="$1"

  while IFS= read -r line; do
    echo "         $line"
  done <<< "$output"
}

get_os_name() {
  if [[ -f /etc/os-release ]]; then
    grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2- | tr -d '"'
  else
    echo "Unknown - /etc/os-release was not found"
  fi
}

check_system_information() {
  print_section "System Information"

  print_field "Current user" "$(get_current_user)"
  print_field "Hostname" "$(get_hostname)"
  print_field "OS version" "$(get_os_name)"
  print_field "Environment" "$(get_environment_name)"
  print_field "Kernel version" "$(get_kernel_version)"
  print_field "Uptime" "$(get_uptime)"

  print_result "INFO" "System context collected for this audit report."

  if ! is_linux_environment; then
    print_result "WARN" "This does not appear to be a Linux runtime."
    print_recommendation "Use WSL, Ubuntu, Debian, Kali, or another Linux environment for accurate audit results."
  fi
}

check_logged_in_users() {
  print_section "Logged-In Users"

  local logged_in_users

  if ! command_exists who; then
    print_result "INFO" "The who command is not available."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment for login-session checks."
    return
  fi

  logged_in_users=$(who)

  if [[ -z "$logged_in_users" ]]; then
    print_result "OK" "No active login sessions were reported by who."
    print_recommendation "On WSL this can be normal. On a server, confirm session logging is working."
  else
    print_result "INFO" "Active login sessions were found."
    print_command_output "$logged_in_users"
    print_recommendation "Review active sessions and confirm each user is expected."
  fi
}

check_sudo_users() {
  print_section "Sudo/Admin Users"

  local admin_group=""
  local admin_members=""

  if ! is_linux_environment; then
    print_result "INFO" "Skipping sudo group checks outside a Linux runtime."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment for sudo group checks."
    return
  fi

  if ! command_exists getent; then
    print_result "INFO" "The getent command is not available."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment for sudo group checks."
    return
  fi

  if getent group sudo >/dev/null; then
    admin_group="sudo"
    admin_members=$(getent group sudo | cut -d: -f4)
  elif getent group wheel >/dev/null; then
    admin_group="wheel"
    admin_members=$(getent group wheel | cut -d: -f4)
  fi

  if [[ -z "$admin_group" ]]; then
    print_result "INFO" "No sudo or wheel group was found."
    print_recommendation "Confirm how administrator privileges are managed on this distribution."
  elif [[ -z "$admin_members" ]]; then
    print_result "OK" "The $admin_group group exists but has no listed members."
    print_recommendation "Keep administrative group membership limited to trusted users."
  else
    print_result "WARN" "Admin-capable users found in the $admin_group group."
    print_evidence "$admin_members"
    print_recommendation "Verify each listed user still needs administrator privileges."
  fi
}

check_uid_zero_accounts() {
  print_section "UID 0 Accounts"

  local uid_zero_accounts

  if ! is_linux_environment; then
    print_result "INFO" "Skipping UID 0 account checks outside a Linux runtime."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment for local account checks."
    return
  fi

  if [[ ! -r /etc/passwd ]]; then
    print_result "INFO" "/etc/passwd is not readable."
    print_recommendation "Run with appropriate permissions to review local user accounts."
    return
  fi

  uid_zero_accounts=$(awk -F: '$3 == 0 && $1 != "root" {print $1 " (UID 0)"}' /etc/passwd)

  if [[ -z "$uid_zero_accounts" ]]; then
    print_result "OK" "No UID 0 accounts besides root were found."
  else
    print_result "HIGH" "Additional UID 0 accounts were found."
    print_command_output "$uid_zero_accounts"
    print_recommendation "Investigate any non-root UID 0 account. UID 0 has root-equivalent privileges."
  fi
}

check_file_permissions() {
  print_section "Important File Permissions"

  local important_file
  local mode
  local owner
  local group
  local listing
  local group_write
  local other_write

  if ! is_linux_environment; then
    print_result "INFO" "Skipping Linux file permission checks outside a Linux runtime."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment for accurate file permission checks."
    return
  fi

  if ! command_exists stat || ! command_exists ls; then
    print_result "INFO" "The stat or ls command is not available."
    print_recommendation "Run this script in a Linux environment to inspect sensitive file permissions."
    return
  fi

  for important_file in /etc/passwd /etc/shadow /etc/sudoers /etc/ssh/sshd_config; do
    if [[ ! -e "$important_file" ]]; then
      print_result "INFO" "$important_file was not found."
      print_recommendation "If the related service is not installed, this may be expected."
      continue
    fi

    mode=$(stat -c "%a" "$important_file")
    owner=$(stat -c "%U" "$important_file")
    group=$(stat -c "%G" "$important_file")
    listing=$(ls -l "$important_file")
    group_write=$(((mode / 10) % 10))
    other_write=$((mode % 10))

    if (( other_write & 2 )); then
      print_result "HIGH" "$important_file is writable by all users."
      print_evidence "$listing"
      print_recommendation "Restrict permissions so only root or the correct system group can modify this file."
    elif (( group_write & 2 )); then
      print_result "WARN" "$important_file is writable by its group."
      print_evidence "$listing"
      print_recommendation "Confirm group write access is required. Sensitive system files should rarely be group-writable."
    elif [[ "$owner" != "root" ]]; then
      print_result "WARN" "$important_file is not owned by root."
      print_evidence "$listing"
      print_recommendation "Confirm ownership is expected. Sensitive system files should usually be owned by root."
    else
      print_result "OK" "$important_file has restricted write permissions."
      print_evidence "mode=$mode owner=$owner group=$group"
    fi
  done
}

check_world_writable_files() {
  print_section "World-Writable Files"

  local check_dirs=()
  local candidate_dir
  local world_writable_files

  if ! is_linux_environment; then
    print_result "INFO" "Skipping world-writable file checks outside a Linux runtime."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment to search Linux filesystem paths."
    return
  fi

  if ! command_exists find; then
    print_result "INFO" "The find command is not available."
    print_recommendation "Run this script in a Linux environment to search for world-writable files."
    return
  fi

  for candidate_dir in /tmp /var/tmp /home; do
    if [[ -d "$candidate_dir" ]]; then
      check_dirs+=("$candidate_dir")
    fi
  done

  if [[ ${#check_dirs[@]} -eq 0 ]]; then
    print_result "INFO" "No common directories were available to check."
    print_recommendation "Run this check on a normal Linux filesystem for more useful results."
    return
  fi

  world_writable_files=$(find "${check_dirs[@]}" -xdev -type f -perm -0002 2>/dev/null | head -n 20)

  if [[ -z "$world_writable_files" ]]; then
    print_result "OK" "No world-writable files were found in /tmp, /var/tmp, or /home."
  else
    print_result "WARN" "World-writable files were found in common directories."
    print_command_output "$world_writable_files"
    print_recommendation "Review these files and remove world-writable permissions unless they are required."
  fi
}

check_open_ports() {
  print_section "Open Ports"

  local open_ports
  local exposed_ports

  if ! is_linux_environment; then
    print_result "INFO" "Skipping Linux open-port checks outside a Linux runtime."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment for accurate socket checks."
    return
  fi

  if command_exists ss; then
    open_ports=$(ss -tuln)
    exposed_ports=$(ss -tulnH | awk '$5 ~ /(^0\.0\.0\.0:|^\[::\]:|^\*:)/ {print}')
  elif command_exists netstat; then
    open_ports=$(netstat -tuln)
    exposed_ports=$(netstat -tuln 2>/dev/null | awk '$4 ~ /(^0\.0\.0\.0:|^\[::\]:|^\*:)/ {print}')
  else
    print_result "INFO" "Neither ss nor netstat is available."
    print_recommendation "Install iproute2 for ss, or net-tools for netstat, to inspect listening ports."
    return
  fi

  if [[ -z "$open_ports" ]]; then
    print_result "OK" "No listening TCP or UDP ports were reported."
  elif [[ -n "$exposed_ports" ]]; then
    print_result "WARN" "Some ports appear to be listening on all network interfaces."
    print_command_output "$open_ports"
    print_recommendation "Confirm these services must be reachable from the network. Firewall or bind them to localhost if not needed."
  else
    print_result "INFO" "Listening TCP/UDP ports were found."
    print_command_output "$open_ports"
    print_recommendation "Confirm each listening port belongs to an expected service. Remove or firewall services you do not need."
  fi
}

check_running_services() {
  print_section "Running Services"

  local running_services
  local service_count

  if ! is_linux_environment; then
    print_result "INFO" "Skipping Linux service checks outside a Linux runtime."
    print_recommendation "Run this script in a systemd-based Linux environment to list running services."
    return
  fi

  if ! command_exists systemctl; then
    print_result "INFO" "systemctl is not available on this system."
    print_recommendation "Use the service manager for this distribution to review running services."
    return
  fi

  running_services=$(systemctl list-units --type=service --state=running --no-pager --no-legend 2>/dev/null)
  service_count=$(printf '%s\n' "$running_services" | sed '/^[[:space:]]*$/d' | wc -l)

  if [[ "$service_count" -eq 0 ]]; then
    print_result "OK" "No running systemd services were reported."
  else
    print_result "INFO" "$service_count running systemd service(s) found."
    print_command_output "$running_services"
    print_recommendation "Review running services and disable anything unnecessary for this system's purpose."
  fi
}

check_failed_ssh_logins() {
  print_section "Failed SSH Login Attempts"

  local failed_logins=""

  if ! is_linux_environment; then
    print_result "INFO" "Skipping SSH authentication log checks outside a Linux runtime."
    print_recommendation "Run this script in WSL, Ubuntu, Debian, or another Linux environment to review Linux authentication logs."
    return
  fi

  if [[ -r /var/log/auth.log ]]; then
    failed_logins=$(grep -i "Failed password" /var/log/auth.log | tail -n 10)
  elif [[ -r /var/log/secure ]]; then
    failed_logins=$(grep -i "Failed password" /var/log/secure | tail -n 10)
  elif command_exists journalctl; then
    failed_logins=$(journalctl -u ssh -u sshd --no-pager 2>/dev/null | grep -i "Failed password" | tail -n 10)
  fi

  if [[ -z "$failed_logins" ]]; then
    print_result "OK" "No failed SSH password attempts were found in readable logs."
    print_recommendation "If SSH is enabled, keep reviewing authentication logs regularly."
  else
    print_result "WARN" "Recent failed SSH password attempts were found."
    print_command_output "$failed_logins"
    print_recommendation "Investigate repeated source IPs, disable password SSH login when possible, and consider rate limiting."
  fi
}

print_summary() {
  print_section "Audit Summary"

  print_field "OK results" "$OK_COUNT"
  print_field "Warnings" "$WARN_COUNT"
  print_field "High risk" "$HIGH_COUNT"
  print_field "Info items" "$INFO_COUNT"

  if [[ "$HIGH_COUNT" -gt 0 ]]; then
    print_result "HIGH" "High-risk findings need prompt review."
  elif [[ "$WARN_COUNT" -gt 0 ]]; then
    print_result "WARN" "Warnings were found. Review the recommendations above."
  else
    print_result "OK" "No warnings or high-risk findings were reported by these beginner checks."
  fi
}

print_banner
check_system_information
check_logged_in_users
check_sudo_users
check_uid_zero_accounts
check_file_permissions
check_world_writable_files
check_open_ports
check_running_services
check_failed_ssh_logins
print_summary

echo
echo "Audit complete."
