check_deploy default inventory
check_deploy default pricing-api
check_http default pricing-api / '"priced"'
