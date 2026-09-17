# Inception Evaluation — Step-by-Step Guide

This guide follows the mandatory evaluation sheet from beginning to end.

Assumptions:

- Your 42 login is `jinzhang`.
- The repository is available on the virtual machine.
- Run commands from the repository root unless a step says otherwise.
- Your private environment file is copied to `srcs/.env` before the evaluation.

## 0. Prepare the virtual machine

### 0.1 Copy the environment file to the VM

Run this on your local computer. Replace the local path and VM address:

```bash
scp /local/path/to/.env jinzhang@<VM_IP>:/home/jinzhang/inception/srcs/.env
```

SSH into the VM:

```bash
ssh jinzhang@<VM_IP>
cd /home/jinzhang/inception
chmod 600 srcs/.env
```

Confirm the file exists without printing its secrets:

```bash
test -s srcs/.env && echo "srcs/.env is present"
```

### 0.2 Configure the domain name

Open the VM hosts file:

```bash
sudo nano /etc/hosts
```

Make sure it contains:

```text
127.0.0.1 jinzhang.42.fr
```

Confirm resolution:

```bash
getent hosts jinzhang.42.fr
```

Expected address: `127.0.0.1`.

### 0.3 Enter the repository and start the project

```bash
cd /home/jinzhang/inception
make
```

Check the services:

```bash
docker compose -f srcs/docker-compose.yml ps
```

Expected services, all running:

- `mariadb`
- `wordpress`
- `nginx`

Only NGINX should publish a host port, and it must be `443:443`.

---

## 1. Activity overview — explain the project

Be ready to explain these points in simple terms before running more commands.

### 1.1 How Docker works

Docker builds an image from a Dockerfile. An image is a read-only template containing the service and its dependencies. Docker starts a container from that image. A container is an isolated running process that shares the host kernel.

### 1.2 How Docker Compose works

Docker Compose reads `srcs/docker-compose.yml` and defines how the three services are built and run together: environment variables, volumes, ports, dependencies and the private network.

### 1.3 Image with and without Docker Compose

The image itself is the same. Without Compose, each container, volume, network and environment variable must be configured with separate `docker` commands. Compose describes and starts the complete multi-container stack with one command.

### 1.4 Docker compared with a virtual machine

A VM runs a complete guest operating system and its own kernel. A container shares the host kernel and isolates processes, so it is normally smaller and starts faster.

### 1.5 Why the directory structure matters

- `Makefile` provides the project commands.
- `srcs/docker-compose.yml` connects the services.
- Each service under `srcs/requirements/` has its own Dockerfile.
- `conf/` contains service configuration.
- `tools/` contains initialization scripts.

---

## 2. README check

Confirm the README exists:

```bash
test -s README.md && echo "README.md is present"
```

Check the exact first line:

```bash
head -n 1 README.md
```

Expected:

```text
*This project has been created as part of the 42 curriculum by jinzhang.*
```

Check the required sections:

```bash
grep -nE '^## (Description|Instructions|Resources|AI usage)$' README.md
```

You should see all four sections.

---

## 3. Documentation check

Confirm both files exist and are not empty:

```bash
test -s USER_DOC.md && echo "USER_DOC.md is present"
test -s DEV_DOC.md && echo "DEV_DOC.md is present"
```

Know where to find:

- Start, stop, website access, administrator access, credentials and basic checks in `USER_DOC.md`.
- Prerequisites, setup, Makefile commands, Compose commands and persistence in `DEV_DOC.md`.

---

## 4. Simple setup

Start or rebuild the project:

```bash
make
```

Confirm only HTTPS is available:

```bash
curl -kI https://jinzhang.42.fr
curl -I --max-time 3 http://jinzhang.42.fr
```

Expected:

- HTTPS returns an HTTP response such as `200 OK`.
- HTTP fails to connect because port 80 is not published.

Open this address in the VM browser:

```text
https://jinzhang.42.fr
```

Accept the self-signed certificate warning. The configured WordPress website must appear. The WordPress installation page must not appear.

---

## 5. Docker basics

List the Dockerfiles:

```bash
find srcs/requirements -name Dockerfile -type f -print
```

Expected: one Dockerfile for each service.

Check the base image of every Dockerfile:

```bash
head -n 1 srcs/requirements/mariadb/Dockerfile
head -n 1 srcs/requirements/wordpress/Dockerfile
head -n 1 srcs/requirements/nginx/Dockerfile
```

Expected for all three:

```text
FROM debian:bookworm
```

Check that the image names match the service names:

```bash
docker image ls
```

Expected images:

- `mariadb`
- `wordpress`
- `nginx`

Show that the Makefile builds the complete stack without crashes:

```bash
make
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml logs --tail=50
```

---

## 6. Docker network

Show the custom network:

```bash
docker network ls
docker network inspect inception
```

The inspection output must include `mariadb`, `wordpress` and `nginx`.

Explain that the custom bridge network provides isolated communication and Docker DNS. WordPress reaches `mariadb`, and NGINX reaches `wordpress`, using service names rather than fixed IP addresses.

---

## 7. NGINX with SSL/TLS

Confirm the NGINX container and port:

