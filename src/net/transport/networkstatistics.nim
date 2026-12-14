import api

proc construct(self: NetworkStatistics, network: NetworkHandler) {.impl: "networkstatistics_construct".} =
  self.network = network
  network.observer = self
  for i in 0 ..< 0x5e:
    self.totals[i].id = int32(i)
    self.previous[i].id = int32(i)
    self.stats[i].id = int32(i)
    let packet = MinecraftPackets.createPacket(int32(i))
    if packet.isNil:
      self.packetNames[i] = "UnknownPacket"
    else:
      self.packetNames[i] = packet.getName()
  self.samples.add NetworkStatisticsSample()

proc destruct(self: NetworkStatistics) {.impl: "networkstatistics_destruct".} =
  self.network.observer = nil
  self.samples = @[]

proc packetSentTo(self: NetworkStatistics, id: NetworkIdentifier, packet: Packet, stream: BinaryStream) {.impl: "networkstatistics_packetSentTo".} =
  let packetId = packet.getId()
  if packetId < 0x5e:
    self.stats[packetId].sentPackets = self.stats[packetId].sentPackets +% 1
    self.stats[packetId].sentBytes = self.stats[packetId].sentBytes +% int32(stream.buffer[].len)
  self.current.packetBytesSent = self.current.packetBytesSent +% int32(stream.buffer[].len)

proc getStats(self: NetworkStatistics, packetId: int32): ptr NetworkStatisticsPacketStats {.impl: "networkstatistics_getStats".} =
  if packetId > 0x5d:
    return nil
  addr self.stats[packetId]

proc packetReceivedFrom(self: NetworkStatistics, id: NetworkIdentifier, packet: Packet, stream: BinaryStream) {.impl: "networkstatistics_packetReceivedFrom".} =
  let packetId = packet.getId()
  if packetId < 0x5e:
    self.stats[packetId].receivedPackets = self.stats[packetId].receivedPackets +% 1
    self.stats[packetId].receivedBytes = self.stats[packetId].receivedBytes +% int32(stream.buffer[].len)
  self.current.packetBytesReceived = self.current.packetBytesReceived +% int32(stream.buffer[].len)

proc dataSentTo(self: NetworkStatistics, id: NetworkIdentifier, data: string) {.impl: "networkstatistics_dataSentTo".} =
  self.current.dataBytesSent = self.current.dataBytesSent +% int32(data.len)

proc dataReceivedFrom(self: NetworkStatistics, id: NetworkIdentifier, data: string) {.impl: "networkstatistics_dataReceivedFrom".} =
  self.current.dataBytesReceived = self.current.dataBytesReceived +% int32(data.len)

proc tick(self: NetworkStatistics) {.impl: "networkstatistics_tick".} =
  self.ticks = self.ticks +% 1
  if self.ticks mod 0x14 == 0:
    self.samples.add self.current
    self.current = NetworkStatisticsSample()
    if self.samples.len > 10:
      self.samples.delete(0)
    for i in 0 ..< 0x5e:
      let packetId = int(self.stats[i].id)
      self.previous[packetId] = self.stats[i]
      self.totals[packetId].sentPackets = self.totals[packetId].sentPackets +% self.stats[i].sentPackets
      self.totals[packetId].sentBytes = self.totals[packetId].sentBytes +% self.stats[i].sentBytes
      self.totals[packetId].receivedPackets = self.totals[packetId].receivedPackets +% self.stats[i].receivedPackets
      self.totals[packetId].receivedBytes = self.totals[packetId].receivedBytes +% self.stats[i].receivedBytes
      self.stats[i].sentPackets = 0
      self.stats[i].sentBytes = 0
      self.stats[i].receivedPackets = 0
      self.stats[i].receivedBytes = 0

proc getVerboseInfo(self: NetworkStatistics): string {.impl: "networkstatistics_getVerboseInfo".} =
  var stats: seq[NetworkStatisticsPacketStats]
  var totalSent = 0'i32
  var totalReceived = 0'i32
  for i in 0 ..< 0x5e:
    totalSent = totalSent +% self.totals[i].sentPackets
    totalReceived = totalReceived +% self.totals[i].receivedPackets
    stats.add self.totals[i]
  result = "Total sent: " & $totalSent & " (" & $self.unkc.dataBytesSent & "/" & $self.unkc.packetBytesSent & " bytes)\n"
  stdSort(stats, proc (a, b: NetworkStatisticsPacketStats): bool {.closure.} =
    cast[uint32](a.sentBytes) > cast[uint32](b.sentBytes))
  for entry in stats:
    if entry.sentBytes != 0 and entry.sentPackets != 0:
      result.add self.packetNames[entry.id] & " (" & $entry.id & "). Bytes: " & $entry.sentBytes & ". Num: " &
        $entry.sentPackets & ". Avg size: " & $cast[int32](cast[uint32](entry.sentBytes) div cast[uint32](entry.sentPackets)) & "\n"
  result.add "\nTotal received: " & $totalReceived & " (" & $self.unkc.dataBytesReceived & "/" & $self.unkc.packetBytesReceived & " bytes)\n"
  stdSort(stats, proc (a, b: NetworkStatisticsPacketStats): bool {.closure.} =
    cast[uint32](a.receivedBytes) > cast[uint32](b.receivedBytes))
  for entry in stats:
    if entry.receivedBytes != 0 and entry.receivedPackets != 0:
      result.add self.packetNames[entry.id] & " (" & $entry.id & "). Bytes: " & $entry.receivedBytes & ". Num: " &
        $entry.receivedPackets & ". Avg size: " & $cast[int32](cast[uint32](entry.receivedBytes) div cast[uint32](entry.receivedPackets)) & "\n"

proc getTotalPreviousSecond(self: NetworkStatistics): NetworkStatisticsSample {.impl: "networkstatistics_getTotalPreviousSecond".} =
  self.samples[self.samples.len - 1]

proc getAverageLast10Seconds(self: NetworkStatistics): NetworkStatisticsSample {.impl: "networkstatistics_getAverageLast10Seconds".} =
  if self.samples.len != 0:
    var a, b, c, d = 0'u32
    for s in self.samples:
      a = a + cast[uint32](s.packetBytesSent)
      b = b + cast[uint32](s.dataBytesSent)
      c = c + cast[uint32](s.packetBytesReceived)
      d = d + cast[uint32](s.dataBytesReceived)
    let n = uint32(self.samples.len)
    result.packetBytesSent = cast[int32](a div n)
    result.dataBytesSent = cast[int32](b div n)
    result.packetBytesReceived = cast[int32](c div n)
    result.dataBytesReceived = cast[int32](d div n)
