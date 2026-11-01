# initial image
FROM debian:bookworm

# port documentation
EXPOSE 3306

# app dependencies: mariadb-server installation (run while building)
RUN apt-get update && apt-get install -y mariadb-server

# folder used to store the socket and the PID file
RUN mkdir -p /run/mysqld && chown mysql:mysql /run/mysqld

# copy a file from this machine to the image
# COPY origin dest
COPY conf/mariadb.cnf /etc/mysql/mariadb.conf.d/99-inception.cnf

# copy the script (to create env variables)
COPY tools/init.sh /usr/local/bin/init.sh

# execution permission
RUN chmod +x /usr/local/bin/init.sh

# define what will run during the initialization (the script)
ENTRYPOINT ["/usr/local/bin/init.sh"]
