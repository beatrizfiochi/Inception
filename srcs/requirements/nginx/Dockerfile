# initial image
FROM debian:bookworm

# port documentation
EXPOSE 443

# app dependencies: nginx installation (run while building)
RUN apt-get update && apt-get install -y nginx openssl

# remove welcome nginx page
RUN rm -f /var/www/html/index.nginx-debian.html

# generate the SSL certificate
RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/inception.key \
        -out /etc/nginx/ssl/inception.crt \
        -subj "/CN=bfiochi-.42.fr"

# copy a file from this machine to the image
# COPY origin dest
COPY conf/nginx.conf /etc/nginx/conf.d/nginx.conf

# remove the standard website from debian
RUN rm /etc/nginx/sites-enabled/default

# standard command to initialize the container
# -g: global (allows pass a configuration directive through the command line)
# nginx turns the PID 1
CMD ["nginx", "-g", "daemon off;"]
