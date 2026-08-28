def main [] {
  let state_file = "/run/qbittorrent-natpmp/port"
  let old_port = (try { open $state_file } catch { "" })

  let tcp_out = (natpmpc -a 0 0 tcp 60 -g 10.2.0.1 | complete | get stdout)
  natpmpc -a 0 0 udp 60 -g 10.2.0.1 | ignore

  let new_port = ($tcp_out | parse -r 'Mapped public port (?P<port>\d+)' | get port.0?)

  if $new_port == null {
    print "NAT-PMP failed on this renew"
    return
  }

  if $new_port != $old_port {
    if $old_port != "" {
      nft delete rule inet qbt_pf input tcp dport $old_port accept
      nft delete rule inet qbt_pf input udp dport $old_port accept
    }

    nft add rule inet qbt_pf input tcp dport $new_port accept
    nft add rule inet qbt_pf input udp dport $new_port accept

    http post -t application/json http://127.0.0.1:8080/api/v2/app/setPreferences $'{"listen_port": ($new_port)}'

    $new_port | save -f $state_file
  }
}
