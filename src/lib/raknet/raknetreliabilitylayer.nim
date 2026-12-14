import api

proc ceil(T: typedesc[RakNet], d: float64): float64 {.impl: "raknetreliabilitylayer_ceil".} =
  if zfNe(float64(nbF64ToI32(d)), d):
    float64(nbF64ToI32(d + 1.0))
  else:
    d

proc splitPacketChannelComp(T: typedesc[RakNet], key: ptr uint16, data: ptr ptr RakNetSplitPacketChannel): int32 {.impl: "raknetreliabilitylayer_splitPacketChannelComp".} =
  if data[].splitPacketId <= key[]:
    int32(key[] != data[].splitPacketId)
  else:
    -1

proc splitPacketIndexComp(T: typedesc[RakNet], key: ptr uint32, data: ptr ptr RakNetInternalPacket): int32 {.impl: "raknetreliabilitylayer_splitPacketIndexComp".} =
  if data[].splitPacketIndex <= key[]:
    int32(key[] != data[].splitPacketIndex)
  else:
    -1

proc construct(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_construct".} =
  self = RakNetReliabilityLayer()
  self.timeoutTime = 10000
  self.initializeVariables()
  self.datagramHistoryMessagePool.setPageSize(0x400)
  self.internalPacketPool.setPageSize(0x760)
  self.refCountedDataPool.setPageSize(0x100)

proc initializeVariables(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_initializeVariables".} =
  for i in 0 ..< 32:
    self.heapIndexOffsets[i] = RakNetUint24_t(val: 0)
  self.statistics = RakNetStatistics()
  self.orderedWriteIndex = default(array[32, RakNetUint24_t])
  self.sequencedWriteIndex = default(array[32, RakNetUint24_t])
  self.orderedReadIndex = default(array[32, RakNetUint24_t])
  self.highestSequencedReadIndex = default(array[32, RakNetUint24_t])
  self.statistics.connectionStartTime = RakNet.getTimeUS()
  self.splitPacketId = 0
  self.elapsedTimeSinceLastUpdate = 0
  self.throughputCapCountdown = 0
  self.sendReliableMessageNumberIndex = RakNetUint24_t(val: 0)
  self.internalOrderIndex = RakNetUint24_t(val: 0)
  self.timeToNextUnreliableCull = 0
  self.unreliableLinkedListHead = nil
  self.lastUpdateTime = RakNet.getTimeUS()
  self.bandwidthExceededStatistic = false
  self.unreliableTimeout = 0
  self.lastBpsClear = 0
  self.countdownToNextPacketPair = 15
  self.remoteSystemTime = 0
  self.nextAllowedThroughputSample = 0
  self.cheater = false
  self.deadConnection = false
  self.timeOfLastContinualSend = 0
  self.timeLastDatagramArrived = uint32(RakNet.getTimeMS())
  self.receivedPacketsBaseIndex = RakNetUint24_t(val: 0)
  self.resetReceivedPackets = true
  self.receivePacketCount = 0
  self.timeBetweenPackets = 350000
  self.ackPingIndex = 0
  self.ackPingSum = 0
  self.nextSendTime = self.lastUpdateTime
  self.unacknowledgedBytes = 0
  self.resendLinkedListHead = nil
  self.totalUserDataBytesAcked = 0.0
  self.datagramHistoryPopCount = RakNetUint24_t(val: 0)
  self.outgoingPacketBufferNextWeights = [0'u64, 3, 10, 27]
  for i in 0 ..< 7:
    self.bpsMetrics[i].total1 = 0
    self.bpsMetrics[i].lastSec1 = 0
    if self.bpsMetrics[i].dataQueue.allocationSize != 0:
      if self.bpsMetrics[i].dataQueue.allocationSize > 0x20:
        rakDeleteArray(self.bpsMetrics[i].dataQueue.queueArray)
        self.bpsMetrics[i].dataQueue.queueArray = nil
        self.bpsMetrics[i].dataQueue.allocationSize = 0
      self.bpsMetrics[i].dataQueue.head = 0
      self.bpsMetrics[i].dataQueue.tail = 0

proc destruct(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_destruct".} =
  self.freeThreadSafeMemory()

  for i in countdown(6, 0):
    self.bpsMetrics[i].destruct()
  destruct(self.refCountedDataPool)
  clear(self.naks.ranges.orderedList, false, rlFile, 0'u32)
  clear(self.acknowlegements.ranges.orderedList, false, rlFile, 0'u32)
  clear(self.incomingAcks.ranges.orderedList, false, rlFile, 0'u32)
  destruct(self.datagramSizesInBytes)
  destruct(self.datagramsToSendThisUpdateIsPair)
  destruct(self.packetsToSendThisUpdateDatagramBoundaries)
  destruct(self.packetsToDeallocThisUpdate)
  destruct(self.packetsToSendThisUpdate)
  self.congestionManager.destruct()
  if self.hasReceivedPacketQueue.allocationSize != 0 and not self.hasReceivedPacketQueue.queueArray.isNil:
    rakDeleteArray(self.hasReceivedPacketQueue.queueArray)
  for i in countdown(31, 0):
    destruct(self.orderingHeaps[i].heap)
  clear(self.splitPacketChannelList.orderedList, false, rlFile, 0'u32)
  destruct(self.outgoingPacketBuffer.heap)
  destruct(self.internalPacketPool)
  destruct(self.unreliableWithAckReceiptHistory)
  destruct(self.datagramHistoryMessagePool)
  if self.datagramHistory.allocationSize != 0 and not self.datagramHistory.queueArray.isNil:
    rakDeleteArray(self.datagramHistory.queueArray)
  if self.outputQueue.allocationSize != 0 and not self.outputQueue.queueArray.isNil:
    rakDeleteArray(self.outputQueue.queueArray)

proc freeMemory(self: var RakNetReliabilityLayer, freeAllImmediately: bool) {.impl: "raknetreliabilitylayer_freeMemory".} =
  self.freeThreadSafeMemory()

proc reset(self: var RakNetReliabilityLayer, resetVariables: bool, mtuSize: int32, useSecurity: bool) {.impl: "raknetreliabilitylayer_reset".} =
  self.freeThreadSafeMemory()
  if resetVariables:
    self.initializeVariables()
    self.congestionManager.init(RakNet.getTimeUS(), cast[uint32](mtuSize - 28))

proc setTimeoutTime(self: var RakNetReliabilityLayer, time: uint32) {.impl: "raknetreliabilitylayer_setTimeoutTime".} =
  self.timeoutTime = time

proc getTimeoutTime(self: var RakNetReliabilityLayer): int32 {.impl: "raknetreliabilitylayer_getTimeoutTime".} =
  cast[int32](self.timeoutTime)

proc initHeapWeights(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_initHeapWeights".} =
  self.outgoingPacketBufferNextWeights = [0'u64, 3, 10, 27]

proc freeInternalPacketData(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, file: cstring, line: uint32) {.impl: "raknetreliabilitylayer_freeInternalPacketData".} =
  if internalPacket.isNil:
    return
  if internalPacket.allocationScheme == 1:
    let counted = internalPacket.refCountedData
    if not counted.isNil:
      counted.refCount = counted.refCount - 1
      if counted.refCount == 0:
        rakFreeEx(counted.sharedDataBlock, file, line)
        internalPacket.refCountedData.sharedDataBlock = nil
        self.refCountedDataPool.release(internalPacket.refCountedData, file, line)
        internalPacket.refCountedData = nil
  else:
    if internalPacket.allocationScheme == 0:
      if internalPacket.data.isNil:
        return
      rakFreeEx(internalPacket.data, file, line)
    internalPacket.data = nil

proc releaseToInternalPacketPool(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket) {.impl: "raknetreliabilitylayer_releaseToInternalPacketPool".} =
  self.internalPacketPool.release(internalPacket, rlFile, 0xe7a'u32)

proc removeFromUnreliableLinkedList(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket) {.impl: "raknetreliabilitylayer_removeFromUnreliableLinkedList".} =
  let r = rlRel(internalPacket)
  if r < 6 and ((0x23'u32 shr (r and 31'u32)) and 1'u32) != 0:
    let prev = internalPacket.unreliablePrev
    prev.unreliableNext = internalPacket.unreliableNext
    let next = internalPacket.unreliableNext
    next.unreliablePrev = prev
    var head = self.unreliableLinkedListHead
    if head == internalPacket:
      self.unreliableLinkedListHead = next
      head = next
    if head == internalPacket:
      self.unreliableLinkedListHead = nil

proc addToUnreliableLinkedList(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket) {.impl: "raknetreliabilitylayer_addToUnreliableLinkedList".} =
  let r = rlRel(internalPacket)
  if r < 6 and ((0x23'u32 shr (r and 31'u32)) and 1'u32) != 0:
    let head = self.unreliableLinkedListHead
    if head.isNil:
      internalPacket.unreliableNext = internalPacket
      internalPacket.unreliablePrev = internalPacket
      self.unreliableLinkedListHead = internalPacket
      return
    internalPacket.unreliableNext = head
    let last = head.unreliablePrev
    internalPacket.unreliablePrev = last
    last.unreliableNext = internalPacket
    head.unreliablePrev = internalPacket

proc freeThreadSafeMemory(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_freeThreadSafeMemory".} =
  self.clearPacketsAndDatagrams()
  for i in 0'u32 ..< self.splitPacketChannelList.orderedList.listSize:
    let channel = self.splitPacketChannelList.orderedList.listArray[i]
    for j in 0'u32 ..< channel.splitPacketAllocationSize:
      let part = channel.splitPacketData[j]
      if not part.isNil:
        self.freeInternalPacketData(part, rlFile, 0x1e4'u32)
        self.releaseToInternalPacketPool(channel.splitPacketData[j])
    if channel.splitPacketAllocationSize != 0 and not channel.splitPacketData.isNil:
      rakDeleteArray(channel.splitPacketData)
    rakFreeEx(channel, nil, 0)
  clear(self.splitPacketChannelList.orderedList, false, rlFile, 0'u32)
  while size(self.outputQueue) > 0:
    let internalPacket = pop(self.outputQueue)
    self.freeInternalPacketData(internalPacket, rlFile, 0x1f6'u32)
    self.releaseToInternalPacketPool(internalPacket)

  if not self.outputQueue.queueArray.isNil:
    rakDeleteArray(self.outputQueue.queueArray)
  self.outputQueue.queueArray = cast[ptr UncheckedArray[ptr RakNetInternalPacket]](rakNewArray(32'u64 * uint64(sizeof(pointer))))
  self.outputQueue.allocationSize = 32
  self.outputQueue.head = 0
  self.outputQueue.tail = 0
  for i in 0 ..< 32:
    for j in 0'u32 ..< self.orderingHeaps[i].heap.listSize:
      let internalPacket = self.orderingHeaps[i].heap.listArray[j].data
      self.freeInternalPacketData(internalPacket, rlFile, 0x218'u32)
      self.releaseToInternalPacketPool(self.orderingHeaps[i].heap.listArray[j].data)
    clear(self.orderingHeaps[i].heap, true, rlFile, 0'u32)
  self.resendBuffer = default(array[512, ptr RakNetInternalPacket])
  self.statistics.messagesInResendBuffer = 0
  self.statistics.bytesInResendBuffer = 0
  if not self.resendLinkedListHead.isNil:
    var iter = self.resendLinkedListHead
    while true:
      if not iter.isNil and not iter.data.isNil:
        self.freeInternalPacketData(iter, rlFile, 0x22f'u32)
      let nextPacket = iter.resendNext
      let head = self.resendLinkedListHead
      self.releaseToInternalPacketPool(iter)
      iter = nextPacket
      if nextPacket == head:
        break
    self.resendLinkedListHead = nil
  self.unacknowledgedBytes = 0
  for j in 0'u32 ..< self.outgoingPacketBuffer.heap.listSize:
    let internalPacket = self.outgoingPacketBuffer.heap.listArray[j].data
    if not internalPacket.isNil and not internalPacket.data.isNil:
      self.freeInternalPacketData(internalPacket, rlFile, 0x242'u32)
    self.releaseToInternalPacketPool(self.outgoingPacketBuffer.heap.listArray[j].data)
  clear(self.outgoingPacketBuffer.heap, true, rlFile, 0'u32)
  clear(self.unreliableWithAckReceiptHistory, false, rlFile, 0'u32)
  clear(self.packetsToSendThisUpdate, false, rlFile, 0'u32)
  rlListPreallocate(self.packetsToSendThisUpdate, 512)
  clear(self.packetsToDeallocThisUpdate, false, rlFile, 0'u32)
  rlListPreallocate(self.packetsToDeallocThisUpdate, 512)
  clear(self.packetsToSendThisUpdateDatagramBoundaries, false, rlFile, 0'u32)
  rlListPreallocate(self.packetsToSendThisUpdateDatagramBoundaries, 128)
  clear(self.datagramSizesInBytes, false, rlFile, 0'u32)
  rlListPreallocate(self.datagramSizesInBytes, 128)
  clear(self.internalPacketPool, rlFile, 0x259'u32)
  clear(self.refCountedDataPool, rlFile, 0x25b'u32)
  while size(self.datagramHistory) != 0:
    self.removeFromDatagramHistory(self.datagramHistoryPopCount)
    discard pop(self.datagramHistory)
    self.datagramHistoryPopCount = rlInc24(self.datagramHistoryPopCount)
  clear(self.datagramHistoryMessagePool, rlFile, 0x270'u32)
  self.datagramHistoryPopCount = RakNetUint24_t(val: 0)
  clear(self.acknowlegements.ranges.orderedList, true, rlFile, 0'u32)
  clear(self.naks.ranges.orderedList, true, rlFile, 0'u32)
  self.unreliableLinkedListHead = nil

proc clearPacketsAndDatagrams(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_clearPacketsAndDatagrams".} =
  var i = 0'u32
  while i < self.packetsToDeallocThisUpdate.listSize:
    if self.packetsToDeallocThisUpdate.listArray[i]:
      self.removeFromUnreliableLinkedList(self.packetsToSendThisUpdate.listArray[i])
      self.freeInternalPacketData(self.packetsToSendThisUpdate.listArray[i], rlFile, 0xdd6'u32)
      self.releaseToInternalPacketPool(self.packetsToSendThisUpdate.listArray[i])
    i += 1
  clear(self.packetsToDeallocThisUpdate, true, rlFile, 0'u32)

proc removeFromDatagramHistory(self: var RakNetReliabilityLayer, index: RakNetUint24_t) {.impl: "raknetreliabilitylayer_removeFromDatagramHistory".} =
  let offset = (index.val - self.datagramHistoryPopCount.val) and 0xffffff'u32
  var node = self.datagramHistory[offset].head
  while not node.isNil:
    let next = node.next
    self.datagramHistoryMessagePool.release(node, rlFile, 0xedd'u32)
    node = next
  rlQAt(self.datagramHistory, offset)[].head = nil

proc allocateFromInternalPacketPool(self: var RakNetReliabilityLayer): ptr RakNetInternalPacket {.impl: "raknetreliabilitylayer_allocateFromInternalPacketPool".} =
  let internalPacket = self.internalPacketPool.allocate(rlFile, 0xe6b'u32)
  internalPacket.reliableMessageNumber = RakNetUint24_t(val: 0xffffff'u32)
  internalPacket.messageNumberAssigned = false
  internalPacket.nextActionTime = 0
  internalPacket.splitPacketCount = 0
  internalPacket.splitPacketIndex = 0
  internalPacket.splitPacketId = 0
  internalPacket.data = nil
  internalPacket.allocationScheme = 0
  internalPacket.timesSent = 0
  internalPacket

proc allocInternalPacketData(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, numBytes: uint32, allowStack: bool, file: cstring, line: uint32) {.impl: "raknetreliabilitylayer_allocInternalPacketData".} =
  if numBytes < 0x81 and allowStack:
    internalPacket.allocationScheme = 2
    internalPacket.data = cast[ptr UncheckedArray[uint8]](addr internalPacket.stackData[0])
  else:
    internalPacket.allocationScheme = 0
    internalPacket.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(numBytes, file, line))

proc getMessageNumberNodeByDatagramIndex(self: var RakNetReliabilityLayer, index: RakNetUint24_t, timeSent: ptr uint64): ptr RakNetReliabilityLayerMessageNumberNode {.impl: "raknetreliabilitylayer_getMessageNumberNodeByDatagramIndex".} =
  if self.datagramHistory.head != self.datagramHistory.tail:
    if not RakNetCCRakNetSlidingWindow.lessThan(index, self.datagramHistoryPopCount):
      let offset = (index.val - self.datagramHistoryPopCount.val) and 0xffffff'u32
      if offset < size(self.datagramHistory):
        let entry = rlQAt(self.datagramHistory, offset)
        timeSent[] = entry[].timeSent
        return entry[].head
  nil

proc sendAcknowledgementPacket(self: var RakNetReliabilityLayer, messageNumber: RakNetUint24_t, time: uint64) {.impl: "raknetreliabilitylayer_sendAcknowledgementPacket".} =
  self.nextAckTimeToSend = time
  self.acknowlegements.insert(messageNumber)

proc removePacketFromResendListAndDeleteOlderReliableSequenced(self: var RakNetReliabilityLayer, messageNumber: RakNetUint24_t, time: uint64, messageHandlerList: var DataStructuresList[RakNetPluginInterface2], systemAddress: RakSystemAddress): uint32 {.impl: "raknetreliabilitylayer_removePacketFromResendListAndDeleteOlderReliableSequenced".} =
  for i in 0'u32 ..< messageHandlerList.listSize:
    messageHandlerList.listArray[i].onAck(messageNumber.val, systemAddress, uint32(time div 1000'u64))
  let slot = messageNumber.val and 0x1ff'u32
  let internalPacket = self.resendBuffer[slot]
  if internalPacket.isNil:
    return 0xffffffff'u32
  if internalPacket.reliableMessageNumber.val != messageNumber.val:
    return 0xffffffff'u32
  self.resendBuffer[slot] = nil
  self.statistics.messagesInResendBuffer = self.statistics.messagesInResendBuffer - 1
  self.statistics.bytesInResendBuffer = self.statistics.bytesInResendBuffer - uint64((internalPacket.dataBitLength + 7'u32) shr 3)
  self.totalUserDataBytesAcked = float64((internalPacket.headerLength + 7'u32 + internalPacket.dataBitLength) shr 3) + self.totalUserDataBytesAcked
  var r = cast[int32](rlRel(internalPacket))
  if r > 5 and (internalPacket.splitPacketCount == 0 or internalPacket.splitPacketIndex + 1'u32 == internalPacket.splitPacketCount):
    let ackReceipt = self.allocateFromInternalPacketPool()
    ackReceipt.allocationScheme = 0
    ackReceipt.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(5, rlFile, 0x9c2'u32))
    ackReceipt.dataBitLength = 0x28
    ackReceipt.data[0] = 0x0e'u8
    copyMem(addr ackReceipt.data[1], addr internalPacket.sendReceiptSerial, 4)
    self.outputQueue.push(ackReceipt, rlFile, 0x9c6'u32)
    r = cast[int32](rlRel(internalPacket))

  let previous = internalPacket.resendPrev
  previous.resendNext = internalPacket.resendNext
  let following = internalPacket.resendNext
  following.resendPrev = previous
  var head = self.resendLinkedListHead
  if head == internalPacket:
    self.resendLinkedListHead = following
    head = following
  if head == internalPacket:
    self.resendLinkedListHead = nil
  let rr = cast[uint32](r) - 2'u32
  if rr < 6 and ((0x37'u32 shr (rr and 31'u32)) and 1'u32) != 0:
    self.unacknowledgedBytes = self.unacknowledgedBytes - ((internalPacket.headerLength + 7'u32 + internalPacket.dataBitLength) shr 3)
  self.freeInternalPacketData(internalPacket, rlFile, 0x9d6'u32)
  self.releaseToInternalPacketPool(internalPacket)
  0

proc createInternalPacketFromBitStream(self: var RakNetReliabilityLayer, bitStream: ptr RakBitStream, time: uint64): ptr RakNetInternalPacket {.impl: "raknetreliabilitylayer_createInternalPacketFromBitStream".} =
  if bitStream.numberOfBitsUsed - bitStream.readOffset < 0x20'u32:
    return nil
  let internalPacket = self.allocateFromInternalPacketPool()
  if internalPacket.isNil:
    return nil
  internalPacket.creationTime = time
  bitStream.readOffset = rlAlign(bitStream.readOffset)
  var tempChar = 0'u8
  discard bitStream[].readBits(addr tempChar, 3, true)
  internalPacket.reliability = PacketReliability(int32(tempChar))
  var readOffset = bitStream.readOffset
  var next = readOffset + 1'u32
  var hasSplitPacket = false
  var readSuccess = next <= bitStream.numberOfBitsUsed
  if readSuccess:
    hasSplitPacket = (uint32(bitStream.data[readOffset shr 3]) and (0x80'u32 shr (readOffset and 7'u32))) != 0
    bitStream.readOffset = next
  else:
    next = readOffset
  bitStream.readOffset = rlAlign(next)
  var length = 0'u16
  discard bitStream[].readAlignedVar16(cast[ptr char](addr length))
  internalPacket.dataBitLength = uint32(length)
  var r = rlRel(internalPacket)
  if r - 2'u32 < 3'u32:
    discard rlReadU24(bitStream, internalPacket.reliableMessageNumber)
    r = rlRel(internalPacket)
  else:
    internalPacket.reliableMessageNumber = RakNetUint24_t(val: 0xffffff'u32)
  bitStream.readOffset = rlAlign(bitStream.readOffset)
  if r == 4 or r == 1:
    discard rlReadU24(bitStream, internalPacket.sequencingIndex)
    r = rlRel(internalPacket)
  if r < 8 and ((0x9a'u32 shr (r and 31'u32)) and 1'u32) != 0:
    discard rlReadU24(bitStream, internalPacket.orderingIndex)
    readSuccess = bitStream[].readAlignedVar8(cast[ptr char](addr internalPacket.orderingChannel))
  else:
    internalPacket.orderingChannel = 0
  if hasSplitPacket:
    discard bitStream[].readAlignedVar32(cast[ptr char](addr internalPacket.splitPacketCount))
    discard bitStream[].readAlignedVar16(cast[ptr char](addr internalPacket.splitPacketId))
    readSuccess = bitStream[].readAlignedVar32(cast[ptr char](addr internalPacket.splitPacketIndex))
  else:
    internalPacket.splitPacketCount = 0
  if readSuccess and internalPacket.dataBitLength != 0 and cast[int32](rlRel(internalPacket)) < 8 and internalPacket.orderingChannel < 0x20 and
      (not hasSplitPacket or internalPacket.splitPacketIndex < internalPacket.splitPacketCount):
    internalPacket.allocationScheme = 0
    let bytes = (internalPacket.dataBitLength + 7'u32) shr 3
    internalPacket.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(bytes, rlFile, 0xadc'u32))
    if internalPacket.data.isNil:
      (RakNet.notifyOutOfMemory)(rlFile, 0xae2'i32)
    else:
      internalPacket.data[bytes - 1] = 0
      if bool(bitStream[].readAlignedBytes(cast[ptr uint8](internalPacket.data), bytes)):
        return internalPacket
      self.freeInternalPacketData(internalPacket, rlFile, 0xaf2'u32)
  self.releaseToInternalPacketPool(internalPacket)
  nil

proc insertIntoSplitPacketList(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, time: uint64): uint32 {.impl: "raknetreliabilitylayer_insertIntoSplitPacketList".} =
  var exists = false
  var index = rlChannelIndex(self, internalPacket.splitPacketId, exists)
  if not exists:
    let channel = cast[ptr RakNetSplitPacketChannel](rakMallocEx(uint32(sizeof(RakNetSplitPacketChannel)), nil, 0))
    channel.splitPacketData = nil
    channel.splitPacketAllocationSize = 0
    channel.splitPacketAddedCount = 0
    channel.firstPacket = nil

    var found = false
    let position = rlChannelIndex(self, internalPacket.splitPacketId, found)
    if self.splitPacketChannelList.orderedList.listSize == 0 or position >= self.splitPacketChannelList.orderedList.listSize:
      insert(self.splitPacketChannelList.orderedList, channel, rlFile, 0'u32)
      index = self.splitPacketChannelList.orderedList.listSize - 1
    else:
      insert(self.splitPacketChannelList.orderedList, channel, position, rlFile, 0'u32)
      index = position

    channel.splitPacketAllocationSize = internalPacket.splitPacketCount
    if internalPacket.splitPacketCount != 0:
      channel.splitPacketData = cast[ptr UncheckedArray[ptr RakNetInternalPacket]](rakNewArray(uint64(internalPacket.splitPacketCount) * uint64(sizeof(pointer))))
    channel.splitPacketId = internalPacket.splitPacketId
    for i in 0'u32 ..< internalPacket.splitPacketCount:
      channel.splitPacketData[i] = nil
  let channel = self.splitPacketChannelList.orderedList.listArray[index]
  let partIndex = internalPacket.splitPacketIndex
  if channel.splitPacketData[partIndex].isNil:
    channel.splitPacketData[partIndex] = internalPacket
    channel.splitPacketAddedCount = channel.splitPacketAddedCount + 1
    let current = self.splitPacketChannelList.orderedList.listArray[index]
    current.lastUpdateTime = time
    if partIndex == 0:
      current.firstPacket = internalPacket
    if self.splitMessageProgressInterval == 0:
      return 0
    let progress = self.splitPacketChannelList.orderedList.listArray[index]
    if progress.firstPacket.isNil:
      return 0
    let added = progress.splitPacketAddedCount
    if added == progress.firstPacket.splitPacketCount:
      return added
    if added mod uint32(self.splitMessageProgressInterval) == 0:
      let report = self.allocateFromInternalPacketPool()
      let first = self.splitPacketChannelList.orderedList.listArray[index].firstPacket
      let firstBytes = (first.dataBitLength + 7'u32) shr 3
      report.allocationScheme = 0
      report.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(firstBytes + 13'u32, rlFile, 0xc65'u32))
      report.dataBitLength = firstBytes * 8'u32 + 0x68'u32
      report.data[0] = 0x1e'u8
      copyMem(addr report.data[1], addr self.splitPacketChannelList.orderedList.listArray[index].splitPacketAddedCount, 4)
      copyMem(addr report.data[5], addr internalPacket.splitPacketCount, 4)
      var firstLength = (self.splitPacketChannelList.orderedList.listArray[index].firstPacket.dataBitLength + 7'u32) shr 3
      copyMem(addr report.data[9], addr firstLength, 4)
      copyMem(addr report.data[13], self.splitPacketChannelList.orderedList.listArray[index].firstPacket.data, firstLength)
      var queued = report
      self.outputQueue.push(queued, rlFile, 0xc71'u32)
      return 0
    return added div uint32(self.splitMessageProgressInterval)

  self.freeInternalPacketData(internalPacket, rlFile, 0xc4e'u32)
  self.releaseToInternalPacketPool(internalPacket)
  0

proc buildPacketFromSplitPacketList(self: var RakNetReliabilityLayer, splitPacketId: uint16, time: uint64, s: RakNetRakNetSocket2, systemAddress: var RakSystemAddress, rnr: ptr RakNetRakNetRandom, updateBitStream: var RakBitStream): ptr RakNetInternalPacket {.impl: "raknetreliabilitylayer_buildPacketFromSplitPacketList".} =
  var exists = false
  let index = rlChannelIndex(self, splitPacketId, exists)
  let channel = self.splitPacketChannelList.orderedList.listArray[index]
  var built: ptr RakNetInternalPacket = nil
  if channel.splitPacketAllocationSize == channel.splitPacketAddedCount:
    self.sendACKs(s, systemAddress, time, rnr, updateBitStream)
    built = self.buildPacketFromSplitPacketList(channel, time)
    let size = self.splitPacketChannelList.orderedList.listSize
    if index < size:
      var i = index + 1
      while i < size:
        self.splitPacketChannelList.orderedList.listArray[i - 1] = self.splitPacketChannelList.orderedList.listArray[i]
        i += 1
      self.splitPacketChannelList.orderedList.listSize = size - 1
  built

proc isOlderOrderedPacket(self: var RakNetReliabilityLayer, newPacketOrderingIndex: RakNetUint24_t, waitingForPacketOrderingIndex: RakNetUint24_t): int32 {.impl: "raknetreliabilitylayer_isOlderOrderedPacket".} =
  var waiting = waitingForPacketOrderingIndex.val
  let incoming = newPacketOrderingIndex.val
  if waiting < 0x800000'u32:
    if incoming < waiting:
      return 1
    waiting = waiting + 0x800000'u32
  else:
    if waiting <= incoming:
      return 0
    waiting = waiting + 0x800002'u32
  if incoming < (waiting and 0xffffff'u32):
    return 0
  1

proc receive(self: var RakNetReliabilityLayer, data: ptr ptr uint8): int32 {.impl: "raknetreliabilitylayer_receive".} =
  if size(self.outputQueue) == 0:
    return 0
  let internalPacket = pop(self.outputQueue)
  data[] = cast[ptr uint8](internalPacket.data)
  let bits = internalPacket.dataBitLength
  self.internalPacketPool.release(internalPacket, rlFile, 0xe7a'u32)
  cast[int32](bits)

proc send(self: var RakNetReliabilityLayer, data: ptr char, numberOfBitsToSend: uint32, priority: PacketPriority, reliability: PacketReliability, orderingChannel: uint8, makeDataCopy: bool, mtuSize: int32, currentTime: uint64, receipt: uint32): int32 {.impl: "raknetreliabilitylayer_send".} =
  var rel = 2'u32
  if cast[uint32](int32(reliability)) < 8:
    rel = cast[uint32](int32(reliability))
  var prio = 1'u32
  if cast[uint32](int32(priority)) < 5:
    prio = cast[uint32](int32(priority))
  var channel = 0'u32
  if orderingChannel < 0x20:
    channel = uint32(orderingChannel)
  if numberOfBitsToSend == 0:
    return 0
  let internalPacket = self.internalPacketPool.allocate(rlFile, 0xe6b'u32)
  internalPacket.reliableMessageNumber = RakNetUint24_t(val: 0xffffff'u32)
  internalPacket.messageNumberAssigned = false
  internalPacket.nextActionTime = 0
  internalPacket.splitPacketCount = 0
  internalPacket.splitPacketIndex = 0
  internalPacket.splitPacketId = 0
  internalPacket.allocationScheme = 0
  internalPacket.data = nil
  internalPacket.timesSent = 0
  if internalPacket.isNil:
    (RakNet.notifyOutOfMemory)(rlFile, 0x62c'i32)
    return 0
  let bytes = (numberOfBitsToSend + 7'u32) shr 3
  rlBpsPush1(self.bpsMetrics[0], currentTime, uint64(bytes))
  internalPacket.creationTime = currentTime
  if not makeDataCopy:
    internalPacket.allocationScheme = 0
    internalPacket.data = cast[ptr UncheckedArray[uint8]](data)
  else:
    if numberOfBitsToSend + 7'u32 < 0x408'u32:
      internalPacket.allocationScheme = 2
      internalPacket.data = cast[ptr UncheckedArray[uint8]](addr internalPacket.stackData[0])
    else:
      internalPacket.allocationScheme = 0
      internalPacket.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(bytes, rlFile, 0x636'u32))
    copyMem(internalPacket.data, data, bytes)
  internalPacket.dataBitLength = numberOfBitsToSend
  let order = self.internalOrderIndex.val
  self.internalOrderIndex = RakNetUint24_t(val: (order + 1'u32) and 0xffffff'u32)
  internalPacket.messageInternalOrder = RakNetUint24_t(val: order and 0xffffff'u32)
  internalPacket.priority = PacketPriority(cast[int32](prio))
  internalPacket.reliability = PacketReliability(cast[int32](rel))
  internalPacket.sendReceiptSerial = receipt
  let mtu = uint32(self.congestionManager.getMTU())
  let split = mtu - 0x20'u32 < bytes
  if split:
    let current = int32(internalPacket.reliability)
    if current == 5:
      internalPacket.reliability = PacketReliability(6'i32)
    elif current == 1:
      internalPacket.reliability = PacketReliability(4'i32)
    elif current == 0:
      internalPacket.reliability = PacketReliability(2'i32)
  case int32(internalPacket.reliability)
  of 1, 4:
    internalPacket.orderingChannel = uint8(channel)
    internalPacket.orderingIndex = self.orderedWriteIndex[channel]
    let sequenced = self.sequencedWriteIndex[channel].val
    self.sequencedWriteIndex[channel] = RakNetUint24_t(val: (sequenced + 1'u32) and 0xffffff'u32)
    internalPacket.sequencingIndex = RakNetUint24_t(val: sequenced and 0xffffff'u32)
  of 3, 7:
    internalPacket.orderingChannel = uint8(channel)
    let ordered = self.orderedWriteIndex[channel].val
    self.orderedWriteIndex[channel] = RakNetUint24_t(val: (ordered + 1'u32) and 0xffffff'u32)
    internalPacket.orderingIndex = RakNetUint24_t(val: ordered and 0xffffff'u32)
    self.sequencedWriteIndex[channel] = RakNetUint24_t(val: 0)
  else:
    discard
  if split:
    self.splitPacket(internalPacket)
  else:
    self.addToUnreliableLinkedList(internalPacket)
    var weight = self.getNextWeight(cast[int32](rlPrio(internalPacket)))
    var queued = internalPacket
    self.outgoingPacketBuffer.push(weight, queued, rlFile, 0x692'u32)
    let priorityIndex = cast[int32](rlPrio(internalPacket))
    self.statistics.messageInSendBuffer[priorityIndex] = self.statistics.messageInSendBuffer[priorityIndex] + 1
    self.statistics.bytesInSendBuffer[priorityIndex] = float64((internalPacket.dataBitLength + 7'u32) shr 3) + self.statistics.bytesInSendBuffer[priorityIndex]
  1

proc allocInternalPacketData(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, externallyAllocatedPtr: ptr uint8) {.impl: "raknetreliabilitylayer_allocInternalPacketDataV2".} =
  internalPacket.allocationScheme = 0
  internalPacket.data = cast[ptr UncheckedArray[uint8]](externallyAllocatedPtr)

proc getMaxDatagramSizeExcludingMessageHeaderBytes(self: var RakNetReliabilityLayer): int32 {.impl: "raknetreliabilitylayer_getMaxDatagramSizeExcludingMessageHeaderBytes".} =
  self.congestionManager.getMTU() - 9

proc getMaxMessageHeaderLengthBits(self: var RakNetReliabilityLayer): int32 {.impl: "raknetreliabilitylayer_getMaxMessageHeaderLengthBits".} =
  0xb8

proc splitPacket(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket) {.impl: "raknetreliabilitylayer_splitPacket".} =
  internalPacket.splitPacketCount = 1
  let r = rlRel(internalPacket)
  var headerBits = 0x18'u32
  if r - 2'u32 < 6'u32:
    headerBits = rlHeaderBits[r - 2'u32]
  if r == 4 or r == 1:
    headerBits = headerBits + 0x18'u32
  if r < 8 and ((0x9a'u32 shr (r and 31'u32)) and 1'u32) != 0:
    headerBits = headerBits + 0x20'u32
  let dataBytes = (internalPacket.dataBitLength + 7'u32) shr 3
  let mtu = self.congestionManager.getMTU()
  let blockBytes = cast[uint32](mtu - 0x20'i32)
  let count = (dataBytes - 1'u32) div blockBytes + 1'u32
  internalPacket.splitPacketCount = count
  let headerLength = (headerBits + 0x57'u32) shr 3
  var local = newSeq[ptr RakNetInternalPacket](count)
  var parts = cast[ptr UncheckedArray[ptr RakNetInternalPacket]](addr local[0])
  if count * 4'u32 >= 0x100000'u32:
    parts = cast[ptr UncheckedArray[ptr RakNetInternalPacket]](rakMallocEx(count * 4'u32, rlFile, 0xb92'u32))
  for i in 0'u32 ..< count:
    let part = self.allocateFromInternalPacketPool()
    parts[i] = part
    part[] = internalPacket[]
    part.messageNumberAssigned = false
    if i != 0:
      let order = self.internalOrderIndex.val
      self.internalOrderIndex = RakNetUint24_t(val: (order + 1'u32) and 0xffffff'u32)
      internalPacket.messageInternalOrder = RakNetUint24_t(val: order and 0xffffff'u32)
  var refCounter: ptr RakNetInternalPacketRefCountedData = nil
  var partIndex = 0'u32
  var offsetBits = 0'u32
  while partIndex < count:
    let part = parts[partIndex]
    let shared = internalPacket.data
    part.allocationScheme = 1
    part.data = cast[ptr UncheckedArray[uint8]](addr shared[partIndex * blockBytes])
    if refCounter.isNil:
      refCounter = self.refCountedDataPool.allocate(rlFile, 0xf12'u32)
      refCounter.refCount = 1
      refCounter.sharedDataBlock = shared
    else:
      refCounter.refCount = refCounter.refCount + 1
    part.refCountedData = refCounter
    let remaining = dataBytes - partIndex * blockBytes
    let toSend = if remaining > blockBytes: blockBytes else: remaining
    if toSend == blockBytes:
      part.dataBitLength = blockBytes * 8'u32
    else:
      part.dataBitLength = internalPacket.dataBitLength - offsetBits
    part.splitPacketIndex = partIndex
    part.splitPacketId = self.splitPacketId
    part.splitPacketCount = internalPacket.splitPacketCount
    offsetBits = offsetBits + blockBytes * 8'u32
    partIndex += 1
  self.splitPacketId = self.splitPacketId + 1
  self.outgoingPacketBuffer.optimizeNextSeriesPush = false
  for i in 0'u32 ..< count:
    let part = parts[i]
    part.headerLength = headerLength
    self.addToUnreliableLinkedList(part)
    var weight = self.getNextWeight(cast[int32](rlPrio(part)))
    var queued = part
    self.outgoingPacketBuffer.pushSeries(weight, queued, rlFile, 0xbd1'u32)
    let priorityIndex = cast[int32](rlPrio(parts[i]))
    self.statistics.messageInSendBuffer[priorityIndex] = self.statistics.messageInSendBuffer[priorityIndex] + 1
    self.statistics.bytesInSendBuffer[priorityIndex] = float64((parts[i].dataBitLength + 7'u32) shr 3) + self.statistics.bytesInSendBuffer[priorityIndex]
  self.releaseToInternalPacketPool(internalPacket)
  if count * 4'u32 >= 0x100000'u32:
    rakFreeEx(parts, rlFile, 0xbdf'u32)

proc getNextWeight(self: var RakNetReliabilityLayer, priorityLevel: int32): uint64 {.impl: "raknetreliabilitylayer_getNextWeight".} =
  let level = uint32(priorityLevel)
  let next0 = self.outgoingPacketBufferNextWeights[priorityLevel]
  var next = next0
  if self.outgoingPacketBuffer.heap.listSize == 0:
    self.outgoingPacketBufferNextWeights = [0'u64, 3, 10, 27]
    return next0
  let top = self.outgoingPacketBuffer.heap.listArray[0]
  let peeked = rlPrio(top.data)
  let shifted = peeked shl (peeked and 31'u32)
  let minimum = top.weight - rlSext(shifted) + rlSext(peeked)
  if next < minimum:
    next = minimum + rlSext(level shl (level and 31'u32)) + rlSext(level)
  self.outgoingPacketBufferNextWeights[priorityLevel] = next + rlSext((level + 1'u32) shl (level and 31'u32)) + rlSext(level)
  next

proc update(self: var RakNetReliabilityLayer, s: RakNetRakNetSocket2, systemAddress: var RakSystemAddress, mtuSize: int32, time: uint64, bitsPerSecondLimit: uint32, messageHandlerList: var DataStructuresList[RakNetPluginInterface2], rnr: ptr RakNetRakNetRandom, updateBitStream: var RakBitStream) {.impl: "raknetreliabilitylayer_update".} =
  let timeMs = uint32(time div 1000'u64)
  if time <= self.lastUpdateTime:
    self.lastUpdateTime = time
    return
  var timeSinceLastTick = time - self.lastUpdateTime
  self.lastUpdateTime = time
  if timeSinceLastTick > 100000'u64:
    timeSinceLastTick = 100000'u64
  if self.unreliableTimeout > 0:
    if timeSinceLastTick >= self.timeToNextUnreliableCull:
      if not self.unreliableLinkedListHead.isNil:
        var cur = self.unreliableLinkedListHead
        let last = self.unreliableLinkedListHead.unreliablePrev
        while true:
          if time <= cur.creationTime + self.unreliableTimeout:
            break
          self.freeInternalPacketData(cur, rlFile, 0x6ea'u32)
          cur.data = nil
          let next = cur.unreliableNext
          self.removeFromUnreliableLinkedList(cur)
          if cur == last:
            break
          cur = next
      self.timeToNextUnreliableCull = self.unreliableTimeout shr 1
    else:
      self.timeToNextUnreliableCull = self.timeToNextUnreliableCull - timeSinceLastTick
  if self.statistics.messagesInResendBuffer != 0 and self.ackTimeout(uint64(timeMs)):
    self.deadConnection = true
    return
  if self.congestionManager.shouldSendACKs(time, timeSinceLastTick):
    self.sendACKs(s, systemAddress, time, rnr, updateBitStream)
  if self.naks.ranges.orderedList.listSize != 0:
    updateBitStream.reset()
    var nakHeader: DatagramHeaderFormat
    nakHeader.isNAK = true
    nakHeader.isACK = false
    nakHeader.isPacketPair = false
    nakHeader.Serialize(addr updateBitStream)
    discard self.naks.serialize(addr updateBitStream, uint32(self.congestionManager.getMTU() * 8 - 0x48), true)
    self.sendBitStream(s, systemAddress, addr updateBitStream, rnr, time)
  var header: DatagramHeaderFormat
  header.needsBAndAs = self.congestionManager.isInSlowStart()
  header.isContinuousSend = self.bandwidthExceededStatistic
  let hadResendQueue = not self.resendLinkedListHead.isNil
  self.bandwidthExceededStatistic = size(self.outgoingPacketBuffer.heap) != 0
  self.congestionManager.update(time, hadResendQueue or self.bandwidthExceededStatistic)
  self.statistics.bpsLimitByOutgoingBandwidthLimit = uint64((bitsPerSecondLimit + 7'u32) shr 3)
  self.statistics.bpsLimitByCongestionControl = uint64(self.congestionManager.getBytesPerSecondLimitByCongestionControl())
  if time > self.lastBpsClear + 100000'u64:
    for i in 0 ..< 7:
      self.bpsMetrics[i].clearExpired1(time)
    self.lastBpsClear = time
  if self.unreliableWithAckReceiptHistory.listSize > 0:
    var i = 0'u32
    while i < self.unreliableWithAckReceiptHistory.listSize:
      if time - self.unreliableWithAckReceiptHistory.listArray[i].nextActionTime < 0x7fffffffffffffff'u64:
        let ackReceipt = self.allocateFromInternalPacketPool()
        ackReceipt.allocationScheme = 0
        ackReceipt.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(5, rlFile, 0x753'u32))
        ackReceipt.dataBitLength = 0x28
        ackReceipt.data[0] = 0x0f'u8
        copyMem(addr ackReceipt.data[1], addr self.unreliableWithAckReceiptHistory.listArray[i].sendReceiptSerial, 4)
        self.outputQueue.push(ackReceipt, rlFile, 0x757'u32)
        removeAtIndex(self.unreliableWithAckReceiptHistory, i)
      else:
        i += 1
  if hadResendQueue or self.bandwidthExceededStatistic:
    header.isACK = false
    header.isNAK = false
    header.hasBAndAS = false
    self.resetPacketsAndDatagrams()
    let transmissionBandwidth = self.congestionManager.getTransmissionBandwidth(time, timeSinceLastTick, self.unacknowledgedBytes, header.isContinuousSend)
    let retransmissionBandwidth = self.congestionManager.getRetransmissionBandwidth(time, timeSinceLastTick, self.unacknowledgedBytes, header.isContinuousSend)
    if retransmissionBandwidth > 0 or transmissionBandwidth > 0:
      self.statistics.isLimitedByCongestionControl = false
      self.allDatagramSizesSoFar = 0
      while cast[int32]((self.allDatagramSizesSoFar + 7'u32) shr 3) < retransmissionBandwidth:
        var pushedAnything = false
        while not self.resendLinkedListHead.isNil:
          let internalPacket = self.resendLinkedListHead
          if time - internalPacket.nextActionTime < 0x7fffffffffffffff'u64:
            let nextPacketBitLength = internalPacket.headerLength + internalPacket.dataBitLength
            if self.datagramSizeSoFar + nextPacketBitLength > uint32(self.congestionManager.getMTU() * 8 - 0x48):
              self.pushDatagram()
              break
            self.popListHead(false)
            rlBpsPush1(self.bpsMetrics[2], time, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
            self.pushPacket(time, internalPacket, true)
            internalPacket.timesSent = internalPacket.timesSent + 1
            self.congestionManager.onResend(time, internalPacket.nextActionTime)
            internalPacket.retransmissionTime = self.congestionManager.getRTOForRetransmission(internalPacket.timesSent)
            internalPacket.nextActionTime = internalPacket.retransmissionTime + time
            pushedAnything = true
            for handler in 0'u32 ..< messageHandlerList.listSize:
              messageHandlerList.listArray[handler].onInternalPacket(internalPacket, self.packetsToSendThisUpdateDatagramBoundaries.listSize + uint32(self.congestionManager.getNextDatagramSequenceNumber().val), systemAddress, uint32(time div 1000'u64), 1)
            self.insertPacketIntoResendList(internalPacket, time, false, false)
          else:
            self.pushDatagram()
            break
        if not pushedAnything:
          break
    else:
      self.statistics.isLimitedByCongestionControl = true
    if cast[int32]((self.allDatagramSizesSoFar + 7'u32) shr 3) < transmissionBandwidth:
      self.allDatagramSizesSoFar = 0
      while not self.resendBufferOverflow() and
          (cast[int32]((self.allDatagramSizesSoFar + 7'u32) shr 3) < transmissionBandwidth or
          (self.countdownToNextPacketPair == 0 and self.datagramsToSendThisUpdateIsPair.listSize == 1)):
        var pushedAnything = false
        self.statistics.isLimitedByOutgoingBandwidthLimit = bitsPerSecondLimit != 0 and uint64((bitsPerSecondLimit + 7'u32) shr 3) < self.bpsMetrics[1].lastSec1
        while size(self.outgoingPacketBuffer.heap) != 0 and not self.statistics.isLimitedByOutgoingBandwidthLimit:
          let internalPacket = self.outgoingPacketBuffer.heap[0'u32].data
          if internalPacket.data.isNil:
            discard self.outgoingPacketBuffer.pop(0)
            let priorityIndex = cast[int32](rlPrio(internalPacket))
            self.statistics.messageInSendBuffer[priorityIndex] = self.statistics.messageInSendBuffer[priorityIndex] - 1
            self.statistics.bytesInSendBuffer[priorityIndex] = self.statistics.bytesInSendBuffer[priorityIndex] - float64((internalPacket.dataBitLength + 7'u32) shr 3)
            self.releaseToInternalPacketPool(internalPacket)
            continue
          internalPacket.headerLength = uint32(self.getMessageHeaderLengthBits(internalPacket))
          let nextPacketBitLength = internalPacket.headerLength + internalPacket.dataBitLength
          if self.datagramSizeSoFar + nextPacketBitLength > uint32(self.congestionManager.getMTU() * 8 - 0x48):
            break
          let r = cast[uint32](int32(internalPacket.reliability)) - 2'u32
          let isReliable = ((0x37'u32 shr (r and 31'u32)) and uint32(r < 6'u32)) != 0
          discard self.outgoingPacketBuffer.pop(0)
          let priorityIndex = cast[int32](rlPrio(internalPacket))
          self.statistics.messageInSendBuffer[priorityIndex] = self.statistics.messageInSendBuffer[priorityIndex] - 1
          self.statistics.bytesInSendBuffer[priorityIndex] = self.statistics.bytesInSendBuffer[priorityIndex] - float64((internalPacket.dataBitLength + 7'u32) shr 3)
          if isReliable:
            internalPacket.messageNumberAssigned = true
            internalPacket.reliableMessageNumber = self.sendReliableMessageNumberIndex
            internalPacket.retransmissionTime = self.congestionManager.getRTOForRetransmission(internalPacket.timesSent + 1'u8)
            internalPacket.nextActionTime = internalPacket.retransmissionTime + time
            self.resendBuffer[internalPacket.reliableMessageNumber.val and 0x1ff'u32] = internalPacket
            self.statistics.messagesInResendBuffer = self.statistics.messagesInResendBuffer + 1
            self.statistics.bytesInResendBuffer = self.statistics.bytesInResendBuffer + uint64((internalPacket.dataBitLength + 7'u32) shr 3)
            self.insertPacketIntoResendList(internalPacket, time, true, true)
            self.sendReliableMessageNumberIndex = rlInc24(self.sendReliableMessageNumberIndex)
          elif int32(internalPacket.reliability) == 5:
            var node: RakNetReliabilityLayerUnreliableWithAckReceiptNode
            node.datagramNumber = RakNetUint24_t(val: (uint32(self.congestionManager.getNextDatagramSequenceNumber().val) + self.packetsToSendThisUpdateDatagramBoundaries.listSize) and 0xffffff'u32)
            node.sendReceiptSerial = internalPacket.sendReceiptSerial
            node.nextActionTime = self.congestionManager.getRTOForRetransmission(internalPacket.timesSent + 1'u8) + time
            insert(self.unreliableWithAckReceiptHistory, node, rlFile, 0'u32)
          rlBpsPush1(self.bpsMetrics[1], time, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
          self.pushPacket(time, internalPacket, isReliable)
          internalPacket.timesSent = internalPacket.timesSent + 1
          for handler in 0'u32 ..< messageHandlerList.listSize:
            messageHandlerList.listArray[handler].onInternalPacket(internalPacket, self.packetsToSendThisUpdateDatagramBoundaries.listSize + uint32(self.congestionManager.getNextDatagramSequenceNumber().val), systemAddress, uint32(time div 1000'u64), 1)
          pushedAnything = true
          if self.resendBufferOverflow():
            break
        if self.datagramSizeSoFar == 0:
          break
        self.pushDatagram()
    for datagramIndex in 0'u32 ..< self.packetsToSendThisUpdateDatagramBoundaries.listSize:
      if datagramIndex > 0:
        header.isContinuousSend = true
      var messageNumberNode: ptr RakNetReliabilityLayerMessageNumberNode = nil
      header.datagramNumber = self.congestionManager.getAndIncrementNextDatagramSequenceNumber().val
      header.isPacketPair = self.datagramsToSendThisUpdateIsPair.listArray[datagramIndex]
      let isSecondOfPacketPair = header.isPacketPair and datagramIndex > 0 and self.datagramsToSendThisUpdateIsPair.listArray[datagramIndex - 1]
      var msgIndex = 0'u32
      var msgTerm = self.packetsToSendThisUpdateDatagramBoundaries.listArray[0]
      if datagramIndex != 0:
        msgIndex = self.packetsToSendThisUpdateDatagramBoundaries.listArray[datagramIndex - 1]
        msgTerm = self.packetsToSendThisUpdateDatagramBoundaries.listArray[datagramIndex]
      updateBitStream.reset()
      header.Serialize(addr updateBitStream)
      while msgIndex < msgTerm:
        let queued = self.packetsToSendThisUpdate.listArray[msgIndex]
        if rlRel(queued) > 1:
          if messageNumberNode.isNil:
            messageNumberNode = self.addFirstToDatagramHistory(RakNetUint24_t(val: header.datagramNumber), queued.reliableMessageNumber, time)
          else:
            messageNumberNode = self.addSubsequentToDatagramHistory(messageNumberNode, queued.reliableMessageNumber)
        discard self.writeToBitStreamFromInternalPacket(addr updateBitStream, self.packetsToSendThisUpdate.listArray[msgIndex], time)
        msgIndex += 1
      if isSecondOfPacketPair:
        updateBitStream.padWithZeroToByteLength(self.datagramSizesInBytes.listArray[datagramIndex - 1])
      if messageNumberNode.isNil:
        self.addFirstToDatagramHistory(RakNetUint24_t(val: header.datagramNumber), time)
      self.congestionManager.onSendBytes(time, 0x25)
      self.sendBitStream(s, systemAddress, addr updateBitStream, rnr, time)
      self.bandwidthExceededStatistic = size(self.outgoingPacketBuffer.heap) != 0
      self.timeOfLastContinualSend = if self.bandwidthExceededStatistic: time else: 0
    self.clearPacketsAndDatagrams()
    self.bandwidthExceededStatistic = size(self.outgoingPacketBuffer.heap) != 0
  else:
    discard

proc ackTimeout(self: var RakNetReliabilityLayer, curTime: uint64): bool {.impl: "raknetreliabilitylayer_ackTimeout".} =
  let last = uint64(self.timeLastDatagramArrived)
  (last - curTime) > 10000'u64 and (curTime - last) > uint64(self.timeoutTime)

proc sendACKs(self: var RakNetReliabilityLayer, s: RakNetRakNetSocket2, systemAddress: var RakSystemAddress, time: uint64, rnr: ptr RakNetRakNetRandom, updateBitStream: var RakBitStream) {.impl: "raknetreliabilitylayer_sendACKs".} =
  let mtu = self.congestionManager.getMTU()
  while self.acknowlegements.ranges.orderedList.listSize != 0:
    updateBitStream.reset()
    var header: DatagramHeaderFormat
    header.isACK = true
    header.isNAK = false
    header.isPacketPair = false
    if not self.remoteSystemNeedsBAndAS:
      header.hasBAndAS = false
    else:
      var hasBAndAS = false
      var b = 0.0
      var arrivalRate = 0.0
      self.congestionManager.onSendAckGetBAndAS(time, hasBAndAS, addr b, addr arrivalRate)
      header.arrivalRate = float32(arrivalRate)
      header.hasBAndAS = hasBAndAS
    updateBitStream.reset()
    header.Serialize(addr updateBitStream)
    discard self.acknowlegements.serialize(addr updateBitStream, uint32(mtu * 8 - 0x48), true)
    self.sendBitStream(s, systemAddress, addr updateBitStream, rnr, time)
    self.congestionManager.onSendAck(time, (updateBitStream.numberOfBitsUsed + 7'u32) shr 3)

proc getMaxDatagramSizeExcludingMessageHeaderBits(self: var RakNetReliabilityLayer): int32 {.impl: "raknetreliabilitylayer_getMaxDatagramSizeExcludingMessageHeaderBits".} =
  self.congestionManager.getMTU() * 8 - 0x48

proc sendBitStream(self: var RakNetReliabilityLayer, s: RakNetRakNetSocket2, systemAddress: var RakSystemAddress, bitStream: ptr RakBitStream, rnr: ptr RakNetRakNetRandom, currentTime: uint64) {.impl: "raknetreliabilitylayer_sendBitStream".} =
  let length = (bitStream.numberOfBitsUsed + 7'u32) shr 3
  rlBpsPush1(self.bpsMetrics[5], currentTime, uint64(length))
  var parameters = RakNetRNS2_SendParameters()
  parameters.data = cast[ptr char](bitStream.data)
  parameters.length = cast[int32](length)
  parameters.systemAddress = systemAddress
  discard s.send(addr parameters, rlFile, 0x929'u32)

proc isResendQueueEmpty(self: RakNetReliabilityLayer): bool {.impl: "raknetreliabilitylayer_isResendQueueEmpty".} =
  self.resendLinkedListHead.isNil

proc resetPacketsAndDatagrams(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_resetPacketsAndDatagrams".} =
  clear(self.packetsToSendThisUpdate, true, rlFile, 0'u32)
  clear(self.packetsToDeallocThisUpdate, true, rlFile, 0'u32)
  clear(self.packetsToSendThisUpdateDatagramBoundaries, true, rlFile, 0'u32)
  clear(self.datagramsToSendThisUpdateIsPair, true, rlFile, 0'u32)
  clear(self.datagramSizesInBytes, true, rlFile, 0'u32)
  self.datagramSizeSoFar = 0

proc pushDatagram(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_pushDatagram".} =
  if self.datagramSizeSoFar == 0:
    return
  insert(self.packetsToSendThisUpdateDatagramBoundaries, self.packetsToSendThisUpdate.listSize, rlFile, 0'u32)
  insert(self.datagramsToSendThisUpdateIsPair, false, rlFile, 0'u32)
  insert(self.datagramSizesInBytes, (self.datagramSizeSoFar + 7'u32) shr 3, rlFile, 0'u32)
  self.datagramSizeSoFar = 0

proc popListHead(self: var RakNetReliabilityLayer, modifyUnacknowledgedBytes: bool) {.impl: "raknetreliabilitylayer_popListHead".} =
  let head = self.resendLinkedListHead
  let previous = head.resendPrev
  previous.resendNext = head.resendNext
  let following = head.resendNext
  following.resendPrev = previous
  self.resendLinkedListHead = following
  if following == head:
    self.resendLinkedListHead = nil
  if modifyUnacknowledgedBytes:
    self.unacknowledgedBytes = self.unacknowledgedBytes - ((head.headerLength + 7'u32 + head.dataBitLength) shr 3)

proc pushPacket(self: var RakNetReliabilityLayer, time: uint64, internalPacket: ptr RakNetInternalPacket, isReliable: bool) {.impl: "raknetreliabilitylayer_pushPacket".} =
  let bits = (internalPacket.headerLength + 7'u32 + ((internalPacket.dataBitLength + 7'u32) and 0xfffffff8'u32)) and 0xfffffff8'u32
  self.datagramSizeSoFar = self.datagramSizeSoFar + bits
  self.allDatagramSizesSoFar = self.allDatagramSizesSoFar + bits
  insert(self.packetsToSendThisUpdate, internalPacket, rlFile, 0'u32)
  insert(self.packetsToDeallocThisUpdate, not isReliable, rlFile, 0'u32)
  self.congestionManager.onSendBytes(time, uint32(bits shr 3))

proc insertPacketIntoResendList(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, time: uint64, firstResend: bool, modifyUnacknowledgedBytes: bool) {.impl: "raknetreliabilitylayer_insertPacketIntoResendList".} =
  if modifyUnacknowledgedBytes:
    self.unacknowledgedBytes = self.unacknowledgedBytes + ((internalPacket.headerLength + 7'u32 + internalPacket.dataBitLength) shr 3)
  let head = self.resendLinkedListHead
  if head.isNil:
    internalPacket.resendNext = internalPacket
    internalPacket.resendPrev = internalPacket
    self.resendLinkedListHead = internalPacket
    return
  internalPacket.resendNext = head
  let last = head.resendPrev
  internalPacket.resendPrev = last
  last.resendNext = internalPacket
  head.resendPrev = internalPacket

proc resendBufferOverflow(self: RakNetReliabilityLayer): bool {.impl: "raknetreliabilitylayer_resendBufferOverflow".} =
  not self.resendBuffer[self.sendReliableMessageNumberIndex.val and 0x1ff'u32].isNil

proc getMessageHeaderLengthBits(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket): int32 {.impl: "raknetreliabilitylayer_getMessageHeaderLengthBits".} =
  let r = rlRel(internalPacket)
  var bits = 0x18'u32
  if r - 2'u32 < 6'u32:
    bits = rlHeaderBits[r - 2'u32]
  if r == 4 or r == 1:
    bits = bits + 0x18'u32
  if r < 8 and ((0x9a'u32 shr (r and 31'u32)) and 1'u32) != 0:
    bits = bits + 0x20'u32
  if internalPacket.splitPacketCount != 0:
    bits = bits + 0x50'u32
  cast[int32](bits)

proc addFirstToDatagramHistory(self: var RakNetReliabilityLayer, datagramNumber: RakNetUint24_t, messageNumber: RakNetUint24_t, timeSent: uint64): ptr RakNetReliabilityLayerMessageNumberNode {.impl: "raknetreliabilitylayer_addFirstToDatagramHistory".} =
  if size(self.datagramHistory) > 0x200'u32:
    self.removeFromDatagramHistory(self.datagramHistoryPopCount)
    discard pop(self.datagramHistory)
    self.datagramHistoryPopCount = rlInc24(self.datagramHistoryPopCount)
  let node = self.datagramHistoryMessagePool.allocate(rlFile, 0xefc'u32)
  node.next = nil
  node.messageNumber = messageNumber
  var entry = RakNetReliabilityLayerDatagramHistoryNode(head: node, timeSent: timeSent)
  self.datagramHistory.push(entry, rlFile, 0xeff'u32)
  node

proc addSubsequentToDatagramHistory(self: var RakNetReliabilityLayer, messageNumberNode: ptr RakNetReliabilityLayerMessageNumberNode, messageNumber: RakNetUint24_t): ptr RakNetReliabilityLayerMessageNumberNode {.impl: "raknetreliabilitylayer_addSubsequentToDatagramHistory".} =
  let node = self.datagramHistoryMessagePool.allocate(rlFile, 0xf06'u32)
  messageNumberNode.next = node
  node.messageNumber = messageNumber
  node.next = nil
  messageNumberNode.next

proc addFirstToDatagramHistory(self: var RakNetReliabilityLayer, datagramNumber: RakNetUint24_t, timeSent: uint64) {.impl: "raknetreliabilitylayer_addFirstToDatagramHistoryV2".} =
  if size(self.datagramHistory) > 0x200'u32:
    self.removeFromDatagramHistory(self.datagramHistoryPopCount)
    discard pop(self.datagramHistory)
    self.datagramHistoryPopCount = rlInc24(self.datagramHistoryPopCount)
  var entry = RakNetReliabilityLayerDatagramHistoryNode(head: nil, timeSent: timeSent)
  self.datagramHistory.push(entry, rlFile, 0xeed'u32)

proc writeToBitStreamFromInternalPacket(self: var RakNetReliabilityLayer, bitStream: ptr RakBitStream, internalPacket: ptr RakNetInternalPacket, curTime: uint64): int32 {.impl: "raknetreliabilitylayer_writeToBitStreamFromInternalPacket".} =
  let start = bitStream.numberOfBitsUsed
  bitStream.numberOfBitsUsed = rlAlign(start)
  let r = int32(internalPacket.reliability)
  var tempChar = 0'u8
  if r == 7:
    tempChar = 3
  elif r == 6:
    tempChar = 2
  elif r == 5:
    tempChar = 0
  else:
    tempChar = uint8(r)
  bitStream[].writeBits(addr tempChar, 3, true)
  if internalPacket.splitPacketCount == 0:
    bitStream[].write0()
  else:
    bitStream[].write1()
  bitStream.numberOfBitsUsed = rlAlign(bitStream.numberOfBitsUsed)
  var length = uint16(internalPacket.dataBitLength and 0xffff'u32)
  bitStream[].writeAlignedVar16(cast[cstring](addr length))
  var rel = cast[uint32](r)
  if rel < 8 and ((0xdc'u32 shr (rel and 31'u32)) and 1'u32) != 0:
    rlWriteU24(bitStream, internalPacket.reliableMessageNumber)
    rel = cast[uint32](int32(internalPacket.reliability))
  bitStream.numberOfBitsUsed = rlAlign(bitStream.numberOfBitsUsed)
  if rel == 4 or rel == 1:
    rlWriteU24(bitStream, internalPacket.sequencingIndex)
    rel = cast[uint32](int32(internalPacket.reliability))
  if rel < 8 and ((0x9a'u32 shr (rel and 31'u32)) and 1'u32) != 0:
    rlWriteU24(bitStream, internalPacket.orderingIndex)
    var channel = internalPacket.orderingChannel
    bitStream[].writeAlignedVar8(cast[cstring](addr channel))
  if internalPacket.splitPacketCount != 0:
    var count = internalPacket.splitPacketCount
    var id = internalPacket.splitPacketId
    var index = internalPacket.splitPacketIndex
    bitStream[].writeAlignedVar32(cast[cstring](addr count))
    bitStream[].writeAlignedVar16(cast[cstring](addr id))
    bitStream[].writeAlignedVar32(cast[cstring](addr index))
  bitStream[].writeAlignedBytes(cast[ptr uint8](internalPacket.data), (internalPacket.dataBitLength + 7'u32) shr 3)
  cast[int32](bitStream.numberOfBitsUsed - start)

proc isOutgoingDataWaiting(self: var RakNetReliabilityLayer): bool {.impl: "raknetreliabilitylayer_isOutgoingDataWaiting".} =
  size(self.outgoingPacketBuffer.heap) != 0 or self.statistics.messagesInResendBuffer != 0

proc areAcksWaiting(self: var RakNetReliabilityLayer): bool {.impl: "raknetreliabilitylayer_areAcksWaiting".} =
  self.acknowlegements.ranges.orderedList.listSize != 0

proc applyNetworkSimulator(self: var RakNetReliabilityLayer, maxSendBPS: float64, minExtraPing: uint32, extraPingVariance: uint32) {.impl: "raknetreliabilitylayer_applyNetworkSimulator".} =
  discard

proc setSplitMessageProgressInterval(self: var RakNetReliabilityLayer, interval: int32) {.impl: "raknetreliabilitylayer_setSplitMessageProgressInterval".} =
  self.splitMessageProgressInterval = interval

proc setUnreliableTimeout(self: var RakNetReliabilityLayer, timeoutMS: uint32) {.impl: "raknetreliabilitylayer_setUnreliableTimeout".} =
  self.unreliableTimeout = uint64(timeoutMS) * 1000'u64

proc isSendThrottled(self: var RakNetReliabilityLayer, mtuSize: int32): int32 {.impl: "raknetreliabilitylayer_isSendThrottled".} =
  0

proc updateWindowFromPacketloss(self: var RakNetReliabilityLayer, time: uint64) {.impl: "raknetreliabilitylayer_updateWindowFromPacketloss".} =
  discard

proc updateWindowFromAck(self: var RakNetReliabilityLayer, time: uint64) {.impl: "raknetreliabilitylayer_updateWindowFromAck".} =
  discard

proc removeFromList(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, modifyUnacknowledgedBytes: bool) {.impl: "raknetreliabilitylayer_removeFromList".} =
  let previous = internalPacket.resendPrev
  previous.resendNext = internalPacket.resendNext
  let following = internalPacket.resendNext
  following.resendPrev = previous
  var head = self.resendLinkedListHead
  if head == internalPacket:
    self.resendLinkedListHead = following
    head = following
  if head == internalPacket:
    self.resendLinkedListHead = nil
  if modifyUnacknowledgedBytes:
    self.unacknowledgedBytes = self.unacknowledgedBytes - ((internalPacket.headerLength + 7'u32 + internalPacket.dataBitLength) shr 3)

proc getSHA1(self: var RakNetReliabilityLayer, buffer: ptr uint8, nbytes: uint32, code: ptr char) {.impl: "raknetreliabilitylayer_getSHA1".} =
  var sha1: CSHA1
  sha1.construct()
  sha1.Reset()
  sha1.Update(buffer, nbytes)
  sha1.Final()
  copyMem(code, sha1.GetHash(), 20)
  sha1.destruct()

proc checkSHA1(self: var RakNetReliabilityLayer, code: ptr char, buffer: ptr uint8, nbytes: uint32): bool {.impl: "raknetreliabilitylayer_checkSHA1".} =
  var sha1: CSHA1
  sha1.construct()
  sha1.Reset()
  sha1.Update(buffer, nbytes)
  sha1.Final()
  let hash = cast[ptr UncheckedArray[uint8]](sha1.GetHash())
  let expected = cast[ptr UncheckedArray[uint8]](code)
  var equal = true
  for i in 0 ..< 20:
    if expected[i] != hash[i]:
      equal = false
      break
  sha1.destruct()
  equal

proc allocInternalPacketData(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, refCounter: ptr ptr RakNetInternalPacketRefCountedData, externallyAllocatedPtr: ptr uint8, ourOffset: ptr uint8) {.impl: "raknetreliabilitylayer_allocInternalPacketDataV3".} =
  internalPacket.allocationScheme = 1
  internalPacket.data = cast[ptr UncheckedArray[uint8]](ourOffset)
  var counted = refCounter[]
  if counted.isNil:
    counted = self.refCountedDataPool.allocate(rlFile, 0xf12'u32)
    refCounter[] = counted
    counted.refCount = 1
    counted.sharedDataBlock = cast[ptr UncheckedArray[uint8]](externallyAllocatedPtr)
    counted = refCounter[]
  else:
    counted.refCount = counted.refCount + 1
  internalPacket.refCountedData = counted

proc buildPacketFromSplitPacketList(self: var RakNetReliabilityLayer, splitPacketChannel: ptr RakNetSplitPacketChannel, time: uint64): ptr RakNetInternalPacket {.impl: "raknetreliabilitylayer_buildPacketFromSplitPacketListV2".} =
  let first = splitPacketChannel.splitPacketData[0]
  let built = self.internalPacketPool.allocate(rlFile, 0xe6b'u32)
  built.reliableMessageNumber = RakNetUint24_t(val: 0xffffff'u32)
  built.messageNumberAssigned = false
  built.allocationScheme = 0
  built.timesSent = 0
  built.data = nil
  built.splitPacketCount = 0
  built.splitPacketIndex = 0
  built.splitPacketId = 0
  built.creationTime = time
  built.nextActionTime = 0
  built.orderingIndex = first.orderingIndex
  built.sequencingIndex = first.sequencingIndex
  built.orderingChannel = first.orderingChannel
  built.reliableMessageNumber = first.reliableMessageNumber
  built.priority = first.priority
  built.reliability = first.reliability
  built.dataBitLength = 0
  let count = splitPacketChannel.splitPacketAllocationSize
  var totalBits = 0'u32
  var bytes = 0'u32
  if count != 0:
    for i in 0'u32 ..< count:
      totalBits = totalBits + splitPacketChannel.splitPacketData[i].dataBitLength
      built.dataBitLength = totalBits
    bytes = (totalBits + 7'u32) shr 3
  built.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(bytes, rlFile, 0xc8f'u32))
  built.allocationScheme = 0
  if splitPacketChannel.splitPacketAllocationSize != 0:
    let head = splitPacketChannel.splitPacketData[0]
    copyMem(built.data, head.data, (head.dataBitLength + 7'u32) shr 3)
    var offsetBits = 0'u32
    var previous = head
    for i in 1'u32 ..< splitPacketChannel.splitPacketAllocationSize:
      let part = splitPacketChannel.splitPacketData[i]
      let previousBits = previous.dataBitLength
      copyMem(addr built.data[(previousBits + 7'u32 + offsetBits) shr 3], part.data, (part.dataBitLength + 7'u32) shr 3)
      offsetBits = previousBits + offsetBits
      previous = part
    for i in 0'u32 ..< splitPacketChannel.splitPacketAllocationSize:
      let part = splitPacketChannel.splitPacketData[i]
      if not part.isNil:
        self.freeInternalPacketData(part, rlFile, 0xc9c'u32)
      self.releaseToInternalPacketPool(splitPacketChannel.splitPacketData[i])
    if splitPacketChannel.splitPacketAllocationSize != 0 and not splitPacketChannel.splitPacketData.isNil:
      rakDeleteArray(splitPacketChannel.splitPacketData)
  rakFreeEx(splitPacketChannel, nil, 0)
  built

proc createInternalPacketCopy(self: var RakNetReliabilityLayer, original: ptr RakNetInternalPacket, dataByteOffset: int32, dataByteLength: int32, time: uint64): ptr RakNetInternalPacket {.impl: "raknetreliabilitylayer_createInternalPacketCopy".} =
  let copy = self.allocateFromInternalPacketPool()
  if dataByteLength > 0:
    copy.allocationScheme = 0
    copy.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(uint32((dataByteLength + 7) shr 3), rlFile, 0xcf2'u32))
    copyMem(copy.data, addr original.data[dataByteOffset], dataByteLength)
  else:
    copy.data = nil
  copy.dataBitLength = cast[uint32](dataByteLength shl 3)
  copy.creationTime = time
  copy.nextActionTime = 0
  copy.orderingIndex = original.orderingIndex
  copy.sequencingIndex = original.sequencingIndex
  copy.orderingChannel = original.orderingChannel
  copy.reliableMessageNumber = original.reliableMessageNumber
  copy.priority = original.priority
  copy.reliability = original.reliability
  copy

proc addToListTail(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket, modifyUnacknowledgedBytes: bool) {.impl: "raknetreliabilitylayer_addToListTail".} =
  if modifyUnacknowledgedBytes:
    self.unacknowledgedBytes = self.unacknowledgedBytes + ((internalPacket.headerLength + 7'u32 + internalPacket.dataBitLength) shr 3)
  let head = self.resendLinkedListHead
  if head.isNil:
    internalPacket.resendNext = internalPacket
    internalPacket.resendPrev = internalPacket
    self.resendLinkedListHead = internalPacket
    return
  internalPacket.resendNext = head
  let last = head.resendPrev
  internalPacket.resendPrev = last
  last.resendNext = internalPacket
  head.resendPrev = internalPacket

proc isDeadConnection(self: RakNetReliabilityLayer): bool {.impl: "raknetreliabilitylayer_isDeadConnection".} =
  self.deadConnection

proc killConnection(self: var RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_killConnection".} =
  self.deadConnection = true

proc getStatistics(self: var RakNetReliabilityLayer, rns: ptr RakNetStatistics): ptr RakNetStatistics {.impl: "raknetreliabilitylayer_getStatistics".} =
  discard RakNet.getTimeUS()
  for i in 0 ..< 7:
    self.statistics.valueOverLastSecond[i] = self.bpsMetrics[i].lastSec1
    self.statistics.runningTotal[i] = self.bpsMetrics[i].total1
  let lastSent = self.statistics.valueOverLastSecond[1]
  let lastResent = self.statistics.valueOverLastSecond[2]
  var lossLastSecond = 0.0'f32
  if lastSent + lastResent != 0:
    lossLastSecond = float32(float64(lastResent) / (float64(lastSent) + float64(lastResent)))
  var lossTotal = 0.0'f32
  let totalSent = self.statistics.runningTotal[1]
  let totalResent = self.statistics.runningTotal[2]
  let denominator = totalSent + totalResent
  if denominator != 0 and totalSent div denominator > 0:
    let doubleDenominator = float64(totalSent) + float64(totalResent)
    if zfNe(doubleDenominator, 0.0):
      lossTotal = float32(float64(totalResent) / doubleDenominator)

  rns[] = self.statistics
  rns.packetlossLastSecond = lossLastSecond
  rns.packetlossTotal = lossTotal
  rns.isLimitedByCongestionControl = self.statistics.isLimitedByCongestionControl
  rns.bpsLimitByCongestionControl = self.statistics.bpsLimitByCongestionControl
  rns.isLimitedByOutgoingBandwidthLimit = self.statistics.isLimitedByOutgoingBandwidthLimit
  rns.bpsLimitByOutgoingBandwidthLimit = self.statistics.bpsLimitByOutgoingBandwidthLimit
  rns

proc getResendListDataSize(self: RakNetReliabilityLayer): uint32 {.impl: "raknetreliabilitylayer_getResendListDataSize".} =
  self.statistics.messagesInResendBuffer

proc getNextSendTime(self: RakNetReliabilityLayer): uint64 {.impl: "raknetreliabilitylayer_getNextSendTime".} =
  self.nextSendTime

proc getTimeBetweenPackets(self: RakNetReliabilityLayer): uint64 {.impl: "raknetreliabilitylayer_getTimeBetweenPackets".} =
  self.timeBetweenPackets

proc tagMostRecentPushAsSecondOfPacketPair(self: var RakNetReliabilityLayer): bool {.impl: "raknetreliabilitylayer_tagMostRecentPushAsSecondOfPacketPair".} =
  let size = self.datagramsToSendThisUpdateIsPair.listSize
  if size < 2:
    return false
  self.datagramsToSendThisUpdateIsPair.listArray[size - 2] = true
  self.datagramsToSendThisUpdateIsPair.listArray[size - 1] = true
  true

proc moveToListHead(self: var RakNetReliabilityLayer, internalPacket: ptr RakNetInternalPacket) {.impl: "raknetreliabilitylayer_moveToListHead".} =
  let head = self.resendLinkedListHead
  if head == internalPacket:
    return
  if head.isNil:
    internalPacket.resendNext = internalPacket
    internalPacket.resendPrev = internalPacket
  else:
    let previous = internalPacket.resendPrev
    previous.resendNext = internalPacket.resendNext
    internalPacket.resendNext.resendPrev = previous
    internalPacket.resendNext = head
    let last = head.resendPrev
    internalPacket.resendPrev = last
    last.resendNext = internalPacket
    head.resendPrev = internalPacket
  self.resendLinkedListHead = internalPacket

proc validateResendList(self: RakNetReliabilityLayer) {.impl: "raknetreliabilitylayer_validateResendList".} =
  discard

proc handleSocketReceiveFromConnectedPlayer(self: var RakNetReliabilityLayer, buffer: cstring, length: uint32, systemAddress: var RakSystemAddress, messageHandlerList: var DataStructuresList[RakNetPluginInterface2], mtuSize: int32, s: RakNetRakNetSocket2, rnr: ptr RakNetRakNetRandom, timeRead: uint64, updateBitStream: var RakBitStream): bool {.impl: "raknetreliabilitylayer_handleSocketReceiveFromConnectedPlayer".} =
  template notify(message: cstring, isError: bool) =
    for handler in 0'u32 ..< messageHandlerList.listSize:
      messageHandlerList.listArray[handler].onReliabilityLayerNotification(message, length shl 3, systemAddress, isError)
  rlBpsPush1(self.bpsMetrics[6], timeRead, uint64(length))
  if buffer.isNil or length < 3:
    notify("length <= 2 || buffer == 0", true)
    return true
  self.timeLastDatagramArrived = uint32(RakNet.getTimeMS())
  var socketData: RakBitStream
  socketData.construct(cast[ptr uint8](buffer), length, false)
  template done(value: bool) =
    socketData.destruct()
    return value
  var header: DatagramHeaderFormat
  header.Deserialize(addr socketData)
  if not header.isValid:
    notify("dhf.isValid==false", true)
    done(true)
  if header.isACK:
    clear(self.incomingAcks.ranges.orderedList, true, rlFile, 0'u32)
    if not self.incomingAcks.deserialize(addr socketData):
      notify("incomingAcks.Deserialize failed", true)
      done(false)
    var i = 0'u32
    while i < self.incomingAcks.ranges.orderedList.listSize:
      let minIndex = self.incomingAcks.ranges.orderedList.listArray[i].minIndex.val
      let maxIndex = self.incomingAcks.ranges.orderedList.listArray[i].maxIndex.val
      if maxIndex < minIndex or maxIndex == 0xffffff'u32:
        notify("incomingAcks minIndex > maxIndex or maxIndex is max value", true)
        done(false)
      var datagramNumber = minIndex
      while true:
        if self.unreliableWithAckReceiptHistory.listSize > 0:
          var k = 0'u32
          while k < self.unreliableWithAckReceiptHistory.listSize:
            if self.unreliableWithAckReceiptHistory.listArray[k].datagramNumber.val == datagramNumber:
              let ackReceipt = self.allocateFromInternalPacketPool()
              ackReceipt.allocationScheme = 0
              ackReceipt.data = cast[ptr UncheckedArray[uint8]](rakMallocEx(5, rlFile, 0x2fc'u32))
              ackReceipt.dataBitLength = 0x28
              ackReceipt.data[0] = 0x0e'u8
              copyMem(addr ackReceipt.data[1], addr self.unreliableWithAckReceiptHistory.listArray[k].sendReceiptSerial, 4)
              self.outputQueue.push(ackReceipt, rlFile, 0x300'u32)
              removeAtIndex(self.unreliableWithAckReceiptHistory, k)
            else:
              k += 1
        var whenSent = 0'u64
        var node = self.getMessageNumberNodeByDatagramIndex(RakNetUint24_t(val: datagramNumber), addr whenSent)
        if not node.isNil:
          let ping = if timeRead > whenSent: timeRead - whenSent else: 0'u64
          self.congestionManager.onAck(timeRead, ping, header.hasBAndAS, 0.0, float64(header.arrivalRate), self.totalUserDataBytesAcked, self.bandwidthExceededStatistic, RakNetUint24_t(val: datagramNumber))
          while not node.isNil:
            discard self.removePacketFromResendListAndDeleteOlderReliableSequenced(node.messageNumber, timeRead, messageHandlerList, systemAddress)
            node = node.next
          self.removeFromDatagramHistory(RakNetUint24_t(val: datagramNumber))
        datagramNumber = (datagramNumber + 1'u32) and 0xffffff'u32
        let again = self.incomingAcks.ranges.orderedList.listArray[i]
        if not (again.minIndex.val <= datagramNumber and datagramNumber <= again.maxIndex.val):
          break
      i += 1
    self.receivePacketCount = self.receivePacketCount + 1
    done(true)
  elif header.isNAK:
    var incomingNAKs: DataStructuresRangeList[RakNetUint24_t]
    template freeNaks() =
      if incomingNAKs.ranges.orderedList.allocationSize != 0:
        destruct(incomingNAKs.ranges.orderedList)
    if not incomingNAKs.deserialize(addr socketData):
      notify("incomingNAKs.Deserialize failed", true)
      freeNaks()
      done(false)
    var i = 0'u32
    while i < incomingNAKs.ranges.orderedList.listSize:
      let minIndex = incomingNAKs.ranges.orderedList.listArray[i].minIndex.val
      let maxIndex = incomingNAKs.ranges.orderedList.listArray[i].maxIndex.val
      if minIndex > maxIndex:
        notify("incomingNAKs minIndex>maxIndex", true)
        freeNaks()
        done(false)
      var messageNumber = minIndex
      while true:
        self.congestionManager.onNAK(timeRead, RakNetUint24_t(val: messageNumber))
        var timeSent = 0'u64
        var node = self.getMessageNumberNodeByDatagramIndex(RakNetUint24_t(val: messageNumber), addr timeSent)
        while not node.isNil:
          let queued = self.resendBuffer[node.messageNumber.val and 0x1ff'u32]
          if not queued.isNil:
            if queued.nextActionTime != 0:
              queued.nextActionTime = timeRead
          node = node.next
        messageNumber = (messageNumber + 1'u32) and 0xffffff'u32
        if not (minIndex <= messageNumber and messageNumber <= maxIndex):
          break
      i += 1
    freeNaks()
    self.receivePacketCount = self.receivePacketCount + 1
    done(true)
  else:
    var skippedMessageCount = 0'u32
    if not self.congestionManager.onGotPacket(RakNetUint24_t(val: header.datagramNumber), header.isContinuousSend, timeRead, length, skippedMessageCount):
      notify("congestionManager.OnGotPacket failed", true)
      done(true)
    if header.isPacketPair:
      self.congestionManager.onGotPacketPair(RakNetUint24_t(val: header.datagramNumber), length, timeRead)
    var skippedOffset = skippedMessageCount
    while skippedOffset > 0:
      self.naks.insert(RakNetUint24_t(val: (header.datagramNumber - skippedOffset) and 0xffffff'u32))
      skippedOffset -= 1
    self.remoteSystemNeedsBAndAS = header.needsBAndAs
    self.sendAcknowledgementPacket(RakNetUint24_t(val: header.datagramNumber), 0)
    var internalPacket = self.createInternalPacketFromBitStream(addr socketData, timeRead)
    if internalPacket.isNil:
      notify("CreateInternalPacketFromBitStream failed", true)
      done(true)
    while not internalPacket.isNil:
      block parsing:
        for handler in 0'u32 ..< messageHandlerList.listSize:
          messageHandlerList.listArray[handler].onInternalPacket(internalPacket, self.receivePacketCount, systemAddress, uint32(timeRead div 1000'u64), 0)
        if self.resetReceivedPackets:
          if not self.hasReceivedPacketQueue.queueArray.isNil:
            rakDeleteArray(self.hasReceivedPacketQueue.queueArray)
          self.hasReceivedPacketQueue.queueArray = cast[ptr UncheckedArray[bool]](rakNewArray(0x200'u64))
          self.hasReceivedPacketQueue.head = 0
          self.hasReceivedPacketQueue.tail = 0
          self.hasReceivedPacketQueue.allocationSize = 0x200
          self.receivedPacketsBaseIndex = RakNetUint24_t(val: 0)
          self.resetReceivedPackets = false
        var r = rlRel(internalPacket)
        if r < 5 and ((0x1a'u32 shr (r and 31'u32)) and 1'u32) != 0 and internalPacket.orderingChannel > 0x1f'u8:
          notify("internalPacket->orderingChannel >= NUMBER_OF_ORDERED_STREAMS", true)
          rlBpsPush1(self.bpsMetrics[4], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
          self.freeInternalPacketData(internalPacket, rlFile, 0x3ab'u32)
          self.releaseToInternalPacketPool(internalPacket)
          break parsing
        if r - 2'u32 < 3'u32:
          let holeCount = (internalPacket.reliableMessageNumber.val - self.receivedPacketsBaseIndex.val) and 0xffffff'u32
          if holeCount == 0:
            if size(self.hasReceivedPacketQueue) != 0:
              discard pop(self.hasReceivedPacketQueue)
            self.receivedPacketsBaseIndex = rlInc24(self.receivedPacketsBaseIndex)
          elif holeCount > 0x7fffff'u32:
            rlBpsPush1(self.bpsMetrics[4], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
            notify("holeCount > typeRange/(DatagramSequenceNumberType) 2", false)
            self.freeInternalPacketData(internalPacket, rlFile, 0x3cd'u32)
            self.releaseToInternalPacketPool(internalPacket)
            break parsing
          elif holeCount < size(self.hasReceivedPacketQueue):
            let slot = rlQAt(self.hasReceivedPacketQueue, holeCount)
            if not slot[]:
              rlBpsPush1(self.bpsMetrics[4], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
              self.freeInternalPacketData(internalPacket, rlFile, 0x3e9'u32)
              self.releaseToInternalPacketPool(internalPacket)
              break parsing
            slot[] = false
          else:
            if holeCount > 1000000'u32:
              notify("holeCount > 1000000", true)
              rlBpsPush1(self.bpsMetrics[4], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
              self.freeInternalPacketData(internalPacket, rlFile, 0x3fb'u32)
              self.releaseToInternalPacketPool(internalPacket)
              break parsing
            while holeCount > size(self.hasReceivedPacketQueue):
              push(self.hasReceivedPacketQueue, true, rlFile, 0'u32)
            push(self.hasReceivedPacketQueue, false, rlFile, 0'u32)
          while size(self.hasReceivedPacketQueue) != 0 and not self.hasReceivedPacketQueue.queueArray[self.hasReceivedPacketQueue.head]:
            discard pop(self.hasReceivedPacketQueue)
            self.receivedPacketsBaseIndex = rlInc24(self.receivedPacketsBaseIndex)
        if self.hasReceivedPacketQueue.allocationSize > 0x200'u32 and self.hasReceivedPacketQueue.allocationSize > size(self.hasReceivedPacketQueue) * 3'u32:
          self.hasReceivedPacketQueue.compress(rlFile, 0x41e'u32)
        if internalPacket.splitPacketCount != 0:
          r = rlRel(internalPacket)
          if r > 4 or ((0x1a'u32 shr (r and 31'u32)) and 1'u32) == 0:
            internalPacket.orderingChannel = 0xff'u8
          discard self.insertIntoSplitPacketList(internalPacket, timeRead)
          internalPacket = self.buildPacketFromSplitPacketList(internalPacket.splitPacketId, timeRead, s, systemAddress, rnr, updateBitStream)
          if internalPacket.isNil:
            break parsing
        r = rlRel(internalPacket)
        if r < 5 and ((0x1a'u32 shr (r and 31'u32)) and 1'u32) != 0:
          var channel = uint32(internalPacket.orderingChannel)
          if internalPacket.orderingIndex.val == self.orderedReadIndex[channel].val:
            if r != 4 and r != 1:
              rlBpsPush1(self.bpsMetrics[3], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
              self.outputQueue.push(internalPacket, rlFile, 0x549'u32)
              channel = uint32(internalPacket.orderingChannel)
              self.orderedReadIndex[channel] = rlInc24(self.orderedReadIndex[channel])
              self.highestSequencedReadIndex[channel] = RakNetUint24_t(val: 0)
              while size(self.orderingHeaps[channel].heap) != 0 and self.orderingHeaps[channel].heap[0'u32].data.orderingIndex.val == self.orderedReadIndex[channel].val:
                internalPacket = self.orderingHeaps[channel].pop(0)
                rlBpsPush1(self.bpsMetrics[3], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
                self.outputQueue.push(internalPacket, rlFile, 0x58b'u32)
                channel = uint32(internalPacket.orderingChannel)
                if int32(internalPacket.reliability) == 3:
                  self.orderedReadIndex[channel] = rlInc24(self.orderedReadIndex[channel])
                else:
                  self.highestSequencedReadIndex[channel] = internalPacket.sequencingIndex
              break parsing
            if self.isOlderOrderedPacket(internalPacket.sequencingIndex, self.highestSequencedReadIndex[channel]) != 0:
              self.freeInternalPacketData(internalPacket, rlFile, 0x53f'u32)
              self.releaseToInternalPacketPool(internalPacket)
              break parsing
            self.highestSequencedReadIndex[channel] = RakNetUint24_t(val: (internalPacket.sequencingIndex.val + 1'u32) and 0xffffff'u32)
          elif self.isOlderOrderedPacket(internalPacket.orderingIndex, self.orderedReadIndex[channel]) == 0:
            if size(self.orderingHeaps[channel].heap) == 0:
              self.heapIndexOffsets[channel] = self.orderedReadIndex[channel]
            let holes = (internalPacket.orderingIndex.val - self.heapIndexOffsets[channel].val) and 0xffffff'u32
            var weight = uint64(holes) shl 20
            if r == 4 or r == 1:
              weight = weight + uint64(internalPacket.sequencingIndex.val)
            else:
              weight = weight or 0xfffff'u64
            self.orderingHeaps[channel].push(weight, internalPacket, rlFile, 0x5ac'u32)
            break parsing
          else:
            self.freeInternalPacketData(internalPacket, rlFile, 0x5c1'u32)
            self.releaseToInternalPacketPool(internalPacket)
            break parsing
        rlBpsPush1(self.bpsMetrics[3], timeRead, uint64((internalPacket.dataBitLength + 7'u32) shr 3))
        self.outputQueue.push(internalPacket, rlFile, 0x5d2'u32)
        internalPacket = nil
      internalPacket = self.createInternalPacketFromBitStream(addr socketData, timeRead)
    self.receivePacketCount = self.receivePacketCount + 1
    done(true)
