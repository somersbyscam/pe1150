import api

proc sendPacket*(sender: PacketSender, packet: Packet) {.raises: [].} =
  sender.send(packet)
