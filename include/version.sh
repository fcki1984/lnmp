#!/usr/bin/env bash
# Official upstream versions & verified HTTPS sources (Debian 13+ LNMP Edition)

LNMP_Ver='3.0-debian13'

# Nginx (official stable: nginx-1.30.9, mainline: nginx-1.31.11)
Nginx_Ver='nginx-1.30.9'
NgxFancyIndex_Tag='v0.6.0'
NgxFancyIndex_Ver='ngx-fancyindex-0.6.0'

# MySQL LTS versions
Mysql_84_Ver='mysql-8.4.13.1'
Mysql_97_Ver='mysql-9.7.4.1'

# PHP versions (8.4 / 8.5 / 8.6)
Php_84_Ver='php-8.4.28'
Php_85_Ver='php-8.5.13'
Php_86_Ver='php-8.6.0'

# Resolve selected MySQL & PHP versions
Resolve_Selected_Versions()
{
    case "${DBSelect:-1}" in
        0)
            Mysql_Ver=''
            ;;
        1)
            Mysql_Ver="${Mysql_84_Ver}"
            ;;
        2)
            Mysql_Ver="${Mysql_97_Ver}"
            ;;
        *)
            Mysql_Ver="${Mysql_84_Ver}"
            ;;
    esac

    case "${PHPSelect:-1}" in
        1)
            Php_Ver="${Php_84_Ver}"
            ;;
        2)
            Php_Ver="${Php_85_Ver}"
            ;;
        3)
            Php_Ver="${Php_86_Ver}"
            ;;
        *)
            Php_Ver="${Php_84_Ver}"
            ;;
    esac
}

Resolve_Selected_Versions

# Web & Admin Tools
PhpMyAdmin_Ver='phpMyAdmin-5.2.3-all-languages'
AcmeSh_Ver='3.1.8'

# Addons & PECL Extensions (all fetched from official upstream HTTPS sources)
ImageMagick_Tag='7.1.2-38'
ImageMagick_Ver="ImageMagick-${ImageMagick_Tag}"
Imagick_Ver='imagick-3.8.1'
Redis_Stable_Ver='redis-8.12.2'
PHPRedis_Ver='redis-6.3.0'
Memcached_Ver='memcached-1.6.47'
PHP8Memcached_Ver='memcached-3.4.0'
PHP8Memcache_Ver='memcache-8.2'
PHPApcu_Ver='apcu-5.1.28'
PHPSwoole_Ver='swoole-6.3.1'
PHPImap_Ver='imap-1.0.3'
