#!/usr/bin/env bash
set -uo pipefail

fail=0
app_dir=${AUDIT_APP_DIR:-/home/devops/course/app}
cert_seconds=${AUDIT_CERT_SECONDS:-2592000}
check() {
    local label=$1 expected=$2 actual=$3
    if [[ $actual == "$expected" ]]; then
        printf '[OK] %s\n' "$label"
    else
        printf '[FAIL] %s (expected %s, got %s)\n' "$label" "$expected" "$actual"
        fail=1
    fi
}
sshd_config=$(sshd -T)
param() { awk -v key="$1" '$1 == key {print $2}' <<< "$sshd_config"; }
check 'SSH root login disabled' no "$(param permitrootlogin)"
check 'SSH password authentication disabled' no "$(param passwordauthentication)"
check 'SSH MaxAuthTries' 3 "$(param maxauthtries)"
check 'SSH listener on 2222' 2222 "$(param port | grep -Fx 2222)"
firewall=$(LC_ALL=C ufw status verbose)
check 'UFW active' active "$(awk '/^Status:/{print $2}' <<< "$firewall")"
check 'UFW default incoming' deny "$(awk '/^Default:/{print $2}' <<< "$firewall")"
check 'Nginx active' active "$(systemctl is-active nginx)"
check 'Nginx configuration valid' 0 "$(nginx -t >/dev/null 2>&1; echo $?)"
check 'No world-writable web objects' "" "$(find /var/www/devops-site -perm -o+w -print)"
check 'TLS key mode' 600 "$(stat -c %a /etc/ssl/private/devops.key)"
check 'TLS certificate valid for at least 30 days' 0 "$(openssl x509 -in /etc/ssl/certs/devops.crt -checkend "$cert_seconds" -noout >/dev/null; echo $?)"
check 'Docker active' active "$(systemctl is-active docker)"
db_id=$(docker compose --project-directory "$app_dir" ps -q db)
check 'PR7 PostgreSQL healthy' healthy "$(docker inspect -f '{{.State.Health.Status}}' "$db_id")"
check 'PR7 dotenv mode' 600 "$(stat -c %a "$app_dir/.env")"
check 'No non-loopback listener on TCP 5000 or 5432' "" "$(ss -H -tln | awk '$4 ~ /:(5000|5432)$/ && $4 !~ /^127[.]0[.]0[.]1:/ {print $4}')"
check 'PR7 application on loopback' 127.0.0.1:5000 "$(docker compose --project-directory "$app_dir" port app 5000)"
check 'PR7 app available over HTTPS' 200 "$(curl -sS -o /dev/null -w '%{http_code}' --cacert /etc/ssl/certs/devops.crt --resolve devops.local:443:127.0.0.1 https://devops.local/app/health)"
if [[ ${1:-} == --kr2 ]]; then
    RedisId=$(docker compose --project-directory /home/devops/kr2 ps -q redis)
    check 'KR2 Redis service healthy' healthy "$(docker inspect -f '{{.State.Health.Status}}' "$RedisId")"
    check 'KR2 publish on loopback' 127.0.0.1:8004 "$(docker compose --project-directory /home/devops/kr2 port app 8004)"
    check 'KR2 secret file mode' 600 "$(stat -c %a /home/devops/kr2/.env)"
    check 'KR2 certificate valid for at least 30 days' 0 "$(openssl x509 -in /etc/ssl/certs/kr2.crt -checkend 2592000 -noout >/dev/null; echo $?)"
    check 'KR2 Nginx resource enabled' 0 "$(test -L /etc/nginx/sites-enabled/kr2; echo $?)"
fi
exit "$fail"
