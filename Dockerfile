# Dockerfile for running `flutter analyze` in a consistent, containerized
# environment (used by docker-compose.yml's `analyzer` service).
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

ENV FLUTTER_HOME=/opt/flutter
ENV PATH="$FLUTTER_HOME/bin:$PATH"

# Pin a known-good stable Flutter SDK release.
RUN git clone --depth 1 --branch stable https://github.com/flutter/flutter.git $FLUTTER_HOME

RUN flutter config --no-analytics && flutter precache

WORKDIR /app
