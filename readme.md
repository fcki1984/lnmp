# LNMP (Debian 13+ Personal Edition)

专为 **Debian 13 (trixie) 及以上 64 位系统** 重构的精简 LNMP 源码编译一键环境（面向 Nextcloud、自建图库等自托管服务）。

## 重构特性

* **纯官方 HTTPS 源 + 严格校验**：彻底清除第三方不可信镜像（`vpser.net`、`lnmp.org`、阿里云旧源、`rpmfind`、`fossies` 等）和仓库内预置的历史压缩包/探针；所有下载强制 HTTPS（TLS 1.2+，无 `--no-check-certificate`），支持归档完整性检查、PHP 官方 SHA-256 校验与 Composer SHA-384 签名校验。
* **专注 Debian 13+ & 原生 Systemd**：移除 CentOS/RHEL/Ubuntu/32 位/SysV `init.d`、Apache/LNMPA/LAMP、MariaDB、PureFTPd、PHP 5–8.3、MySQL 5.1–8.0 等所有历史代码；直接复用 Debian 13 系统级现代开发库（OpenSSL 3.5、PCRE2、ICU、libzip、libavif、libwebp、libsodium 等）。
* **核心源码编译栈**：
  * **Nginx**：`1.30.9`（启用 HTTP/2、HTTP/3 QUIC、系统 OpenSSL 3 与 PCRE2）
  * **MySQL**：`8.4 LTS`（`8.4.13.1`） / `9.7 LTS`（`9.7.4.1`）（默认官方源码编译，可选官方 `glibc2.28` 二进制包）
  * **PHP**：`8.4`（`8.4.28`） / `8.5`（`8.5.13`） / `8.6`（`8.6.0`）（自动适配 PHP 8.5+ 内置 OPcache，默认开启 Nextcloud/图库常用扩展 `gd+webp+avif`、`exif`、`fileinfo`、`bz2`、`sodium`、`gmp`、`intl`、`zip`、`opcache`）
* **完整扩展与运维工具**：保留 Redis（+ `phpredis`）、Memcached（+ `php-memcached`/`php-memcache`）、ImageMagick 7（含 WebP/AVIF/HEIC）+ `imagick`、APCu、OPcache、Swoole、Exif、Fileinfo、LDAP、Bz2、Sodium、phpMyAdmin，以及原生 `systemd` 版 `lnmp` CLI 和 `tools/` 运维脚本。（注：Debian 13 已移除 `uw-imap`/`libc-client-dev`，故不包含 IMAP 扩展。）

## 系统要求

* **操作系统**：Debian 13 (trixie) 及以上
* **架构**：64 位 `x86_64` 或 `aarch64`
* **权限**：`root` 用户
* **内存建议**：源码编译 MySQL 8.4/9.7 建议 >= 4GB 内存（或启用 `lnmp.conf` 中的 `Enable_Swap='y'` 自动创建 swap）

## 快速开始

### 1. 安装 LNMP

```bash
git clone -b refactor/debian13 https://github.com/fcki1984/lnmp.git
cd lnmp
# 按需调整配置（时区、PHP 内存/上传限制、是否安装 phpMyAdmin/Composer 等）
vim lnmp.conf
# 开始安装
./install.sh lnmp
```

也支持单独安装组件或多版本 PHP：

```bash
./install.sh nginx   # 仅编译安装 Nginx
./install.sh db      # 仅安装 MySQL 8.4 LTS / 9.7 LTS
./install.sh mphp    # 安装额外的 PHP 8.4 / 8.5 / 8.6（/usr/local/php8.x）
```

无人值守安装示例（MySQL 8.4 LTS 源码编译 + PHP 8.4 + glibc malloc）：

```bash
LNMP_Auto="y" DBSelect="1" Bin="n" DB_Root_Password="YourStrongPassword" PHPSelect="1" SelectMalloc="1" ./install.sh lnmp
```

### 2. 安装常用扩展（推荐 Nextcloud / 图库）

```bash
./addons.sh install redis
./addons.sh install apcu
./addons.sh install imagemagick
```

支持的全部扩展：`redis`、`memcached`、`opcache`、`apcu`、`imagemagick`、`swoole`、`exif`、`fileinfo`、`ldap`、`bz2`、`sodium`。

### 3. 日常管理（`lnmp` 命令，底层全部为 `systemd`）

```bash
lnmp {start|stop|reload|restart|kill|status}
lnmp {nginx|mysql|php-fpm|php-fpm8.4|php-fpm8.5|php-fpm8.6} {start|stop|reload|restart|status}
lnmp vhost {add|list|del}
lnmp database {add|list|edit|del}
lnmp ssl add
```

### 4. 组件升级与卸载

```bash
./upgrade.sh {nginx|mysql|php|mphp|phpmyadmin}
./uninstall.sh
```

### 5. Nextcloud 配置模板

仓库内置了适配 Debian 13 + Nginx 1.30+ + PHP 8.4/8.5/8.6 的 Nextcloud 示例配置：
`/usr/local/nginx/conf/example/nextcloud-example.conf`（源码位于 `conf/example/nextcloud-example.conf`）。

## 常用运维脚本（`tools/`）

* `tools/backup.sh`：网站目录与 MySQL 定时备份脚本（支持按天数自动清理）
* `tools/cut_nginx_logs.sh`：Nginx 日志按日切割与归档
* `tools/check502.sh`：502 自动检测并重启 `php-fpm.service`
* `tools/fail2ban.sh`：通过 Debian 官方 APT 安装并配置 `systemd` 后端的 Fail2ban
* `tools/reset_mysql_root_password.sh`：使用 `--init-file` 安全重置 MySQL 8.4/9.7 root 密码
* `tools/remove_disable_function.sh` / `tools/remove_open_basedir_restriction.sh`：按需放开 PHP 禁用函数或目录隔离
