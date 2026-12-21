FROM nginx:alpine

# Copy custom nginx configuration template
COPY nginx.conf /etc/nginx/templates/default.conf.template

# Copy pre-compiled Flutter Web release build
COPY build/web /usr/share/nginx/html

# Pre-compress JS, MJS, WASM, CSS, JSON, HTML & SVG at maximum gzip -9 for instant gzip_static serving
RUN find /usr/share/nginx/html -type f \( -name "*.js" -o -name "*.mjs" -o -name "*.wasm" -o -name "*.css" -o -name "*.json" -o -name "*.html" -o -name "*.svg" \) -exec gzip -9 -k -f {} +

# Cloud Run dynamic PORT
ENV PORT=8080
EXPOSE 8080

CMD ["sh", "-c", "envsubst '${PORT}' < /etc/nginx/templates/default.conf.template > /etc/nginx/conf.d/default.conf && exec nginx -g 'daemon off;'"]
