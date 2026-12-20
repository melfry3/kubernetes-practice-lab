check_deploy default greeting-api
check_http default greeting-api / 'Hello from the greeting ConfigMap'
