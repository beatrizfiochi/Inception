# User documentation

This document explains how to use the Inception stack as an end user or administrator.

## Services provided

| Service       | Role                                                                    | Reachable from outside |
|---------------|-------------------------------------------------------------------------|------------------------|
| **NGINX**     | Web server and single entry point. Handles HTTPS (TLSv1.2/TLSv1.3).    | Yes, port 443 only     |
| **WordPress** | The website and its administration panel, executed by php-fpm.         | No (only through NGINX) |
| **MariaDB**   | The database that stores all WordPress content (posts, users, settings). | No (only from WordPress) |

The website is available at **https://bfiochi-.42.fr**.

## Starting and stopping the project

All commands are run from the root of the repository.

| Action                                   | Command       |
|------------------------------------------|---------------|
| Start the project                        | `make`        |
| Stop the project (data is kept)          | `make down`   |
| Rebuild and restart (data is kept)       | `make re`     |
| Delete everything, **including all data** | `make fclean` |

The containers restart automatically if they crash, and also when the machine reboots, as long as they were running before.

> ⚠️ `make fclean` permanently deletes the database and the website files. It asks for your `sudo` password.

## Accessing the website and the administration panel

1. Open **https://bfiochi-.42.fr** in a browser.
2. The certificate is self-signed, so the browser shows a security warning. Click **Advanced** and then **Continue to bfiochi-.42.fr**.
3. To manage the website, open **https://bfiochi-.42.fr/wp-admin** and log in with the administrator account.

Two WordPress accounts are created at installation:

| Account       | Role          | What it can do                              |
|---------------|---------------|---------------------------------------------|
| Administrator | administrator | Everything: settings, users, themes, content |
| Second user   | author        | Write and publish their own posts            |

## Locating and managing credentials

Credentials are never stored in the Git repository. They are kept in two places on the host machine:

| What                                   | Where                                                     |
|----------------------------------------|-----------------------------------------------------------|
| User names and emails                  | `srcs/.env` (`WP_ADMIN_USER`, `WP_USER`, `MYSQL_USER`...) |
| WordPress administrator password       | `secrets/wp_admin_password.txt`                           |
| WordPress second user password         | `secrets/wp_user_password.txt`                            |
| MariaDB password of the WordPress user | `secrets/db_password.txt`                                 |
| MariaDB root password                  | `secrets/db_root_password.txt`                            |

To read a password:

```bash
cat secrets/wp_admin_password.txt
```

**Important:** these values are only used during the **first installation**. Editing `srcs/.env` or the files in `secrets/` afterwards does not change the existing accounts. To change a WordPress password, use the administration panel (**Users → Profile**), or:

```bash
docker exec wordpress wp user update <login> --user_pass=<new_password> --allow-root
```

To start over with new credentials, run `make fclean` (this deletes all data), update the files, and run `make`.

## Checking that the services are running

**1. All three containers are up:**

```bash
docker ps
```

`nginx`, `wordpress` and `mariadb` must show `Up`, and `mariadb` must show `(healthy)`.

**2. The website answers:**

```bash
curl -k https://bfiochi-.42.fr
```

This must print the HTML of the WordPress home page.

**3. Read the logs of a service** (useful when something does not work):

```bash
docker logs nginx
docker logs wordpress
docker logs mariadb
```

On a fresh installation, the WordPress logs end with `Success: Created user 2.`, and the MariaDB logs contain `ready for connections`.

**4. The WordPress accounts exist:**

```bash
docker exec wordpress wp user list --allow-root --fields=user_login,roles
```
