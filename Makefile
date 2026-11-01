# VARIABLES

# docker compose command with the path to the compose file
# (-f is needed because the file is inside srcs/, not in the root)
COMPOSE  = docker compose -f srcs/docker-compose.yml

# host folder where the named volumes store their data (required by the subject)
DATA_DIR = /home/bfiochi-/data

# RULES

# default rule (runs when typing only "make")
all: up

# create the volume folders (docker does not create them with "o: bind"),
# then build the images and start the containers in the background
up:
	mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
	$(COMPOSE) up -d --build

# stop and remove the containers and the network
# (images, volumes and data are kept)
down:
	$(COMPOSE) down

# same as down, and also remove this project's images and docker volumes
# (the data in DATA_DIR is kept: "o: bind" volumes do not delete host files)
clean:
	$(COMPOSE) down --rmi all --volumes

# same as clean, and also delete all data (database and wordpress files)
# sudo: the files belong to container users (mysql uid 100, www-data uid 33)
fclean: clean
	sudo rm -rf $(DATA_DIR)

# rebuild everything from scratch, keeping the data
re: clean all

# these rules are actions, not file names
.PHONY: all up down clean fclean re
