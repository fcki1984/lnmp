#!/usr/bin/env bash
# Post-Install Startup, Cleanup & Verification (Debian 13+, Native Systemd)

Add_LNMP_Startup()
{
    Echo_Blue "[+] Installing lnmp CLI manager & enabling systemd services..."
    cp "${cur_dir}/conf/lnmp" /usr/local/bin/lnmp
    chmod 755 /usr/local/bin/lnmp
    ln -sf /usr/local/bin/lnmp /bin/lnmp

    StartUp nginx
    StartOrStop start nginx

    if [ "${DBSelect:-0}" != "0" ]; then
        StartUp mysql
        StartOrStop start mysql
    fi

    StartUp php-fpm
    StartOrStop start php-fpm
}

Check_Nginx_Files()
{
    isNginx=""
    if [[ -s /usr/local/nginx/conf/nginx.conf && -x /usr/local/nginx/sbin/nginx ]]; then
        Echo_Green "Nginx: OK ($(/usr/local/nginx/sbin/nginx -v 2>&1))"
        isNginx="ok"
    else
        Echo_Red "Error: Nginx install failed."
    fi
}

Check_DB_Files()
{
    isDB=""
    if [ "${DBSelect:-0}" = "0" ]; then
        Echo_Green "MySQL: Skipped"
        isDB="ok"
    elif [[ -x /usr/local/mysql/bin/mysql && -x /usr/local/mysql/bin/mysqld && -s /etc/my.cnf ]]; then
        Echo_Green "MySQL: OK ($(/usr/local/mysql/bin/mysqld --version 2>&1))"
        isDB="ok"
    else
        Echo_Red "Error: MySQL install failed."
    fi
}

Check_PHP_Files()
{
    isPHP=""
    if [[ -x /usr/local/php/sbin/php-fpm && -s /usr/local/php/etc/php.ini && -x /usr/local/php/bin/php ]]; then
        Echo_Green "PHP: OK ($(/usr/local/php/bin/php -v | head -n 1))"
        isPHP="ok"
    else
        Echo_Red "Error: PHP install failed."
    fi
}

Clean_DB_Src_Dir()
{
    echo "Cleaning MySQL build directory..."
    if [ -n "${Mysql_Ver:-}" ]; then
        rm -rf "${cur_dir}/src/${Mysql_Ver}" "${cur_dir}/src/${Mysql_Ver}-linux-glibc2.28-${DB_ARCH}"
    fi
}

Clean_PHP_Src_Dir()
{
    echo "Cleaning PHP build directory..."
    if [ -n "${Php_Ver:-}" ]; then
        rm -rf "${cur_dir}/src/${Php_Ver}"
    fi
}

Clean_Web_Src_Dir()
{
    echo "Cleaning Nginx build directory..."
    rm -rf "${cur_dir}/src/${Nginx_Ver}" "${cur_dir}/src/${NgxFancyIndex_Ver}"
}

Print_Success_Info()
{
    Clean_Web_Src_Dir
    echo "+------------------------------------------------------------------------+"
    echo "|               LNMP ${LNMP_Ver} Installation Completed                 |"
    echo "+------------------------------------------------------------------------+"
    echo "|  Service control: lnmp {start|stop|reload|restart|kill|status}         |"
    echo "|  Add VirtualHost: lnmp vhost add                                       |"
    echo "|  Manage SSL:      lnmp ssl add                                         |"
    echo "|  Manage MySQL:    lnmp database {add|list|del|edit}                    |"
    echo "|  Default webroot: ${Default_Website_Dir}"
    if [ "${Install_phpMyAdmin:-n}" = "y" ]; then
        echo "|  phpMyAdmin:      http://<server-ip>/phpmyadmin/ (restrict or rename!) |"
    fi
    if [ "${DBSelect:-0}" != "0" ]; then
        echo "|  MySQL root pass: ${DB_Root_Password}"
    fi
    echo "+------------------------------------------------------------------------+"
    lnmp status || true
    ss -ntl || true
    local stop_time
    stop_time="$(date +%s)"
    echo "Install completed in $(((stop_time - ${start_time:-stop_time}) / 60)) minutes."
    Echo_Green "LNMP ${LNMP_Ver} is ready!"
}

Print_Failed_Info()
{
    rm -f /bin/lnmp /usr/local/bin/lnmp
    Echo_Red "Sorry, LNMP installation failed! Check /root/lnmp-install.log for details."
    return 1
}

Check_LNMP_Install()
{
    echo "============================== Check install =============================="
    Check_Nginx_Files
    Check_DB_Files
    Check_PHP_Files
    if [[ "${isNginx}" = "ok" && "${isDB}" = "ok" && "${isPHP}" = "ok" ]]; then
        Print_Success_Info
    else
        Print_Failed_Info
        exit 1
    fi
}
