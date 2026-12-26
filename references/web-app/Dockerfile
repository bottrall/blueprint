FROM node:24.24.0-slim AS web
WORKDIR /web
RUN corepack enable
COPY web/.pnpmfile.mjs web/package.json web/pnpm-lock.yaml web/pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY web .
ARG SENTRY_RELEASE VITE_SENTRY_DSN
RUN --mount=type=secret,id=SENTRY_AUTH_TOKEN,env=SENTRY_AUTH_TOKEN bin/build

FROM ruby:4.1.0-slim AS base
WORKDIR /api
ENV RACK_ENV=production BUNDLE_FROZEN=1 BUNDLE_WITHOUT=development:test

FROM base AS gems
RUN apt-get update && apt-get install --yes --no-install-recommends build-essential libssl-dev
COPY api/.ruby-version api/Gemfile api/Gemfile.lock ./
RUN bundle install && rm -rf /usr/local/bundle/cache

FROM base
RUN apt-get update && apt-get install --yes --no-install-recommends sqlite3 && rm -rf /var/lib/apt/lists
COPY --from=gems /usr/local/bundle /usr/local/bundle
COPY api .
COPY --from=web /web/dist public
ARG SENTRY_RELEASE
ENV SENTRY_RELEASE=$SENTRY_RELEASE
USER 1000:1000
EXPOSE 9292
CMD ["bin/start"]
