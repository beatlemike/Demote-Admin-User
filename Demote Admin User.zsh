#!/bin/zsh --no-rcs

####################################################################################################
#
# Demote Admin User
#
####################################################################################################
#
# Description
#
#   Demotes the current console user from admin to standard at login. Skips demotion if the
#   account is already standard or is in the exclusion list supplied via a Jamf parameter.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Global Variables
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Jamf Parameters
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

exclusions_raw="${4}"                   # Comma-separated list of accounts exempt from demotion

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# User
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Get the logged in user and their home folder
logged_in_user=$(/usr/bin/stat -f %Su /dev/console)
user_home=$(/usr/bin/dscl . -read "/Users/$logged_in_user" NFSHomeDirectory | /usr/bin/awk '{print $2}')

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Use the user's Logs folder if someone's logged in, otherwise the system Logs folder
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
    log_dir="/Library/Logs/ORG"
else
    log_dir="$user_home/Library/Logs/ORG"
fi
log_name="Demote Admin User $(/bin/date "+%Y-%m-%d %H.%M.%S").log"
logfile="$log_dir/$log_name"

####################################################################################################
#
# Functions
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Logs a timestamped message to terminal and log file
logMe() {
    local msg="$1"
    local notimestamp="$2"

    if [[ -z "$msg" || -n "$notimestamp" ]]; then
        echo "$msg"
        [[ -n "$logfile" ]] && echo "$msg" >> "$logfile"
        return
    fi

    local ts
    ts=$(date "+%b %e %T")

    echo "$ts $msg"
    [[ -n "$logfile" ]] && echo "$ts $msg" >> "$logfile"
}

# Logs a success message
logSuccess() {
    logMe "✅ $1"
}

# Logs a warning message
logWarn() {
    logMe "⚠️ $1"
}

# Logs an error message
logError() {
    logMe "❌ $1"
}

# Logs the closing banner and exits with the given code
exitScript() {
    logMe ""
    logMe "================================================================" "banner"
    if [[ "$1" -eq 0 ]]; then
        logMe " ✅ Demote Admin User Complete" "banner"
    else
        logMe " ❌ Demote Admin User Failed ($1)" "banner"
    fi
    logMe "================================================================" "banner"

    exit "$1"
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# isExcluded
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Returns 0 if the given username is in the exclusions_raw list, 1 if not
isExcluded() {
    local user="$1"
    local IFS=","
    local acct
    for acct in ${=exclusions_raw}; do
        acct="${acct// /}"
        if [[ "$user" == "$acct" ]]; then
            return 0
        fi
    done
    return 1
}

####################################################################################################
#
# Do The Thing
#
####################################################################################################

/bin/mkdir -p "$log_dir"
[[ "$log_dir" == "$user_home"* ]] && /usr/sbin/chown -R "$logged_in_user" "$log_dir"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Begin Log
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "================================================================" "banner"
logMe " Demote Admin User" "banner"
logMe "================================================================" "banner"
logMe ""

# Confirm a valid user is logged in
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
    logError "No valid console user detected (got: '${logged_in_user}')"
    exitScript 1
fi

logSuccess "Console user: $logged_in_user"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Exclusion Check
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Exclusion Check" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

if [[ -n "$exclusions_raw" ]] && isExcluded "$logged_in_user"; then
    logWarn "'$logged_in_user' is in the exclusion list. Skipping demotion."
    exitScript 0
fi

logSuccess "'$logged_in_user' is not in the exclusion list"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Admin Check and Demotion
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Admin Check and Demotion" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Check if the user is currently an admin
if ! /usr/sbin/dseditgroup -o checkmember -m "$logged_in_user" admin &>/dev/null; then
    logWarn "'$logged_in_user' is already a standard user. Nothing to do."
    exitScript 0
fi

# Demote the user from admin to standard
logMe "Demoting '$logged_in_user' from admin to standard..."
if /usr/sbin/dseditgroup -o edit -d "$logged_in_user" -t user admin; then
    logSuccess "'$logged_in_user' successfully demoted to standard user"
else
    logError "Failed to demote '$logged_in_user'. Check permissions."
    exitScript 1
fi

####################################################################################################
#
# Exit
#
####################################################################################################

exitScript 0