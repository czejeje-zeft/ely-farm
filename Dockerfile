# Static site: serves dist/ with the same Nginx config as the VPS install.
FROM nginx:stable-alpine
ENV PORT=80
ARG RAILWAY_GIT_COMMIT_SHA=unknown
COPY deploy/nginx.conf /etc/nginx/templates/default.conf.template
# Nginx fills ${PORT} into the template at start; Railway sets PORT.
RUN sed -i 's/listen 80;/listen ${PORT};/' /etc/nginx/templates/default.conf.template
COPY dist/ /usr/share/nginx/html/
RUN printf '{"service":"ely-farm","commit":"%s"}\n' "$RAILWAY_GIT_COMMIT_SHA" > /usr/share/nginx/html/version.json
