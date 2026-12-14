import api

proc disallowBatching(self: Packet): bool {.impl: "packet_disallowBatching".} =
  false

proc destruct(self: Packet) {.impl: "packet_destruct".} =
  discard
