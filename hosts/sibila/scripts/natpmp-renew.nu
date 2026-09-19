const GATEWAY = "10.2.0.1"
const LIFETIME = "60"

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

def rule [port: int, protocol: string]: nothing -> list<string> {
  [
      "--in-interface" $env.VPN_INTERFACE
      "--protocol" $protocol
      "--destination-port" ($port | into string)
      "--jump" "ACCEPT"
  ]
}

def has-rule [spec: list<string>]: nothing -> bool {
    (^iptables --wait --check INPUT ...$spec | complete | get exit_code) == 0
}

def open-port [port: int] {
    for protocol in ["tcp" "udp"] {
        let spec = (rule $port $protocol)
        if not (has-rule $spec) {
            ^iptables --wait --append INPUT ...$spec
        }
    }
}

def close-port [port: int] {
    for protocol in ["tcp" "udp"] {
        let spec = (rule $port $protocol)
        while (has-rule $spec) {
            ^iptables --wait --delete INPUT ...$spec
        }
    }
}

def main [] {
    let udp_port = (map-port "udp")
    let port = (map-port "tcp")

    if $udp_port != $port {
      print --stderr $"warning: Proton mapped TCP to ($port) but UDP to ($udp_port)"
    }

    open-port $port

    let current = (try {
      http get (api "preferences") | get listen_port
    } catch {
        error make { msg: "qBittorrent WebUI unreachable from localhost; is the localhost authentication bypass on?" }
    })

    if $current != $port {
      close-port $current

      http post --content-type "application/x-www-form-urlencoded" (api "setPreferences") {
          json: ({ listen_port: $port } | to json --raw)
      } | ignore

      print $"qBittorrent listen port: ($current) -> ($port)" 
    }
}
