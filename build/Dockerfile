FROM golang:alpine

WORKDIR /app
RUN apk add make git
RUN git clone https://github.com/zmap/zdns.git .
RUN go mod download
RUN CGO_ENABLED=0 GOOS=linux go build -o /zdns

FROM alpine:latest
COPY --from=0 /zdns /bin/zdns
RUN apk add bash jq git
WORKDIR /app
COPY index.html ./index.html
COPY check.sh ./check.sh
COPY cron.sh ./cron.sh
CMD ./cron.sh
