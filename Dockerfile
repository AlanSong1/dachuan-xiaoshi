FROM node:24-bookworm-slim AS build
WORKDIR /app
ADD dachuan-cn-source.tar.gz ./
RUN node build.mjs

FROM node:24-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production PORT=3000 BIND_HOST=0.0.0.0 DATA_DIR=/var/lib/dachuan
RUN mkdir -p /var/lib/dachuan && chown node:node /var/lib/dachuan
COPY --from=build /app/package.json ./
COPY --from=build /app/dist/server/index.js ./dist/server/index.js
COPY --from=build /app/drizzle/*.sql ./drizzle/
COPY --from=build /app/runtime/server.mjs /app/runtime/database.mjs /app/runtime/admin-account.mjs ./runtime/
USER node
EXPOSE 3000
CMD ["node", "runtime/server.mjs"]
