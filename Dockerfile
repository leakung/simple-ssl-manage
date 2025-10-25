FROM nginx:alpine

# Install openssl for SSL operations
RUN apk add --no-cache openssl bash

# Create SSL directory
RUN mkdir -p /etc/nginx/ssl

# Copy initialization script
COPY init-ssl.sh /docker-entrypoint.d/10-init-ssl.sh
RUN chmod +x /docker-entrypoint.d/10-init-ssl.sh

# Copy nginx configuration
COPY nginx.conf /etc/nginx/nginx.conf

# Expose ports
EXPOSE 80 443

CMD ["nginx", "-g", "daemon off;"]
