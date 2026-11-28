#1
FROM node:22-alpine AS build
WORKDIR /kanban
COPY package*.json /kanban
RUN npm install
COPY . .
RUN npm run build

#2
FROM nginx/nginx-unprivileged:1.30-alpine
COPY --from=build /kanban/dist /usr/share/nginx/html/
USER 101
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD wget -q --spider http://localhost:8080/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
