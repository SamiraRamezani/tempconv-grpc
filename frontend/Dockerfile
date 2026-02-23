# Build stage: Flutter web for linux/amd64 (GKE nodes).
# Uses Debian + Flutter SDK to produce static files.
FROM --platform=linux/amd64 debian:bookworm-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl git unzip xz-utils zip libglu1-mesa ca-certificates \
    && rm -rf /var/lib/apt/lists/*

ARG FLUTTER_SDK=/usr/local/flutter
ARG FLUTTER_VERSION=3.24.0
RUN git clone https://github.com/flutter/flutter.git $FLUTTER_SDK \
    && cd $FLUTTER_SDK && git checkout $FLUTTER_VERSION
ENV PATH="$FLUTTER_SDK/bin:$FLUTTER_SDK/bin/cache/dart-sdk/bin:${PATH}"

RUN flutter config --no-analytics && flutter precache --web

WORKDIR /app
COPY pubspec.yaml pubspec.lock* ./
RUN flutter pub get
COPY . .
RUN flutter build web --release

# Run stage: nginx serves the built web app and proxies API to backend
FROM --platform=linux/amd64 nginx:alpine
COPY --from=builder /app/build/web /usr/share/nginx/html
COPY web/nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
