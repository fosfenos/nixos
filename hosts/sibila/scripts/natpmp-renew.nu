const GATEWAY = "10.2.0.1"
const LIFETIME = "60"
const CHAIN = "NATPMP"

def map-port [protocol: string]: nothing -> int {
  let result = (^natpmpc -a 1 0 $protocol $LIFETIME -g $GATEWAY | complete)
  let mapped = ($result.stdout | parse --regex 'Mapped public port (?P<port>\d+) protocol')

  if ($mapped | is-empty) {
    error make { msg: $"NAT-PMP mapping failed for ($protocol): ($result.stderr | str trim)" }
  }

  $mapped | first | get port | into int
}

def api [endpoint: string]: nothing -> string {
  $"http://127.0.0.1:($env.QBITTORRENT_WEBUI_PORT)/api/v2/app/($endpoint)"
}

def sync-firewall [tcp_port: int, udp_port: int] {
  # Dedicated chain: flushing and repopulating guarantees no stale rules ever leak.
  if (^iptables --wait --list $CHAIN | complete | get exit_code) != 0 {
    ^iptables --wait --new-chain $CHAIN
  }

  let jump = ["--in-interface" $env.VPN_INTERFACE "--jump" $CHAIN]
  if (^iptables --wait --check INPUT ...$jump | complete | get exit_code) != 0 {
    ^iptables --wait --append INPUT ...$jump
  }

  ^iptables --wait --flush $CHAIN
  ^iptables --wait --append $CHAIN --protocol tcp --destination-port ($tcp_port | into string) --jump ACCEPT
  ^iptables --wait --append $CHAIN --protocol udp --destination-port ($udp_port | into string) --jump ACCEPT
}

def main [] {
  let udp_port = (map-port "udp")
  let port = (map-port "tcp")

  if $udp_port != $port {
    print --stderr $"warning: Proton mapped TCP to ($port) but UDP to ($udp_port)"
  }

  sync-firewall $port $udp_port

  let current = (try {
    http get (api "preferences") | get listen_port
  } catch {
    error make { msg: "qBittorrent WebUI unreachable from localhost; is the localhost authentication bypass on?" }
  })

  if $current != $port {
    http post --content-type "application/x-www-form-urlencoded" (api "setPreferences") {
      json: ({ listen_port: $port } | to json --raw)
    } | ignore

    print $"qBittorrent listen port: ($current) -> ($port)"
  }
}
