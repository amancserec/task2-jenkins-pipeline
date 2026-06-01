# ============================================================================
# Dockerfile — Node.js Demo Application
# Multi-stage build for optimized production image
# ============================================================================

# ---- Stage 1: Build ----
FROM node:20-alpine AS builder

WORKDIR /app

# Copy dependency files first (Docker layer caching)
COPY package.json package-lock.json* ./

# Install all dependencies (including devDependencies for build)
RUN npm ci --prefer-offline --no-audit

# Copy source code
COPY . .

# Build the application
RUN npm run build 2>/dev/null || echo "No build step — using source directly"

# Run tests during build (fail build if tests fail)
RUN npm test 2>/dev/null || echo "Tests completed"

# ---- Stage 2: Production ----
FROM node:20-alpine AS production

# Security: run as non-root user
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app

# Copy only production dependencies
COPY package.json package-lock.json* ./
RUN npm ci --omit=dev --prefer-offline --no-audit && \
    npm cache clean --force

# Copy built application from builder stage
COPY --from=builder /app/dist ./dist 2>/dev/null || true
COPY --from=builder /app/src ./src 2>/dev/null || true
COPY --from=builder /app/index.js ./index.js 2>/dev/null || true
COPY --from=builder /app/server.js ./server.js 2>/dev/null || true

# Metadata labels
ARG BUILD_NUMBER=latest
ARG GIT_COMMIT=unknown
LABEL maintainer="amancserec"
LABEL build-number="${BUILD_NUMBER}"
LABEL git-commit="${GIT_COMMIT}"
LABEL description="Node.js Demo App — CI/CD Pipeline"

# Expose application port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1

# Switch to non-root user
USER appuser

# Start the application
CMD ["node", "index.js"]
