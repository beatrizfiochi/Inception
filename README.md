*This project has been created as part of the 42 curriculum by bfiochi-.*

# Inception

## Description

The goal of this project is to broaden my knowledge of system administration by using Docker.

I built a small web infrastructure made of three services: **NGINX**, **WordPress + php-fpm** and **MariaDB**. Each service runs in its own container, built from my own Dockerfile on top of Debian Bookworm. The containers are orchestrated with Docker Compose, and NGINX is the only entry point, reachable through HTTPS on port 443.

```
Internet ──443 (TLS)──▶ NGINX ──9000 (FastCGI)──▶ WordPress + php-fpm ──3306──▶ MariaDB
                          │                              │                         │
                          └──── wordpress_data volume ───┘               mariadb_data volume
```

## Instructions

### Prerequisites

- A Linux virtual machine with Docker, the Docker Compose plugin and `make`
- `sudo` rights (needed by `make fclean`)

### Setup

1. **Environment variables**: create `srcs/.env` with the following keys:

   ```env
   DOMAIN_NAME=bfiochi-.42.fr
   MYSQL_DATABASE=wordpress
   MYSQL_USER=wpuser
   WP_TITLE=Inception
   WP_ADMIN_USER=<admin login, must not contain "admin">
   WP_ADMIN_EMAIL=<admin email>
   WP_USER=<second user login>
   WP_USER_EMAIL=<second user email>
   ```

2. **Secrets**: create a `secrets/` folder at the root of the repository with one password per file:

   ```
   secrets/db_password.txt         # MariaDB password of the WordPress user
   secrets/db_root_password.txt    # MariaDB root password
   secrets/wp_admin_password.txt   # WordPress administrator password
   secrets/wp_user_password.txt    # WordPress second user password
   ```

   Both `srcs/.env` and `secrets/` are ignored by Git and must never be committed.

3. **Domain name**: add this line to `/etc/hosts`:

   ```
   127.0.0.1   bfiochi-.42.fr
   ```

More details are available in [DEV_DOC.md](DEV_DOC.md).

### Usage

| Command       | Effect                                                                       |
|---------------|------------------------------------------------------------------------------|
| `make`        | Creates the data folders, builds the images and starts the containers        |
| `make down`   | Stops and removes the containers and the network                             |
| `make clean`  | `down` + removes the project images and Docker volumes (data is kept)        |
| `make fclean` | `clean` + deletes all data in `/home/bfiochi-/data` (asks for `sudo`)        |
| `make re`     | `clean` + `make` (rebuilds everything, data is kept)                         |

Then open **https://bfiochi-.42.fr** (the website) or **https://bfiochi-.42.fr/wp-admin** (the administration panel). The certificate is self-signed, so the browser shows a warning that has to be accepted.

## Project description

### Use of Docker and project sources

Each service has its own folder in `srcs/requirements/`, with a `Dockerfile`, a `conf/` folder (configuration files) and, when needed, a `tools/` folder (startup scripts). `srcs/docker-compose.yml` describes how the three services are built and connected, and the root `Makefile` drives Docker Compose.

```
.
├── Makefile
├── secrets/                  (ignored by Git)
└── srcs/
    ├── .env                  (ignored by Git)
    ├── docker-compose.yml
    └── requirements/
        ├── nginx/            Dockerfile, conf/nginx.conf
        ├── mariadb/          Dockerfile, conf/mariadb.cnf, tools/init.sh
        └── wordpress/        Dockerfile, conf/www.conf, tools/setup.sh
```

### Main design choices

