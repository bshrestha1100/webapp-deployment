#!/usr/bin/env bash
# Ubuntu 24.04 dedicated Vagrant lab. Save as scripts/deploy.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
fail() { echo "ERROR: $*" >&2; exit 1; }

verify() {
    local port page result i one=0 two=0
    local -a request=(curl --noproxy '*' -sS --max-time 5)
    for port in 8080 8081 80; do
        page=$("${request[@]}" -f "http://127.0.0.1:$port/")
        case "$port" in
            8080) [[ $page == *APP-1* ]] || fail "Expected APP-1 on 8080" ;;
            8081) [[ $page == *APP-2* ]] || fail "Expected APP-2 on 8081" ;;
        esac
        result=$("${request[@]}" -w ' STATUS=%{http_code}' "http://127.0.0.1:$port/missing-lab-page")
        [[ $result == *CUSTOM-404*' STATUS=404' ]] || fail "Check the 404 page on $port"
        echo "Port $port: homepage reachable and custom 404 verified"
    done
    for i in {1..10}; do
        page=$("${request[@]}" -f http://127.0.0.1/)
        case "$page" in
            *APP-1*) ((++one)) ;;
            *APP-2*) ((++two)) ;;
            *) fail "Unknown page on port 80" ;;
        esac
    done
    echo "Port 80 over 10 requests: APP-1=$one APP-2=$two"
    ((one > 0 && two > 0)) || fail "Only one backend responded through port 80"
    echo "Health checks passed."
}

case "${1:-}" in
    --verify) verify; exit 0 ;;
    --check|'') ;;
    *) fail "Usage: bash scripts/deploy.sh [--check|--verify]" ;;
esac
for file in app{1,2}/index.html common/{404.html,style.css} \
    configs/apache/{ports,app1}.conf configs/nginx/{app2,loadbalancer}.conf; do
    [[ -s $file ]] || fail "Missing or empty: $PWD/$file"
done
grep -q APP-1 app1/index.html || fail "Missing APP-1 marker"
grep -q APP-2 app2/index.html || fail "Missing APP-2 marker"
grep -q CUSTOM-404 common/404.html || fail "Missing CUSTOM-404 marker"
echo "Project files and page markers verified."
[[ ${1:-} != --check ]] || exit 0
(( EUID == 0 )) || fail "Run sudo bash scripts/deploy.sh"

echo "Checking Ubuntu packages..."
missing=()
for pkg in apache2 nginx curl; do
    if [[ $(dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null) != 'install ok installed' ]]; then
        missing+=("$pkg")
    fi
done
if (( ${#missing[@]} )); then
    apt-get update
    apt-get install -y "${missing[@]}"
fi

backup=$(mktemp -d /var/backups/web-lab.XXXXXXXX)
echo "Previous files saved under $backup"
for path in /etc/apache2 /etc/nginx /var/www/{app1,app2,errors}; do
    if [[ -d $path ]]; then cp -a --parents "$path" "$backup/"; fi
done

echo "Deploying both sites..."
install -d -m 755 /var/www/{app1,app2,errors}
for app in app1 app2; do
    install -m 644 "$app/index.html" common/style.css common/404.html "/var/www/$app/"
done
install -m 644 common/404.html /var/www/errors/
install -m 644 configs/apache/ports.conf /etc/apache2/ports.conf
install -m 644 configs/apache/app1.conf /etc/apache2/sites-available/
if [[ -L /etc/apache2/sites-enabled/000-default.conf ]]; then
    a2dissite 000-default.conf
fi
a2ensite app1.conf
if [[ -L /etc/nginx/sites-enabled/default ]]; then
    unlink /etc/nginx/sites-enabled/default
fi
for site in app2 loadbalancer; do
    install -m 644 "configs/nginx/$site.conf" /etc/nginx/sites-available/
    ln -sfn "/etc/nginx/sites-available/$site.conf" "/etc/nginx/sites-enabled/$site.conf"
done

echo "Validating both server configurations..."
apache2ctl configtest
nginx -t
systemctl enable apache2 nginx
systemctl restart apache2
systemctl restart nginx
verify
echo "Deployment complete."
