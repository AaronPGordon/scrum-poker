ARG RUBY_VERSION=3.3.1
FROM ruby:$RUBY_VERSION-alpine AS ruby-builder

RUN apk add \
  git \
  build-base \
  openssl-dev \
  postgresql-dev \
  nodejs \
  npm \
  tzdata \
  yarn

RUN gem install bundler:2.3.12

RUN gem update --system

WORKDIR /opt/scrum/
COPY Gemfile* /opt/scrum/

# Use GitHub API key
# Mount the secret from build host ENV
# docker build --secret id=GITHUB_TOKEN .
RUN --mount=type=secret,id=GITHUB_TOKEN,required=true \
  git config --global url."https://$(cat /run/secrets/GITHUB_TOKEN)@github.com/".insteadOf "https://github.com/" && \
  git config --global url."https://$(cat /run/secrets/GITHUB_TOKEN):@github.com".insteadOf "ssh://git@github.com"


# Install application gems
# Install application gems
RUN bundle config --global frozen 1 \
 && bundle config set without 'development test' \
 && bundle config build.puma --with-ssl-dir=/usr/lib \
 && bundle install -j4 --retry 3

RUN wget https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem

# Install JavaScript dependencies and compile assets
COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile

COPY . .
RUN SECRET_KEY_BASE=dummy \
    RAILS_ENV=production \
    bundle exec rails assets:precompile

# =============================================================================
# PUBLISH: Create final image while pulling compiled gems from ruby-builder
# =============================================================================
FROM ruby:$RUBY_VERSION-alpine AS ruby-final

# NOTE:  Alpine uses 'ash' as a shell by default, install bash
#        to support interoperability of existing pipeline tooling.
# NOTE:  ca-certificates creates proper symlinking
RUN apk add --no-cache \
  bash \
  tzdata \
  ca-certificates \
  openssl \
  openssl-dev \
  postgresql-client \
  nodejs \
  npm \
  yarn

COPY --from=ruby-builder /opt/scrum/global-bundle.pem /opt/scrum/global-bundle.crt

COPY --from=ruby-builder /usr/local/bundle /usr/local/bundle

COPY --chown=33:33 . /opt/scrum/

# WORKDIR sets working directory for any following RUN/CMD/ENTRYPOINT steps
WORKDIR /opt/scrum

# Make scripts executable
RUN chmod +x /opt/scrum/docker/build/entrypoint.sh

ENTRYPOINT ["bash", "/opt/scrum/docker/build/entrypoint.sh", "rails"]