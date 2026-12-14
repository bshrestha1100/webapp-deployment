# Apache and Nginx on one Ubuntu VM

**Bibek Shrestha · DevOps practical lab**

One browser address serves two static sites. Nginx receives requests on port 80 and rotates between Apache on 8080 and a second Nginx server block on 8081. The blue and green pages identify the backend that served each request.

In the recorded run, **100 requests split evenly between the two sites**. When Apache stopped, the proxy kept serving App 2. When Nginx stopped, the shared address went offline even though Apache was still running.

![Distribution across 100 requests](screenshots/67-distribution-across-100-requests.png)

[Quick start](#quick-start) · [Configuration](#configuration) · [Test results](#test-results) · [Failure and recovery](#failure-and-recovery) · [Redeployment](#redeployment)

## Architecture

```mermaid
flowchart TD
    Mac["Browser on macOS"] -->|"192.168.56.20"| LB
    subgraph VM["Ubuntu 24.04 · VirtualBox"]
        LB["Nginx proxy · 80"] --> A["Apache · 8080"]
        LB --> B["Nginx · 8081"]
        A --> C["App 1 · /var/www/app1"]
        B --> D["App 2 · /var/www/app2"]
        LB -->|"404"| E["/var/www/errors/404.html"]
    end
```

| Open from the host | What to look for |
|---|---|
| [Load balancer](http://192.168.56.20/) | Either application and an `X-Upstream-Server` header |
| [Apache](http://192.168.56.20:8080/) | Blue page with `APP-1` |
| [Nginx](http://192.168.56.20:8081/) | Green page with `APP-2` |
| [Missing page](http://192.168.56.20/doesnotexist) | Custom page with HTTP 404 |

## Quick start

Install Git, VirtualBox and Vagrant on the host. Use a compatible Ubuntu box for your CPU. The [Vagrantfile](Vagrantfile) selects `bento/ubuntu-24.04`, two CPUs, 2 GB of RAM and private IP `192.168.56.20`. If another VM uses that address, choose a free one and update the browser URLs accordingly.

From the folder containing the Vagrantfile on your Mac, run:

```bash
vagrant validate
vagrant up --provider=virtualbox
vagrant ssh
```

Inside the dedicated lab VM, run:

```bash
cd /vagrant
bash scripts/deploy.sh --check
sudo bash scripts/deploy.sh
bash scripts/deploy.sh --verify
```

The [deployment script](scripts/deploy.sh) installs missing packages, backs up existing files under `/var/backups/web-lab.*`, replaces the lab site configurations and disables the default sites. It validates both configurations before restarting services. A failed deployment may require manual restoration from the printed backup path.

## Configuration

The following steps explain what the script deploys. The screenshots document the original manual setup. Expand each group to inspect the commands and their output.

### 1. Prepare the VM and repository

Vagrant mounts the project at `/vagrant`. Editing the shared folder changes the source. The servers read copies in `/var/www`, so edits become visible after deployment.

```bash
cd /vagrant
sudo apt update
sudo apt install -y git curl wget tree vim net-tools
tree -L 3
git status --short
```

The first commit included the Vagrantfile, ignore rules, both applications and the shared files. GitHub SSH authentication was verified before pushing. Account setup details and public key material are omitted.

<details>
<summary>View 7 screenshots · Project setup and initial push</summary>

**Ubuntu package setup**

![Ubuntu package setup](screenshots/01-ubuntu-package-setup.png)

**Project directories and files**

![Project directories and files](screenshots/02-project-directories-and-files.png)

**Initial Git status before staging**

![Initial Git status before staging](screenshots/04-initial-git-status-before-staging.png)

**First commit with the site files**

![First commit with the site files](screenshots/05-first-commit-with-the-site-files.png)

**GitHub authentication test**

![GitHub authentication test](screenshots/09-github-authentication-test.png)

**First push to personal main**

![First push to personal main](screenshots/10-first-push-to-personal-main.png)

**Repository after the first push**

![Repository after the first push](screenshots/11-repository-after-the-first-push.png)

</details>

### 2. Move Apache to port 8080

Apache initially served its default page on port 80. Setting [ports.conf](configs/apache/ports.conf) to `Listen 8080` freed port 80 for the proxy. The [App 1 virtual host](configs/apache/app1.conf) points to `/var/www/app1`, disables directory listing and uses the shared 404 page.

```bash
sudo apt install -y apache2
sudo install -d -m 755 /var/www/app1
sudo install -m 644 app1/index.html common/style.css common/404.html /var/www/app1/
sudo install -m 644 configs/apache/ports.conf /etc/apache2/ports.conf
sudo install -m 644 configs/apache/app1.conf /etc/apache2/sites-available/
sudo a2dissite 000-default.conf
sudo a2ensite app1.conf
sudo apache2ctl configtest && sudo systemctl restart apache2
sudo apache2ctl -S
curl -I http://127.0.0.1:8080/
```

<details>
<summary>View 12 screenshots · Apache installation and site activation</summary>

**Apache installation**

![Apache installation](screenshots/12-apache-installation.png)

**Apache version**

![Apache version](screenshots/13-apache-version.png)

**Apache service and initial listener**

![Apache service and initial listener](screenshots/14-apache-service-and-initial-listener.png)

**Default Apache page**

![Default Apache page](screenshots/15-default-apache-page.png)

**App 1 files and permissions**

![App 1 files and permissions](screenshots/16-app-1-files-and-permissions.png)

**Apache port setting**

![Apache port setting](screenshots/17-apache-port-setting.png)

**Backup and updated listener**

![Backup and updated listener](screenshots/18-backup-and-updated-listener.png)

**App 1 virtual host**

![App 1 virtual host](screenshots/19-app-1-virtual-host.png)

**Enabled Apache site**

![Enabled Apache site](screenshots/20-enabled-apache-site.png)

**ServerName warning and fix**

![ServerName warning and fix](screenshots/21-servername-warning-and-fix.png)

**Restart and socket check**

![Restart and socket check](screenshots/22-restart-and-socket-check.png)

**Virtual host mapping**

![Virtual host mapping](screenshots/23-virtual-host-mapping.png)

</details>

<details>
<summary>View 10 screenshots · App 1 responses, logs and commit</summary>

**App 1 HTML response**

![App 1 HTML response](screenshots/24-app-1-html-response.png)

**Apache HTTP 200**

![Apache HTTP 200](screenshots/25-apache-http-200.png)

**App 1 in the browser**

![App 1 in the browser](screenshots/26-app-1-in-the-browser.png)

**Custom Apache error page**

![Custom Apache error page](screenshots/27-custom-apache-error-page.png)

**Apache HTTP 404**

![Apache HTTP 404](screenshots/28-apache-http-404.png)

**Apache access log**

![Apache access log](screenshots/29-apache-access-log.png)

**Live Apache requests**

![Live Apache requests](screenshots/30-live-apache-requests.png)

**Apache error log check**

![Apache error log check](screenshots/31-apache-error-log-check.png)

**Apache configuration commit**

![Apache configuration commit](screenshots/32-apache-configuration-commit.png)

**Apache verification summary**

![Apache verification summary](screenshots/33-apache-verification-summary.png)

</details>

### 3. Serve App 2 on port 8081

The [App 2 server block](configs/nginx/app2.conf) uses its own document root. Both backends receive the same CSS because a browser can request the HTML and stylesheet from different backends.

```bash
sudo apt install -y nginx
sudo install -d -m 755 /var/www/app2
sudo install -m 644 app2/index.html common/style.css common/404.html /var/www/app2/
sudo install -m 644 configs/nginx/app2.conf /etc/nginx/sites-available/
if [ -L /etc/nginx/sites-enabled/default ]; then sudo unlink /etc/nginx/sites-enabled/default; fi
sudo ln -sfn /etc/nginx/sites-available/app2.conf /etc/nginx/sites-enabled/app2.conf
sudo nginx -t && sudo systemctl restart nginx
curl -sS http://127.0.0.1:8080/ | grep APP-1
curl -sS http://127.0.0.1:8081/ | grep APP-2
```

<details>
<summary>View 11 screenshots · Nginx installation and port checks</summary>

**Nginx installation**

![Nginx installation](screenshots/34-nginx-installation.png)

**Nginx version**

![Nginx version](screenshots/35-nginx-version.png)

**Nginx service status**

![Nginx service status](screenshots/36-nginx-service-status.png)

**Default Nginx response headers**

![Default Nginx response headers](screenshots/37-default-nginx-response-headers.png)

**App 2 files and permissions**

![App 2 files and permissions](screenshots/38-app-2-files-and-permissions.png)

**Separate document roots**

![Separate document roots](screenshots/39-separate-document-roots.png)

**App 2 server block**

![App 2 server block](screenshots/40-app-2-server-block.png)

**Available Nginx sites**

![Available Nginx sites](screenshots/41-available-nginx-sites.png)

**Default site replaced by App 2**

![Default site replaced by App 2](screenshots/42-default-site-replaced-by-app-2.png)

**Nginx syntax and service checks**

![Nginx syntax and service checks](screenshots/43-nginx-syntax-and-service-checks.png)

**Backend sockets**

![Backend sockets](screenshots/44-backend-sockets.png)

</details>

![Direct application responses](screenshots/45-direct-application-responses.png)

<details>
<summary>View 11 screenshots · Comparing the sites and checking App 2 logs</summary>

**Direct HTTP headers**

![Direct HTTP headers](screenshots/46-direct-http-headers.png)

**Blue Apache page**

![Blue Apache page](screenshots/47-blue-apache-page.png)

**Green Nginx page**

![Green Nginx page](screenshots/48-green-nginx-page.png)

**Deployed HTML markers**

![Deployed HTML markers](screenshots/49-deployed-html-markers.png)

**Nginx custom error page**

![Nginx custom error page](screenshots/50-nginx-custom-error-page.png)

**Nginx status and error body**

![Nginx status and error body](screenshots/51-nginx-status-and-error-body.png)

**App 2 access log**

![App 2 access log](screenshots/52-app-2-access-log.png)

**App 2 error log check**

![App 2 error log check](screenshots/53-app-2-error-log-check.png)

**Both backend logs**

![Both backend logs](screenshots/54-both-backend-logs.png)

**Nginx configuration commit**

![Nginx configuration commit](screenshots/55-nginx-configuration-commit.png)

**Backend verification summary**

![Backend verification summary](screenshots/56-backend-verification-summary.png)

</details>

### 4. Enable round-robin routing

The [load balancer](configs/nginx/loadbalancer.conf) groups the two loopback addresses in `backend_apps`. The shared zone lets workers coordinate backend state. The proxy passes the original host and client information to the selected backend and exposes its address in a diagnostic response header.

```bash
sudo install -d -m 755 /var/www/errors
sudo install -m 644 common/404.html /var/www/errors/
sudo install -m 644 configs/nginx/loadbalancer.conf /etc/nginx/sites-available/
sudo ln -sfn /etc/nginx/sites-available/loadbalancer.conf /etc/nginx/sites-enabled/loadbalancer.conf
sudo nginx -t && sudo systemctl reload nginx
sudo ss -ltnp | grep -E ':(80|8080|8081)\b'
```

<details>
<summary>View 5 screenshots · Configuration, activation and sockets</summary>

**Shared error page**

![Shared error page](screenshots/57-shared-error-page.png)

**Upstream pool and listener**

![Upstream pool and listener](screenshots/58-upstream-pool-and-listener.png)

**Enabled load balancer**

![Enabled load balancer](screenshots/59-enabled-load-balancer.png)

**Nginx validation and reload**

![Nginx validation and reload](screenshots/60-nginx-validation-and-reload.png)

**All three listening ports**

![All three listening ports](screenshots/61-all-three-listening-ports.png)

</details>

## Test results

| Check | Recorded observation |
|---|---|
| Direct requests | Port 8080 returned APP-1 and port 8081 returned APP-2 |
| Ten sequential requests | The backend markers alternated |
| 100 requests | 50 responses from each backend |
| Missing resource on all three ports | Each returned HTTP 404 and the CUSTOM-404 marker |
| Apache stopped | All ten sampled pages came from APP-2. A separate ten status checks returned 200 |
| Nginx stopped | Connections to port 80 failed while Apache remained active |
| Nginx restored | A new 100-request sample split 50/50 |

Run inside Ubuntu with both services active. Browser refreshes can generate extra requests, so the terminal loops give a clearer view of the rotation.

```bash
for i in {1..10}; do
    curl -sSI http://127.0.0.1/ | grep -i '^X-Upstream-Server:'
done

for i in {1..100}; do
    curl -fsS http://127.0.0.1/ | grep -o 'APP-[12]'
done | sort | uniq -c

for port in 80 8080 8081; do
    echo "Port $port"
    curl -sS -i "http://127.0.0.1:$port/doesnotexist" | grep -E '^HTTP/|CUSTOM-404'
done
```

![Ten alternating responses](screenshots/64-ten-alternating-responses.png)

<details>
<summary>View 8 screenshots · Browser views, headers, error pages and logs</summary>

**App 1 through port 80**

![App 1 through port 80](screenshots/62-app-1-through-port-80.png)

**App 2 through port 80**

![App 2 through port 80](screenshots/63-app-2-through-port-80.png)

**Upstream response header**

![Upstream response header](screenshots/65-upstream-response-header.png)

**Backend addresses in rotation**

![Backend addresses in rotation](screenshots/66-backend-addresses-in-rotation.png)

**Proxied error page**

![Proxied error page](screenshots/68-proxied-error-page.png)

**404 status and body on all three ports**

![404 status and body on all three ports](screenshots/69-404-status-and-body-on-all-three-ports.png)

**Combined access logs**

![Combined access logs](screenshots/70-combined-access-logs.png)

**Load balancer commit**

![Load balancer commit](screenshots/71-load-balancer-commit.png)

</details>

## Failure and recovery

### Apache outage

Stopping Apache removed the listener on port 8080. Nginx logged the refused connection and continued serving App 2 through port 80. After Apache restarted, both backend markers appeared again.

![Ten App 2 responses and ten successful status checks](screenshots/75-ten-app-2-responses-and-ten-successful-status-checks.png)

To repeat the test in the lab VM, keep a second SSH session available to restart Apache if interrupted.

```bash
sudo systemctl stop apache2
for i in {1..10}; do
    curl -sS --max-time 5 -w 'HTTP %{http_code}\n' http://127.0.0.1/ | grep -E 'APP-[12]|^HTTP '
done
sudo systemctl start apache2
sleep 10
bash /vagrant/scripts/deploy.sh --verify
```

<details>
<summary>View 9 screenshots · Baseline, outage logs and Apache recovery</summary>

**Healthy baseline**

![Healthy baseline](screenshots/72-healthy-baseline.png)

**Apache stopped**

![Apache stopped](screenshots/73-apache-stopped.png)

**Port 8080 refused and App 2 reachable**

![Port 8080 refused and App 2 reachable](screenshots/74-port-8080-refused-and-app-2-reachable.png)

**App 2 during failover**

![App 2 during failover](screenshots/76-app-2-during-failover.png)

**Upstream connection errors**

![Upstream connection errors](screenshots/77-upstream-connection-errors.png)

**Proxy requests during outage**

![Proxy requests during outage](screenshots/78-proxy-requests-during-outage.png)

**App 2 access during outage**

![App 2 access during outage](screenshots/79-app-2-access-during-outage.png)

**Apache restored**

![Apache restored](screenshots/80-apache-restored.png)

**Rotation resumed**

![Rotation resumed](screenshots/81-rotation-resumed.png)

</details>

### Nginx outage

The same Nginx service owns ports 80 and 8081. Stopping it took both listeners offline. Apache was still available directly on port 8080. This demonstrates the limit of a single-VM design. The proxy and the VM are each a single point of failure.

```bash
sudo nginx -t && sudo systemctl start nginx
systemctl is-active apache2 nginx
bash /vagrant/scripts/deploy.sh --verify
```

<details>
<summary>View 2 screenshots · Failed connections and restored 50/50 distribution</summary>

**Nginx stopped and port 80 unavailable**

![Nginx stopped and port 80 unavailable](screenshots/82-nginx-stopped-and-port-80-unavailable.png)

**Nginx recovery and equal distribution**

![Nginx recovery and equal distribution](screenshots/83-nginx-recovery-and-equal-distribution.png)

</details>

## Redeployment

For the update test, the heading in [App 1](app1/index.html) temporarily changed to **Application 1 - Version 2.0**. Running the deployment script copied the edit to the live site. The repository retains the original heading.

```bash
cd /vagrant
bash -n scripts/deploy.sh
bash scripts/deploy.sh --check
sudo bash scripts/deploy.sh
bash scripts/deploy.sh --verify
```

![Independent health check](screenshots/93-independent-health-check.png)

<details>
<summary>View 6 screenshots · Script installation, preflight and deployments</summary>

**Script copied from Mac**

![Script copied from Mac](screenshots/84-script-copied-from-mac.png)

**Bash syntax validation**

![Bash syntax validation](screenshots/85-bash-syntax-validation.png)

**First automated deployment**

![First automated deployment](screenshots/86-first-automated-deployment.png)

**Both configuration tests**

![Both configuration tests](screenshots/87-both-configuration-tests.png)

**Project preflight**

![Project preflight](screenshots/88-project-preflight.png)

**Repeat deployment**

![Repeat deployment](screenshots/89-repeat-deployment.png)

</details>

<details>
<summary>View 6 screenshots · Version test and Git history</summary>

**Temporary version heading**

![Temporary version heading](screenshots/90-temporary-version-heading.png)

**Redeployment after editing**

![Redeployment after editing](screenshots/91-redeployment-after-editing.png)

**Version 2.0 in browser**

![Version 2.0 in browser](screenshots/92-version-2-0-in-browser.png)

**Deployment script commit**

![Deployment script commit](screenshots/94-deployment-script-commit.png)

**Push to personal main**

![Push to personal main](screenshots/95-push-to-personal-main.png)

**Five implementation commits**

![Five implementation commits](screenshots/96-five-implementation-commits.png)

</details>

## Troubleshooting

| Symptom | Check and action |
|---|---|
| Vagrant reports a host port collision | Use the VM private IP. The included Vagrantfile needs no web port forwarding. |
| Apache reports AH00558 | The lab set a global `ServerName localhost` in `/etc/apache2/conf-available/servername.conf`, enabled it with `sudo a2enconf servername`, then repeated the syntax check. |
| Both pages look alike | Compare the APP markers on 8080 and 8081. Check each document root and run the deployment script after source edits. |
| Nginx reports a duplicate default server | Inspect `/etc/nginx/sites-enabled/` for another default listener on port 80. |
| Proxy returns 502 or only one app responds | Check the two backend URLs directly and inspect `/var/log/nginx/lb_error.log`. |
| A configuration check fails | Correct the file named in the error before restarting. The script reports the directory containing earlier copies. |

To watch requests move through the proxy and backends, run this in Ubuntu and refresh the site from your Mac. Press Ctrl+C to stop.

```bash
sudo tail -f /var/log/nginx/lb_access.log /var/log/apache2/app1_access.log /var/log/nginx/app2_access.log
```
