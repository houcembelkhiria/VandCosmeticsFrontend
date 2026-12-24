FROM node:20-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
ARG VITE_API_URL
ARG VITE_SUPABASE_URL
ARG VITE_SUPABASE_ANON_KEY
RUN npm run build

# Pinned (was nginx:alpine): bump deliberately. 1.30.x is the nginx stable branch.
FROM nginx:1.30.9-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
# Traefik does not route to a container whose health is still "starting": without --start-interval the first
# probe runs only after --interval (30 s), so every recreate left the shop unrouted for about 30 s.
# --start-interval needs Docker Engine 25 or later on the host that builds and runs the image.
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --start-interval=2s --retries=3 \
  CMD wget -q --spider http://127.0.0.1/ || exit 1
