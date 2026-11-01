# Developer documentation

This document explains how to set up, build and manage the Inception stack as a developer.

## Setting up the environment from scratch

### Prerequisites

- A Linux virtual machine (the project was developed on Debian/Ubuntu)
- Docker Engine with the Docker Compose plugin (`docker compose version` must work)
- `make` and `openssl` (`openssl` is only used to generate passwords)
- `sudo` rights
- Port **443** must be free on the host

### 1. Clone the repository

```bash
git clone <repository-url> Inception
cd Inception
```

### 2. Create the environment file

Create `srcs/.env`. It holds the non-sensitive configuration and is loaded into the containers by `env_file` in `docker-compose.yml`:

```env
DOMAIN_NAME=bfiochi-.42.fr
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
WP_TITLE=Inception
WP_ADMIN_USER=<admin login>
WP_ADMIN_EMAIL=<admin email>
WP_USER=<second user login>
WP_USER_EMAIL=<second user email>
```

| Variable         | Used by          | Meaning                                                             |
|------------------|------------------|---------------------------------------------------------------------|
| `DOMAIN_NAME`    | WordPress        | URL of the website (`https://` is added by the script)              |
| `MYSQL_DATABASE` | MariaDB, WordPress | Name of the WordPress database                                    |
| `MYSQL_USER`     | MariaDB, WordPress | MariaDB user that WordPress uses (not `root`)                     |
| `WP_TITLE`       | WordPress        | Title of the website                                                |
| `WP_ADMIN_USER`  | WordPress        | Administrator login. **Must not contain `admin` or `administrator`** (any case) |
| `WP_ADMIN_EMAIL` | WordPress        | Administrator email (must have a valid format; no email is sent)    |
| `WP_USER`        | WordPress        | Login of the second user (role `author`)                            |
| `WP_USER_EMAIL`  | WordPress        | Email of the second user (must be different from the admin's)       |

### 3. Create the secrets

Create the `secrets/` folder at the root of the repository, with one password per file:

```bash
mkdir -p secrets
openssl rand -base64 16 > secrets/db_password.txt
openssl rand -base64 16 > secrets/db_root_password.txt
openssl rand -base64 16 > secrets/wp_admin_password.txt
openssl rand -base64 16 > secrets/wp_user_password.txt
```

Passwords must not contain `'` or `\`, because they are inserted into SQL strings by the MariaDB script.

Inside the containers, the secrets are available as files in `/run/secrets/<name>`, and each service only receives the secrets it needs:

| Secret              | File                           | Given to             |
|---------------------|--------------------------------|----------------------|
| `db_password`       | `secrets/db_password.txt`      | MariaDB, WordPress   |
| `db_root_password`  | `secrets/db_root_password.txt` | MariaDB              |
| `wp_admin_password` | `secrets/wp_admin_password.txt`| WordPress            |
| `wp_user_password`  | `secrets/wp_user_password.txt` | WordPress            |

Check that Git ignores these files before doing anything else:

```bash
git check-ignore -v srcs/.env secrets/*
```

Every file must be listed. `git status` must not show `srcs/.env` or `secrets/`.

### 4. Configure the domain name

Add this line to `/etc/hosts` on the machine where the browser runs:

```
127.0.0.1   bfiochi-.42.fr
```

Check it with `getent hosts bfiochi-.42.fr`.

## Building and launching the project

```bash
make
```

The `up` rule:

1. creates `/home/bfiochi-/data/mariadb` and `/home/bfiochi-/data/wordpress` (Docker does not create the folders of bind-backed volumes);
2. runs `docker compose -f srcs/docker-compose.yml up -d --build`, which builds the three images (`nginx:inception`, `mariadb:inception`, `wordpress:inception`) and starts the containers.

Startup order on a fresh installation:

1. **MariaDB**: `tools/init.sh` creates the database, the WordPress user and the root password with `mariadbd --bootstrap`, then `exec`s `mariadbd`.
2. **WordPress** starts once the MariaDB healthcheck passes. `tools/setup.sh` downloads WordPress, creates `wp-config.php`, installs the site, creates both users, then `exec`s `php-fpm8.2 -F`.
3. **NGINX** starts after WordPress and serves the site on port 443.

The first start takes a few seconds while WordPress is downloaded. Follow it with `docker logs -f wordpress` (exit with Ctrl+C).

### Makefile rules

| Rule          | Command(s)                                     | Removes                                   |
|---------------|------------------------------------------------|-------------------------------------------|
| `all` / `up`  | `mkdir -p ...` + `docker compose up -d --build` | Nothing                                  |
| `down`        | `docker compose down`                          | Containers, network                       |
| `clean`       | `docker compose down --rmi all --volumes`      | + project images and Docker volume objects |
| `fclean`      | `clean` + `sudo rm -rf /home/bfiochi-/data`    | + **all data**                            |
| `re`          | `clean` + `all`                                | Same as `clean` (data is kept)            |

Use `make -n <rule>` to print the commands of a rule without running them.

## Managing the containers and volumes

All `docker compose` commands need `-f srcs/docker-compose.yml` when run from the repository root.

### Containers

```bash
docker ps                                          # running containers and published ports
docker compose -f srcs/docker-compose.yml ps       # containers of this project only
docker logs <service>                              # logs (add -f to follow)
docker exec -it <service> bash                     # open a shell inside a container
docker exec <service> cat /proc/1/comm             # name of the PID 1 process
docker inspect <service> --format '{{.RestartCount}}'  # number of automatic restarts
```

### Rebuilding a single service

```bash
docker compose -f srcs/docker-compose.yml up -d --build <service>
```

### Database

```bash
docker exec -it mariadb mariadb -u root -p          # asks for the root password
docker exec mariadb mariadb -u root -p"$(cat secrets/db_root_password.txt)" -e "SHOW TABLES FROM wordpress;"
```

### WordPress

```bash
docker exec wordpress wp user list --allow-root
docker exec wordpress wp option get siteurl --allow-root
```

### Network and volumes

```bash
docker network inspect inception_inception          # containers connected to the network
docker volume ls                                    # inception_mariadb_data, inception_wordpress_data
docker volume inspect inception_mariadb_data        # Options.device shows the host folder
```

## Where the data is stored and how it persists

| Volume                     | Mounted in                          | Stored on the host               | Content                       |
|----------------------------|-------------------------------------|----------------------------------|-------------------------------|
| `inception_mariadb_data`   | `/var/lib/mysql` (mariadb)          | `/home/bfiochi-/data/mariadb`    | The MariaDB databases         |
| `inception_wordpress_data` | `/var/www/html` (wordpress, nginx)  | `/home/bfiochi-/data/wordpress`  | WordPress files, `wp-config.php`, uploads |

Both are Docker **named volumes** declared in `docker-compose.yml`, using the `local` driver with `driver_opts` (`type: none`, `o: bind`, `device: <host folder>`) so that their data lives in `/home/bfiochi-/data`.

How persistence works:

- The data survives `make down`, `make re` and machine reboots, because it is outside the containers.
- The startup scripts detect an existing installation (`/var/lib/mysql/<database>` for MariaDB, `wp-load.php`, `wp-config.php` and `wp core is-installed` for WordPress) and skip the initialisation.
- `make clean` removes the Docker volume objects but **not** the files in `/home/bfiochi-/data`. Only `make fclean` deletes them.
- On the host, the files belong to the container users: UID 100 (`mysql` in the container, shown as `systemd-network` on Ubuntu) and UID 33 (`www-data`). This is why `make fclean` needs `sudo`.
- Values from `srcs/.env` and `secrets/` are only applied on the first installation. To apply new values, run `make fclean` and then `make`.
