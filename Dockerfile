FROM php:8.0.7-apache

# [중요] Debian Buster 저장소 만료 문제 해결
RUN echo "deb http://archive.debian.org/debian buster main" > /etc/apt/sources.list && \
    echo "deb http://archive.debian.org/debian buster-updates main" >> /etc/apt/sources.list && \
    echo "deb http://archive.debian.org/debian-security buster/updates main" >> /etc/apt/sources.list

# 1. 필수 패키지 및 git 설치
RUN apt-get -o Acquire::Check-Valid-Until=false update && apt-get install -y \
    git \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    && rm -rf /var/lib/apt/lists/*

# 2. PHP 확장 모듈 설치 (GD, MySQLi)
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) gd mysqli pdo_mysql

# 3. Apache mod_rewrite 활성화
RUN a2enmod rewrite

# 4. php.ini 설정값 주입
RUN echo "short_open_tag = On" > /usr/local/etc/php/conf.d/zeroboard.ini \
    && echo "display_errors = On" >> /usr/local/etc/php/conf.d/zeroboard.ini \
    && echo "error_reporting = E_ALL & ~E_NOTICE & ~E_DEPRECATED & ~E_WARNING" >> /usr/local/etc/php/conf.d/zeroboard.ini \
    && echo "date.timezone = Asia/Seoul" >> /usr/local/etc/php/conf.d/zeroboard.ini \
    && echo "upload_max_filesize = 20M" >> /usr/local/etc/php/conf.d/zeroboard.ini \
    && echo "post_max_size = 20M" >> /usr/local/etc/php/conf.d/zeroboard.ini

# 5. 소스코드 다운로드 (Git Clone)
WORKDIR /var/www/html
RUN rm -rf * \
    && git clone https://github.com/zeroboard4/zeroboard4-php8 .

# 6. 폴더 생성 및 권한 설정 (여기가 수정됨)
# data, icon 폴더가 없으면 만들고 나서(mkdir) 권한을 줍니다.
RUN mkdir -p data icon \
    && chmod 707 data icon \
    && chown -R www-data:www-data /var/www/html
