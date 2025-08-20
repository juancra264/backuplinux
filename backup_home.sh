#!/bin/bash

# #############################################################################
## Set Colors for echo messages
# #############################################################################
red=$(tput setaf 1)
green=$(tput setaf 2)
blue=$(tput setaf 4)
magenta=$(tput setaf 5)
cyan=$(tput setaf 6)
reset=$(tput sgr0)

# #############################################################################
## Global Variables
# #############################################################################
backup_date=$(date +"%Y%m%d_%H%M%S")
# Get the real path of the current script
SCRIPT_REAL_PATH=$(realpath "$0")
# To get just the directory of the script
SCRIPT_PATH=$(dirname "$SCRIPT_REAL_PATH")
# Source the config file to load variables
source $SCRIPT_PATH/config.sh
# #############################################################################
# ## Functions Declarations
# #############################################################################

f_check_root() {
  # Function check user root
  if (($EUID == 0)); then
    # If user is root, continue to the next function
    continue   
  else
    # If user not is root, print message and exit script
    echo "${red}Please run this script as root !${reset}"
    exit
  fi
}


send_discord_msg() {
  # Define a function to send a message
  local message=$1

  # Construct payload
  local payload=$(cat <<EOF
{
  "content": "$message"
}
EOF
  )
  # Send POST request to Discord Webhook
  curl -H "Content-Type: application/json" -X POST -d "$payload" $discord_url
}


f_sync_2_control2() {
  # Send Message to discord channel
  backup_date=$(date +"%Y%m%d_%H%M%S")
  send_discord_msg "$backup_date - Sync from $server started with $replica_server"
  # sync files to replica server:
  rsync -avP $home_path/homelab $replica_server:$home_path/
  rsync -avP $home_path/cheat-sheets $replica_server:$home_path/
  rsync -avP $home_path/docs $replica_server:$home_path/
  rsync -avP $home_path/jraweb $replica_server:$home_path/
  rsync -avP $home_path/nettools $replica_server:$home_path/
  # Send Message to discord channel
  backup_date=$(date +"%Y%m%d_%H%M%S")
  send_discord_msg "$backup_date - Sync done from $server with $replica_server"
}


f_backup_2_tar_home(){
  # Take a Home backup
  backup_date=$(date +"%Y%m%d_%H%M%S")
  send_discord_msg "$backup_date - tar $server home directory started"

  echo "${green} Taking the TAR backup from home${reset}"
  tar -cpvzf $backup_tar \
          --exclude=$home_path/.local/* \
          --exclude=$home_path/homelab/terraform/aws-radutech/.terraform \
          --exclude=$home_path/.cache/*  \
          $home_path

  # Start all other containers
  echo "${green}Chaning the ownership${reset}"
  chown $home_user:$home_user $backup_tar
  # Moving tar file
  echo "${green}Moving the backup from the server${reset}"

  ## Movining the tar backup to remote repo
  rclone move $backup_tar $rclone_remote_tar
  ## Cleaning the remote repo to just have the 30d files
  rclone delete $rclone_remote_tar --min-age 30d

  backup_date=$(date +"%Y%m%d_%H%M%S")
  send_discord_msg "$backup_date - tar $server home directory done!"
}


f_rclone_sync_home(){
  backup_date=$(date +"%Y%m%d_%H%M%S")
  send_discord_msg "$backup_date - syncing $server home directory starting"
  rclone -L sync $home_path $rclone_remote
  backup_date=$(date +"%Y%m%d_%H%M%S")
  send_discord_msg "$backup_date - syncing $server home directory done!"
}


# #############################################################################
# The sub main function, use to call neccessary functions of installation
# #############################################################################
f_sub_main() {
  #f_sync_2_control2
  f_backup_2_tar_home
  f_rclone_sync_home
  sleep 1
}


# #############################################################################
# The main function
# #############################################################################
f_main() {
  ## To check is the user is root:
  # f_check_root
  ## If not need it go direct to the funtions
  if command -v rsync >/dev/null 2>&1; then
    if command -v rclone >/dev/null 2>&1; then
      echo "All is installed."
      f_sub_main
    else
      echo "rclone is not installed."
      backup_date=$(date +"%Y%m%d_%H%M%S")
      send_discord_msg "$backup_date - rclone is not installed"
    fi
  else
    echo "rsync is not installed."
    backup_date=$(date +"%Y%m%d_%H%M%S")
    send_discord_msg "$backup_date - rsync is not installed"
  fi
}


# Call the main function.
f_main
exit
