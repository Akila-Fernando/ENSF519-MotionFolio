FROM node:22-bookworm-slim AS builder

WORKDIR /app

COPY package.json package-lock.json .npmrc ./

RUN npm ci

COPY . .

RUN npm run build


FROM nginx:stable-alpine

COPY --from=builder /app/build/ \
    /usr/share/nginx/html/

COPY nginx.conf \
    /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]