# Конфигурация devops-vm

1. VirtualBox, Ubuntu Server 24.04.5, 2 виртуальных CPU, 2048 МБ ОЗУ, VDI 25 ГиБ.
2. NAT enp0s3 — 10.0.2.15/24. Host-only enp0s8 — 192.168.56.101/24.
3. Подключение с Windows: 127.0.0.1:2222 через NAT.
4. student — установочная учётная запись. devops — администратор в группе sudo с отдельным ключом Ed25519.
5. Параметры SSH заданы в /etc/ssh/sshd_config.d/99-hardening.conf. Запрещены пароли и вход root, разрешён devops, MaxAuthTries=3.
6. UFW: входящий трафик deny, исходящий allow. 80/tcp и 443/tcp разрешены, 2222/tcp ограничен по частоте.
7. Исходный снимок 01-clean-install. Итоговый снимок 07-kr2.

## 8. Веб-сервер

Пакет nginx. Активирован /etc/nginx/sites-available/devops-site через ссылку в sites-enabled. Каталог /var/www/devops-site принадлежит devops, режим 755. Файл index.html имеет режим 644. HTTP перенаправляется на HTTPS кодом 301.

Сертификат /etc/ssl/certs/devops.crt имеет режим 644. Ключ /etc/ssl/private/devops.key принадлежит root, режим 600. Срок действия сертификата 365 дней.

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 -subj /CN=devops.local \
  -addext subjectAltName=DNS:devops.local -keyout /etc/ssl/private/devops.key \
  -out /etc/ssl/certs/devops.crt
```

## 9. Контейнеризация

Docker Engine 29.1.3 и Compose 2.40.3 установлены из репозиториев Ubuntu пакетами docker.io и docker-compose-v2. Docker управляется через sudo. Проект расположен в /home/devops/course/app. Файл .env создаётся на сервере и имеет режим 600.

Flask слушает порт 5000 внутри контейнера. Публикация ограничена 127.0.0.1:5000. PostgreSQL доступен приложению по DNS-имени db в сети Compose, порт на хосте не опубликован. Том db_data хранит данные БД. Nginx передаёт запросы /app/ на http://127.0.0.1:5000/.