- **Debian Bookworm** (the penultimate stable Debian) as the base image of every service, and no `latest` tag anywhere.
- **TLS certificate generated at build time** with `openssl`, so no private key is ever stored in the repository. NGINX only accepts TLSv1.2 and TLSv1.3.
- **The main process is always PID 1**: NGINX and php-fpm run in the foreground (`daemon off;` and `-F`), and both startup scripts end with `exec`, which replaces the shell with the service so it receives Docker's signals directly.
- **MariaDB is initialised with `mariadbd --bootstrap`**: the database and users are created by running SQL without starting the network, so no waiting loop is needed. The initialisation only runs if the database does not exist yet.
- **WordPress is installed with a pinned version of `wp-cli`** (2.12.0). Each step (download, `wp-config.php`, installation) checks whether it was already done, so the script can safely run again after a restart.
- **Startup order**: MariaDB has a healthcheck (`mariadb-admin ping`), and WordPress only starts once MariaDB is healthy (`depends_on` with `condition: service_healthy`). If the database becomes unreachable later, the WordPress script fails fast and the `restart: unless-stopped` policy retries it.
- **A fixed Compose project name** (`name: inception`), so the project never collides with another Compose project whose file is also in a folder called `srcs`.
- **Least privilege**: each container only receives the secrets it needs (NGINX gets none), and only port 443 is published to the host.

### Virtual Machines vs Docker

A virtual machine emulates a whole computer, with its own kernel and operating system. It is strongly isolated, but heavy: it uses a lot of memory and disk space and takes a long time to boot. A Docker container shares the host's kernel and only isolates processes, files and network. It is much lighter, starts in seconds and behaves the same on any machine with Docker. In this project both are used together: the containers run inside a virtual machine.

### Secrets vs Environment Variables

Environment variables are easy to use, but they are visible with `docker inspect`, inherited by every child process and can leak into logs. Docker secrets are mounted as files in `/run/secrets/`, only in the containers that declare them, and do not appear in `docker inspect`. That is why non-sensitive settings (domain, database name, user names) are in `srcs/.env`, while all passwords are secrets read by the startup scripts.

### Docker Network vs Host Network

With a Docker bridge network, the containers live in a private, isolated network: they reach each other by service name (`mariadb`, `wordpress`) through Docker's internal DNS, and only the ports listed under `ports` are published to the host. With the host network, a container uses the host's network stack directly: there is no isolation, and every port it opens is exposed on the host. This project uses a bridge network called `inception`, and only NGINX publishes a port (443).

### Docker Volumes vs Bind Mounts

A bind mount maps any host folder into a container: it is simple, but it depends on the host's folder structure, and Docker does not manage it. A named volume is managed by Docker: it has a name, is listed by `docker volume ls`, and is created and removed by Compose. This project uses two named volumes (`mariadb_data` and `wordpress_data`). As required by the subject, their data is stored in `/home/bfiochi-/data` by using the `local` driver with `driver_opts` (`type: none`, `o: bind`, `device: ...`). They remain named volumes.

## Resources

### Documentation

- [Dockerfile reference](https://docs.docker.com/reference/dockerfile/)
- [Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Docker Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [Docker volumes](https://docs.docker.com/engine/storage/volumes/)
- [Docker bridge networks](https://docs.docker.com/engine/network/drivers/bridge/)
- [NGINX SSL module](https://nginx.org/en/docs/http/ngx_http_ssl_module.html)
- [NGINX FastCGI module](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html)
- [MariaDB server options](https://mariadb.com/kb/en/mariadbd-options/)
- [PHP-FPM configuration](https://www.php.net/manual/en/install.fpm.configuration.php)
- [WP-CLI commands](https://developer.wordpress.org/cli/commands/)

### Use of AI

I used Claude (Anthropic), through Claude Code in VS Code, as a tutor during the whole project:

- **Explanations**: each step was explained before being implemented (Dockerfile instructions, PID 1 and `exec`, TLS, FastCGI, php-fpm pools, MariaDB bootstrap, Docker secrets, named volumes).
- **Review and debugging**: the AI reviewed the files I wrote and helped diagnose errors, such as the `#` comments rejected by php-fpm, a Compose project-name collision with another project, a secret used but not declared in `docker-compose.yml`, and port 80 being answered by the host's Apache.
- **Verification**: proposed configurations were first tested by the AI in temporary containers before I applied them.
- **Writing**: the AI added the comments to the `Makefile`, fixed the Compose project name, and drafted this README, which I then reviewed.

The Dockerfiles, configuration files and scripts were written by me following these step-by-step explanations, and I ran and validated every test myself.
