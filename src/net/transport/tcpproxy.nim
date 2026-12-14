import api

proc destruct(self: TcpProxy) {.impl: "tcpproxy_destruct".} =
  discard
