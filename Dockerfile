# Multi-stage build for GoSuki
# Stage 1: Build
FROM golang:1.24-alpine AS builder

# Install build dependencies (sqlite3 dev libraries and build tools)
RUN apk add --no-cache \
    gcc \
    g++ \
    musl-dev \
    sqlite-dev \
    git \
    make

WORKDIR /build

# Copy go mod files first for better caching
COPY go.mod go.sum ./
RUN go mod download

# Copy source code
COPY . .

# Build the application
# Using release target from Makefile
RUN make release

# Stage 2: Runtime
FROM alpine:latest

# Install runtime dependencies
RUN apk add --no-cache \
    sqlite-libs \
    ca-certificates \
    tzdata

# Create non-root user
RUN addgroup -g 1000 gosuki && \
    adduser -D -u 1000 -G gosuki gosuki

# Create data directory
RUN mkdir -p /data && \
    chown -R gosuki:gosuki /data

WORKDIR /app

# Copy binaries from builder
COPY --from=builder /build/build/gosuki /app/gosuki
COPY --from=builder /build/build/suki /app/suki

# Change ownership
RUN chown -R gosuki:gosuki /app

USER gosuki

# Expose the web UI port
EXPOSE 2025

# Set environment variables
ENV GOSUKI_DATA_DIR=/data

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:2025/ || exit 1

# Run gosuki in server mode
CMD ["/app/gosuki", "start"]
