FROM php:8.2-fpm-alpine

RUN apk add --no-cache \
        freetype \
        libjpeg-turbo \
        libpng \
        libwebp \
        nginx \
        supervisor \
    && apk add --no-cache --virtual .build-deps \
        freetype-dev \
        libjpeg-turbo-dev \
        libpng-dev \
        libwebp-dev \
    && docker-php-ext-configure gd \
        --with-freetype \
        --with-jpeg \
        --with-webp \
    && docker-php-ext-install -j"$(nproc)" \
        gd \
        mysqli \
        opcache \
    && apk del .build-deps \
    && rm -rf /tmp/* /var/cache/apk/*

COPY docker/php.ini "$PHP_INI_DIR/conf.d/99-custom.ini"
COPY docker/php-fpm.conf /usr/local/etc/php-fpm.d/zz-custom.conf
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

RUN addgroup -g 1001 -S appgroup \
    && adduser -u 1001 -S appuser -G appgroup \
    && mkdir -p /run/php-fpm /run/nginx /var/log/nginx \
    && mkdir -p /var/log/supervisord \
    && chown -R appuser:appgroup /run/php-fpm /run/nginx /var/log/nginx /var/lib/nginx /var/log/supervisord

WORKDIR /var/www/html
COPY --chown=appuser:appgroup . .

RUN rm -f qa-config-example.php .htaccess-example \
    && find /var/www/html -type d -exec chmod 755 {} \; \
    && find /var/www/html -type f -exec chmod 644 {} \; \
    && chmod -R 775 /var/www/html/qa-cache

USER appuser

EXPOSE 8080

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
