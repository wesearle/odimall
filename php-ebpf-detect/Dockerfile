# Single-process PHP only (no nginx / supervisord) so Odigos resolves language=php.
FROM php:8.3-cli-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

COPY app/index.php /var/www/html/index.php
WORKDIR /var/www/html

EXPOSE 8080

# Built-in server with index.php as router for /health and /demo/post-exploit.
CMD ["php", "-S", "0.0.0.0:8080", "-t", "/var/www/html", "/var/www/html/index.php"]
