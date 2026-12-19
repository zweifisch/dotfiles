redis-eval(){
    redis-cli eval "$(cat $1)" "${@:2}"
}

memcached-flush(){
    php -r '$m = new Memcached; $m->addServer("localhost",11211); $m->deleteMulti($m->getAllKeys());'
}

memcached-keys(){
    php -r '$m = new Memcached; $m->addServer("localhost",11211); echo implode("\n",$m->getAllKeys());'
}

mysql-create-db() {
    echo -n "database: "
    read db
    sql="create database \`$db\` CHARACTER SET utf8 COLLATE utf8_general_ci;"
    echo $sql
    echo -n "continue? [Ny] "
    read REPLY
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo mysql -e "$sql"
    fi
}

mysql-create-user() {
    echo -n "db: "
    read db
    echo -n "user: "
    read user
    echo -n "password for $user: "
    read password
    sql="GRANT ALL PRIVILEGES ON $db.* TO $user@'%' IDENTIFIED BY '$password'; FLUSH PRIVILEGES; SHOW GRANTS FOR $user@'%';"
    echo $sql
    echo -n "continue? [Ny] "
    read REPLY
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo mysql -e "$sql"
    fi
}

redis-batch-del (){
    redis-cli keys "$1*" | awk '{print $1}' | xargs redis-cli del
}

redis-last-key() {
    for key in $(redis-cli keys "$1" | awk '{print $1}'); do echo $(redis-cli ttl $key | awk '{print $1}') $key; done | sort -nr | head -1 | awk '{print $2}'
}

redis-keys () {
    redis-cli --raw keys '*'
}

redis-get () {
    redis-cli get $1
}

redis-get-json () {
    redis-cli get $1 | jq -r .
}

_redis-get () {
    _arguments ":::($(redis-keys))"
}
compdef _redis-get redis-get
compdef _redis-get redis-get-json
