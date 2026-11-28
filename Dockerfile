# Use the same Python version used to generate requirements.txt
FROM python:3.10-slim AS base

# Builder stage
FROM base AS builder

# Install system build tools and wget to fetch grpc_health_probe
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    wget \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Download grpc_health_probe binary for Kubernetes exec health probes
ARG GRPC_HEALTH_PROBE_VERSION=v0.4.25
RUN wget -qO /bin/grpc_health_probe \
    https://github.com/grpc-ecosystem/grpc-health-probe/releases/download/${GRPC_HEALTH_PROBE_VERSION}/grpc_health_probe-linux-amd64 \
    && chmod +x /bin/grpc_health_probe

WORKDIR /build

# Copy requirements
COPY requirements.txt .

# Install compatible build dependencies
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir "setuptools==80.9.0" wheel

# Install Python dependencies
RUN pip install --no-cache-dir --no-build-isolation \
    -r requirements.txt


# Runtime stage
FROM base AS runtime

ENV PYTHONUNBUFFERED=1
ENV PORT=8080

WORKDIR /recommendationservice

# Copy grpc_health_probe binary and installed Python packages
COPY --from=builder /bin/grpc_health_probe /bin/grpc_health_probe
COPY --from=builder /usr/local/lib/python3.10/ /usr/local/lib/python3.10/

# Copy application
COPY . .

EXPOSE 8080

ENTRYPOINT ["python", "recommendation_server.py"]
