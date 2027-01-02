FROM --platform=$BUILDPLATFORM node:26.14.0-alpine@sha256:454d0b047f8c94058fee4e5c4c05c6ff84eb61989321c334cbb6f343f295a9eb AS build
RUN apk add --update --no-cache openjdk17-jre-headless

WORKDIR /app

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY scripts/ ./scripts/

# Node.js 26 no longer bundles Corepack; install pnpm explicitly.
RUN npm install --global --no-fund --no-audit pnpm@11.6.0
RUN pnpm install --frozen-lockfile

COPY . .
RUN pnpm gen-api

RUN NODE_ENV=production pnpm build

FROM nginx:1.31-alpine@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8

RUN addgroup -S appgroup && adduser -S appuser -G appgroup

COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

RUN mkdir -p /app/override && \
    chown -R appuser:appgroup /app/override /var/cache/nginx /var/log/nginx && \
    sed -i 's/^user/#user/' /etc/nginx/nginx.conf && \
    sed -i 's|^pid.*|pid /tmp/nginx.pid;|' /etc/nginx/nginx.conf

USER appuser
EXPOSE 8080

VOLUME ["/app/override"]

CMD ["nginx", "-g", "daemon off;"]