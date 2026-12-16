#!/usr/bin/env bash
# Standalone Nginx or MySQL installer (Debian 13+)

Install_Only_Nginx()
{
    clear
    echo "+-----------------------------------------------------------------------+"
    echo "|            Install Standalone Nginx for Debian 13+                    |"
    echo "+-----------------------------------------------------------------------+"

    if [ -x /usr/local/nginx/sbin/nginx ]; then
        Echo_Red "Nginx is already installed at /usr/local/nginx."
        exit 1
    fi

    Memory_Allocator_Selection
    Press_Install
    Print_Sys_Info
    Check_Hosts
    Add_Swap
    Set_Timezone
    Deb_InstallNTP
    Deb_Dependent
    Deb_Lib_Opt
    Check_Download

    Install_Nginx
    StartUp nginx
    StartOrStop start nginx
    Clean_Web_Src_Dir
    Check_Nginx_Files

    if [ "${isNginx}" = "ok" ]; then
        Echo_Green "Standalone Nginx installed and started successfully."
    else
        Echo_Red "Standalone Nginx installation failed."
        exit 1
    fi
}

Install_Only_Database()
{
    clear
    echo "+-----------------------------------------------------------------------+"
    echo "|        Install Standalone MySQL (8.4 LTS / 9.7 LTS) for Debian 13+    |"
    echo "+-----------------------------------------------------------------------+"

    if [ -x /usr/local/mysql/bin/mysqld ]; then
        Echo_Red "MySQL is already installed at /usr/local/mysql."
        exit 1
    fi

    DB_Selection
    if [ "${DBSelect}" = "0" ]; then
        echo "No database selected. Exiting."
        exit 0
    fi
    Memory_Allocator_Selection
    Resolve_Selected_Versions

    Press_Install
    Print_Sys_Info
    Check_Hosts
    Add_Swap
    Set_Timezone
    Deb_InstallNTP
    Deb_Dependent
    Deb_Lib_Opt
    Check_Download

    Install_MySQL
    TempMycnf_Clean
    Clean_DB_Src_Dir
    StartOrStop start mysql
    Check_DB_Files

    if [ "${isDB}" = "ok" ]; then
        Echo_Green "Standalone MySQL (${Mysql_Ver}) installed and started successfully."
        Echo_Green "MySQL root password: ${DB_Root_Password}"
    else
        Echo_Red "Standalone MySQL installation failed."
        exit 1
    fi
}
