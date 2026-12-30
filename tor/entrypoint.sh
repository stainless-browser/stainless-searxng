#!/bin/sh
# Lets only Tor out of this network, which SearXNG shares, then starts Tor.
set -eu

for ipt in iptables ip6tables; do
  # After a restart on the VPN's network the rules are still there. Leave them,
  # so that there is no moment without them.
  if $ipt -C OUTPUT -j TOR_ONLY 2>/dev/null; then
    continue
  fi
  $ipt -N TOR_ONLY 2>/dev/null || $ipt -F TOR_ONLY
  $ipt -A TOR_ONLY -m owner --uid-owner tor -j RETURN
  # On the VPN's network, Gluetun runs as root and has its own firewall.
  if [ "${SHARED_WITH_VPN:-}" = 1 ]; then
    $ipt -A TOR_ONLY -m owner --uid-owner 0 -j RETURN
  fi
  # Name lookups would reveal which engines are used. The resolver can be on a
  # loopback address, so these go before the loopback rule.
  $ipt -A TOR_ONLY -p udp --dport 53 -j REJECT
  $ipt -A TOR_ONLY -p tcp --dport 53 -j REJECT
  if [ "$ipt" = iptables ]; then
    $ipt -A TOR_ONLY -d 127.0.0.11 -j REJECT
  fi
  $ipt -A TOR_ONLY -o lo -j RETURN
  # Answers to the browser.
  $ipt -A TOR_ONLY -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
  $ipt -A TOR_ONLY -j REJECT
  $ipt -I OUTPUT 1 -j TOR_ONLY
done

# Not truncated in place: after a restart it belongs to tor, and the kernel then
# refuses to open it, even for root.
rm -f /tmp/tor.log
: >/tmp/tor.log
chown -R tor /var/lib/tor /tmp/tor.log
exec su-exec tor tor -f /etc/tor/torrc
