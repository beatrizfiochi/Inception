# initial image
FROM debian:bookworm

# port documentation (port used by php-fpm)
EXPOSE 9000

# app dependencies: php-fpm, php-mysql and curl installation (run while building)
RUN apt-get update && apt-get install -y php8.2-fpm php8.2-mysql curl

# download wp-cli (wordpress command)
RUN curl -o /usr/local/bin/wp -L \
        https://github.com/wp-cli/wp-cli/releases/download/v2.12.0/wp-cli-2.12.0.phar \
    && chmod +x /usr/local/bin/wp

# copy a file from this machine to the image - on this case replace one by the other
# COPY origin dest
COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf

# copy the script
COPY tools/setup.sh /usr/local/bin/setup.sh

# execution permission
RUN chmod +x /usr/local/bin/setup.sh

# work folder
WORKDIR /var/www/html

# define what will run during the initialization (the script)
ENTRYPOINT ["/usr/local/bin/setup.sh"]
