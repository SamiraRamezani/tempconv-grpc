# ---------- build stage ----------
    FROM golang:1.24-alpine AS builder

    WORKDIR /app
    
    RUN apk add --no-cache git
    
    COPY go.mod go.sum ./
    RUN go mod download
    
    COPY . .
    
    RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
        go build -ldflags="-w -s" -o /tempconv .
    
    # ---------- run stage ----------
    FROM alpine:3.19
    
    RUN apk --no-cache add ca-certificates
    
    WORKDIR /
    
    COPY --from=builder /tempconv /tempconv
    
    EXPOSE 8081
    EXPOSE 50051
    
    ENTRYPOINT ["/tempconv"]
    