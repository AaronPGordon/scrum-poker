#!/bin/bash
set -eu

if test -z "$RAILS_ENV"; then export RAILS_ENV='production'; fi
export RAILS_ENV

if [ -e /tls/tls.crt ]
  # This will properly hash certs out to /etc/ssl/certs/ folder and create
  # the appropriate symlinks needed for ssl consuming appliations.
  then mkdir -p /usr/local/share/ca-certificates
  cp /tls/tls.crt /usr/local/share/ca-certificates/tls.crt
  update-ca-certificates 
fi

# for better memory management
export MALLOC_ARENA_MAX=2

# Paths are assumed to be at ruby-final last WORKDIR in Dockerfile
if [ "${1-default}" = "rails" ]; then
    bundle exec rails assets:precompile
    exec bundle exec puma -e $RAILS_ENV -C config/puma.rb
elif [ "${1-default}" = "db-init" ]; then
    bin/rails db:prepare
else
  while true
  do 
    echo "I am sleeping so you can connect to me." 
    sleep 30
  done
fi