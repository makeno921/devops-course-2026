# Мониторинг DevOps VM

На Ubuntu VM с Docker Engine и Docker Compose проверьте и запустите конфигурацию:

```bash
sudo docker compose config --quiet
sudo docker compose up -d
sudo docker compose ps
```

С управляющего узла откройте туннель. Замените `IP_VM` адресом Host-only:

```bash
ssh -N -L 19090:127.0.0.1:9090 -L 13000:127.0.0.1:3000 devops@IP_VM
```

В Prometheus (`http://127.0.0.1:19090/targets`) проверьте три источника. В Grafana (`http://127.0.0.1:13000`) смените начальный пароль при первом входе и импортируйте `dashboard.json`, выбрав подготовленный источник Prometheus. Дашборд содержит пять панелей и не содержит исторических метрик.

`sudo docker compose down` останавливает стек и сохраняет именованные тома. Флаг `-v` удаляет тома с историей Prometheus и данными Grafana.
