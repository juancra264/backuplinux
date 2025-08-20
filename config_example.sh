#!/usr/bin/env bash
home_path="/home/{{user}}"
home_user="{{user}}"
server="{{server}}"
replica_server="{{server_fqdn}}"
backup_tar="{{server_Name}}Home_$backup_date.tar.gz"
rclone_remote_tar="{{rclone_remote}}:{{rclone_remote_folder_tar}}"
rclone_remote="{{rclone_remote}}:{{rclone_remote_folder}}"
discord_url="{{webhook_url}}"

