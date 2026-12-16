#!/usr/bin/env bash
# ImageMagick 7 (Source Build with WebP/AVIF/HEIC) & PECL Imagick Installer (Debian 13+)

Install_ImageMagic()
{
    echo "====== Installing ImageMagick (${ImageMagick_Tag}) + Imagick (${Imagick_Ver}) ======"
    Press_Start

    rm -f "${PHP_Path}/conf.d/008-imagick.ini"
    Addons_Get_PHP_Ext_Dir
    zend_ext="${zend_ext_dir}imagick.so"
    rm -f "${zend_ext}"

    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get --no-install-recommends install -y \
        libjpeg-dev libpng-dev libtiff-dev libwebp-dev libavif-dev libheif-dev \
        libfreetype-dev liblcms2-dev libopenjp2-7-dev libxml2-dev liblzma-dev zlib1g-dev

    cd "${cur_dir}/src" || exit 1
    if [ -x /usr/local/imagemagick/bin/magick ]; then
        echo "ImageMagick 7 already exists at /usr/local/imagemagick."
    else
        local im_url="https://github.com/ImageMagick/ImageMagick/archive/refs/tags/${ImageMagick_Tag}.tar.gz"
        local im_tarball="${ImageMagick_Ver}.tar.gz"
        Download_Files "${im_url}" "${im_tarball}" || exit 1
        Verify_Tarball "${im_tarball}" "${im_url}" || exit 1
        Tar_Cd "${im_tarball}" "${ImageMagick_Ver}"

        ./configure --prefix=/usr/local/imagemagick --with-modules --with-webp=yes --with-heic=yes --with-jpeg=yes --with-png=yes --with-tiff=yes --with-freetype=yes
        Make_Install
        cd "${cur_dir}/src" || exit 1
        rm -rf "${cur_dir}/src/${ImageMagick_Ver}"

        echo '/usr/local/imagemagick/lib' > /etc/ld.so.conf.d/imagemagick.conf
        ldconfig
        ln -sf /usr/local/imagemagick/bin/magick /usr/local/bin/magick
    fi

    local pecl_url="https://pecl.php.net/get/${Imagick_Ver}.tgz"
    Download_Files "${pecl_url}" "${Imagick_Ver}.tgz" || exit 1
    Verify_Tarball "${Imagick_Ver}.tgz" "${pecl_url}" || exit 1
    Tar_Cd "${Imagick_Ver}.tgz" "${Imagick_Ver}"

    Prepare_PHP_Ext_Build
    export PKG_CONFIG_PATH="/usr/local/imagemagick/lib/pkgconfig:${PKG_CONFIG_PATH}"
    "${PHP_Path}/bin/phpize"
    ./configure --with-php-config="${PHP_Path}/bin/php-config" --with-imagick=/usr/local/imagemagick
    Make_Install
    cd "${cur_dir}/src" || exit 1
    rm -rf "${cur_dir}/src/${Imagick_Ver}"

    cat >"${PHP_Path}/conf.d/008-imagick.ini" <<EOF
extension=imagick.so
EOF

    if [ -s "${zend_ext}" ] && [ -x /usr/local/imagemagick/bin/magick ]; then
        Restart_PHP
        Echo_Green "====== ImageMagick 7 + Imagick installed successfully ======"
    else
        rm -f "${PHP_Path}/conf.d/008-imagick.ini"
        Echo_Red "ImageMagick / Imagick install failed!"
        exit 1
    fi
}

Uninstall_ImageMagick()
{
    echo "Uninstalling ImageMagick & Imagick..."
    Press_Start
    rm -f "${PHP_Path}/conf.d/008-imagick.ini"
    rm -rf /usr/local/imagemagick
    rm -f /etc/ld.so.conf.d/imagemagick.conf /usr/local/bin/magick
    ldconfig
    Restart_PHP
    Echo_Green "Uninstall ImageMagick completed."
}
