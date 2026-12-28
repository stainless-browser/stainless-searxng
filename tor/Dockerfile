FROM alpine:3.25
RUN apk add --no-cache iptables ip6tables su-exec tor
COPY torrc /etc/tor/torrc
COPY entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
HEALTHCHECK --interval=3s --timeout=3s --start-period=90s --retries=3 \
  CMD grep -q 'Bootstrapped 100%' /tmp/tor.log
