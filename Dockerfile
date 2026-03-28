# Stage 1: Build the React application
FROM node:20-bullseye-slim AS builder
ARG REACT_APP_NAME=Pybricks

# Set working directory
WORKDIR /app

# Copy manifest and Yarn configuration for dependency caching
COPY package.json yarn.lock .yarnrc.yml ./
COPY .yarn/ ./.yarn/

# Install system packages required for native modules (canvas, esbuild, etc.)
RUN --mount=type=cache,target=/var/lib/apt/lists \
    --mount=type=cache,target=/var/cache/apt \
    apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-setuptools \
    python3-distutils \
    build-essential \
    pkg-config \
    libcairo2-dev \
    libpango1.0-dev \
    libjpeg-dev \
    libgif-dev \
    librsvg2-dev \
    libpixman-1-dev \
    libfreetype6-dev \
    libfontconfig1-dev \
    libpng-dev

ENV npm_config_python=python3
ENV PYTHON=python3
ENV PKG_CONFIG_PATH=/usr/lib/x86_64-linux-gnu/pkgconfig:/usr/lib/pkgconfig:/usr/share/pkgconfig

# Install dependencies using the pinned Yarn version
RUN corepack enable && yarn install --immutable

# Copy source code
COPY . .

# Build the application
ENV REACT_APP_NAME=${REACT_APP_NAME}
RUN yarn build

# Stage 2: Production server with nginx
FROM nginx:alpine AS production

# Remove default nginx configuration
RUN rm -rf /usr/share/nginx/html/*

# Copy built React application from builder stage
COPY --from=builder /app/build /usr/share/nginx/html

# Copy custom nginx configuration
COPY nginx/nginx.conf /etc/nginx/nginx.conf
COPY nginx/default.conf /etc/nginx/conf.d/default.conf

# Expose port 80
EXPOSE 80

# Start nginx
CMD ["nginx", "-g", "daemon off;"]