```bash
docker compose -f srcs/docker-compose.yml ps nginx
```

Confirm HTTP cannot connect:

```bash
curl -I --max-time 3 http://jinzhang.42.fr
```

Confirm HTTPS works:

```bash
curl -kI https://jinzhang.42.fr
```

Demonstrate TLS 1.2:

```bash
openssl s_client -brief \
  -connect jinzhang.42.fr:443 \
  -servername jinzhang.42.fr \
  -tls1_2 </dev/null
```

Demonstrate TLS 1.3:

```bash
openssl s_client -brief \
  -connect jinzhang.42.fr:443 \
  -servername jinzhang.42.fr \
  -tls1_3 </dev/null
```

The self-signed certificate warning is allowed. The output must show `TLSv1.2` and `TLSv1.3` respectively.

---

## 8. WordPress with PHP-FPM and its volume

Confirm the WordPress container:

```bash
docker compose -f srcs/docker-compose.yml ps wordpress
```

Confirm its Dockerfile does not install NGINX:

```bash
grep -ni nginx srcs/requirements/wordpress/Dockerfile
```

Expected: no output.

Inspect the WordPress volume:

```bash
docker volume ls
docker volume inspect wordpress
```

On the VM, the output must contain:

```text
/home/jinzhang/data/wordpress
```

Check the WordPress users:

```bash
docker compose -f srcs/docker-compose.yml \
  exec wordpress wp user list --allow-root
```

Confirm:

- `boss42` has the `administrator` role.
- `jinzhangyuan` has the normal `author` role.
- The administrator username does not contain `admin` or `Admin`.

### Browser actions required by the evaluator

1. Log in using the normal WordPress user.
2. Open a post and add a comment.
3. Confirm the comment appears.
4. Log out.
5. Open `https://jinzhang.42.fr/wp-admin`.
6. Log in as `boss42` using `WP_ADMIN_PASSWORD` from `srcs/.env`.
7. Edit a page and save the change.
8. Open the public website and confirm the page changed.

---

## 9. MariaDB and its volume

Confirm the MariaDB container:

```bash
docker compose -f srcs/docker-compose.yml ps mariadb
```

Confirm its Dockerfile does not install NGINX:

```bash
grep -ni nginx srcs/requirements/mariadb/Dockerfile
```

Expected: no output.

Inspect the MariaDB volume:

```bash
docker volume inspect mariadb
```

On the VM, the output must contain:

```text
/home/jinzhang/data/mariadb
```

Log in to MariaDB using the configured database user:

```bash
docker compose -f srcs/docker-compose.yml exec mariadb \
  sh -c 'mariadb -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" "$MYSQL_DATABASE"'
```

Inside MariaDB, run:

```sql
SHOW TABLES;
SELECT ID, user_login, user_email FROM wp_users;
exit
```

The database must contain WordPress tables and both WordPress users.

---

## 10. Persistence after VM reboot

Before rebooting:

1. Make a recognizable WordPress page edit.
2. Confirm the edit is visible on the public website.
3. Confirm the database is populated.

Reboot the VM:

```bash
sudo reboot
```

Reconnect after the VM starts:

```bash
ssh jinzhang@<VM_IP>
cd /home/jinzhang/inception
make
```

Verify again:

```bash
docker compose -f srcs/docker-compose.yml ps
curl -kI https://jinzhang.42.fr
```

Open the website and confirm:

- WordPress is still configured.
- The page edit still exists.
- MariaDB still contains the WordPress tables.

---

## 11. Configuration modification

Wait for the reviewer to choose the service and the new port. Do not choose for them.

Find the current port references:

```bash
grep -R -nE '443|9000|3306' srcs
```

Edit the required configuration files with an editor, then rebuild:

```bash
make down
make
docker compose -f srcs/docker-compose.yml ps
```

### Example only: reviewer chooses NGINX host port 8443

Edit `srcs/docker-compose.yml`:

```bash
nano srcs/docker-compose.yml
```

Temporarily change:

```yaml
ports:
  - "443:443"
```

to:

```yaml
ports:
  - "8443:443"
```

Rebuild and verify:

```bash
make
curl -kI https://jinzhang.42.fr:8443
```

The website must remain functional on the new port.

After the reviewer accepts the result, restore the mandatory configuration:

```yaml
ports:
  - "443:443"
```

Then restore the running stack:

```bash
make
curl -kI https://jinzhang.42.fr
```

---

## 12. Bonus

The bonus is evaluated only if every mandatory section passes perfectly. This repository currently contains only the mandatory services, so stop after the mandatory evaluation unless bonus services are added later.

---

## Final quick status check

Run this before handing control to the evaluator:

```bash
cd /home/jinzhang/inception
make
docker compose -f srcs/docker-compose.yml ps
docker network inspect inception
docker volume inspect wordpress mariadb
curl -kI https://jinzhang.42.fr
```

Final expected state:

- Three containers are running.
- Only NGINX publishes `443:443`.
- HTTPS works and HTTP does not.
- WordPress is already installed.
- Both WordPress users exist.
- MariaDB is populated.
- Both volume device paths are below `/home/jinzhang/data/`.
