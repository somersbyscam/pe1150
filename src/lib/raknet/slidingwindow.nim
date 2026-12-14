import api

proc construct(self: var RakNetCCRakNetSlidingWindow) {.impl: "raknetccraknetslidingwindow_construct".} =
  discard

proc destruct(self: var RakNetCCRakNetSlidingWindow) {.impl: "raknetccraknetslidingwindow_destruct".} =
  discard

proc init(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, maxDatagramPayload: uint32) {.impl: "raknetccraknetslidingwindow_init".} =
  self.lastRtt = -1.0
  self.estimatedRTT = -1.0
  self.deviationRtt = -1.0
  self.maximumMtuIncludingUdpHeader = maxDatagramPayload
  self.cwnd = float64(maxDatagramPayload)
  self.ssThresh = 0.0
  self.oldestUnsentAck = 0
  self.nextDatagramSequenceNumber = rlUint24(0)
  self.nextCongestionControlBlock = rlUint24(0)
  self.backoffThisBlock = false
  self.speedUpThisBlock = false
  self.expectedNextSequenceNumber = rlUint24(0)
  self.isContinuousSend = false

proc update(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, hasDataToSendOrResend: bool) {.impl: "raknetccraknetslidingwindow_update".} =
  discard

proc getRetransmissionBandwidth(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, timeSinceLastTick: uint64, unacknowledgedBytes: uint32, isContinuousSend: bool): int32 {.impl: "raknetccraknetslidingwindow_getRetransmissionBandwidth".} =
  cast[int32](unacknowledgedBytes)

proc getTransmissionBandwidth(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, timeSinceLastTick: uint64, unacknowledgedBytes: uint32, isContinuousSend: bool): int32 {.impl: "raknetccraknetslidingwindow_getTransmissionBandwidth".} =
  self.isContinuousSend = isContinuousSend
  let unacked = float64(unacknowledgedBytes)
  if self.cwnd < unacked:
    return 0
  nbF64ToI32(self.cwnd - unacked)

proc shouldSendACKs(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, estimatedTimeToNextTick: uint64): bool {.impl: "raknetccraknetslidingwindow_shouldSendACKs".} =
  true

proc getSenderRTOForACK(self: RakNetCCRakNetSlidingWindow): uint64 {.impl: "raknetccraknetslidingwindow_getSenderRTOForACK".} =
  nbF64ToU64(self.lastRtt + 10000.0)

proc getNextDatagramSequenceNumber(self: var RakNetCCRakNetSlidingWindow): RakNetUint24_t {.impl: "raknetccraknetslidingwindow_getNextDatagramSequenceNumber".} =
  self.nextDatagramSequenceNumber

proc getAndIncrementNextDatagramSequenceNumber(self: var RakNetCCRakNetSlidingWindow): RakNetUint24_t {.impl: "raknetccraknetslidingwindow_getAndIncrementNextDatagramSequenceNumber".} =
  let dsnt = self.nextDatagramSequenceNumber
  self.nextDatagramSequenceNumber = rlUint24((dsnt.val + 1'u32) and 0xffffff'u32)
  dsnt

proc onSendBytes(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, numBytes: uint32) {.impl: "raknetccraknetslidingwindow_onSendBytes".} =
  discard

proc onGotPacketPair(self: var RakNetCCRakNetSlidingWindow, datagramSequenceNumber: RakNetUint24_t, sizeInBytes: uint32, curTime: uint64) {.impl: "raknetccraknetslidingwindow_onGotPacketPair".} =
  discard

proc onGotPacket(self: var RakNetCCRakNetSlidingWindow, datagramSequenceNumber: RakNetUint24_t, isContinuousSend: bool, curTime: uint64, sizeInBytes: uint32, skippedMessageCount: var uint32): bool {.impl: "raknetccraknetslidingwindow_onGotPacket".} =
  if self.oldestUnsentAck == 0:
    self.oldestUnsentAck = curTime
  let diff = self.expectedNextSequenceNumber.val - datagramSequenceNumber.val
  if diff == 0:
    skippedMessageCount = 0
  else:
    if (diff and 0x800000'u32) == 0:
      skippedMessageCount = 0
      return true
    skippedMessageCount = (datagramSequenceNumber.val - self.expectedNextSequenceNumber.val) and 0xffffff'u32
    if skippedMessageCount > 1000:
      if skippedMessageCount > 50000:
        return false
      skippedMessageCount = 1000
  self.expectedNextSequenceNumber = rlUint24((datagramSequenceNumber.val + 1'u32) and 0xffffff'u32)
  true

proc greaterThan(T: typedesc[RakNetCCRakNetSlidingWindow], a: RakNetUint24_t, b: RakNetUint24_t): bool {.impl: "raknetccraknetslidingwindow_greaterThan".} =
  if b.val - a.val == 0:
    return false
  ((b.val - a.val) and 0x800000'u32) != 0

proc onResend(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, nextActionTime: uint64) {.impl: "raknetccraknetslidingwindow_onResend".} =
  if self.isContinuousSend and not self.backoffThisBlock:
    if not (float64(self.maximumMtuIncludingUdpHeader * 2'u32) >= self.cwnd):
      var half = self.cwnd * 0.5
      let mtu = float64(self.maximumMtuIncludingUdpHeader)
      half = maxsd(half, mtu)
      self.ssThresh = half
      self.cwnd = mtu
      self.nextCongestionControlBlock = self.nextDatagramSequenceNumber
      self.backoffThisBlock = true

proc onNAK(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, nakSequenceNumber: RakNetUint24_t) {.impl: "raknetccraknetslidingwindow_onNAK".} =
  if self.isContinuousSend and not self.backoffThisBlock:
    self.ssThresh = self.cwnd * 0.5

proc onAck(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, rtt: uint64, hasBAndAS: bool, b: float64, asRate: float64, totalUserDataBytesAcked: float64, isContinuousSend: bool, sequenceNumber: RakNetUint24_t) {.impl: "raknetccraknetslidingwindow_onAck".} =
  let rttD = nbU64ToF64(rtt)
  self.lastRtt = rttD
  let est = self.estimatedRTT
  if zfEq(est, -1.0):
    self.estimatedRTT = rttD
    self.deviationRtt = rttD
  else:
    let diff = rttD - est
    let magnitude = if diff < 0.0: est - rttD else: diff
    let devStep = (magnitude - self.deviationRtt) * 0.05
    self.estimatedRTT = est + diff * 0.05
    self.deviationRtt = self.deviationRtt + devStep
  self.isContinuousSend = isContinuousSend
  if not isContinuousSend:
    return
  var isNew = false
  let gap = self.nextCongestionControlBlock.val - sequenceNumber.val
  if gap != 0 and (gap and 0x800000'u32) != 0:
    isNew = true
    self.backoffThisBlock = false
    self.speedUpThisBlock = false
    self.nextCongestionControlBlock = self.nextDatagramSequenceNumber
  let mtu = self.maximumMtuIncludingUdpHeader
  let cwnd0 = self.cwnd
  let ss = self.ssThresh
  if zfEq(ss, 0.0) or not (cwnd0 > ss):
    let grown = float64(mtu) + cwnd0
    self.cwnd = grown
    if ss < grown and zfNe(ss, 0.0):
      self.cwnd = float64(mtu * mtu) / grown + ss
  elif isNew:
    self.cwnd = float64(mtu * mtu) / cwnd0 + cwnd0

proc isInSlowStart(self: RakNetCCRakNetSlidingWindow): bool {.impl: "raknetccraknetslidingwindow_isInSlowStart".} =
  not (self.cwnd > self.ssThresh) or zfEq(self.ssThresh, 0.0)

proc onDuplicateAck(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, sequenceNumber: RakNetUint24_t) {.impl: "raknetccraknetslidingwindow_onDuplicateAck".} =
  discard

proc onSendAckGetBAndAS(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, hasBAndAS: var bool, b: ptr float64, asRate: ptr float64) {.impl: "raknetccraknetslidingwindow_onSendAckGetBAndAS".} =
  hasBAndAS = false

proc onSendAck(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, numBytes: uint32) {.impl: "raknetccraknetslidingwindow_onSendAck".} =
  self.oldestUnsentAck = 0

proc onSendNACK(self: var RakNetCCRakNetSlidingWindow, curTime: uint64, numBytes: uint32) {.impl: "raknetccraknetslidingwindow_onSendNACK".} =
  discard

proc getRTOForRetransmission(self: RakNetCCRakNetSlidingWindow, timesSent: uint8): uint64 {.impl: "raknetccraknetslidingwindow_getRTOForRetransmission".} =
  let est = self.estimatedRTT
  if zfEq(est, -1.0):
    return 2000000'u64
  let raw = self.deviationRtt * 4.0 + (est + est)
  let threshold = nbF64ToU64(raw) + 30000'u64
  if threshold > 2000000'u64:
    return 2000000'u64
  threshold

proc setMTU(self: var RakNetCCRakNetSlidingWindow, bytes: uint32) {.impl: "raknetccraknetslidingwindow_setMTU".} =
  self.maximumMtuIncludingUdpHeader = bytes

proc getMTU(self: RakNetCCRakNetSlidingWindow): int32 {.impl: "raknetccraknetslidingwindow_getMTU".} =
  cast[int32](self.maximumMtuIncludingUdpHeader)

proc getLocalReceiveRate(self: RakNetCCRakNetSlidingWindow, currentTime: uint64): float64 {.impl: "raknetccraknetslidingwindow_getLocalReceiveRate".} =
  0.0

proc getRTT(self: RakNetCCRakNetSlidingWindow): float64 {.impl: "raknetccraknetslidingwindow_getRTT".} =
  if self.lastRtt == -1.0:
    0.0
  else:
    self.lastRtt

proc lessThan(T: typedesc[RakNetCCRakNetSlidingWindow], a: RakNetUint24_t, b: RakNetUint24_t): bool {.impl: "raknetccraknetslidingwindow_lessThan".} =
  if b.val - a.val == 0:
    return false
  ((b.val - a.val) and 0xffffff'u32) < 0x7fffff'u32

proc getBytesPerSecondLimitByCongestionControl(self: RakNetCCRakNetSlidingWindow): int64 {.impl: "raknetccraknetslidingwindow_getBytesPerSecondLimitByCongestionControl".} =
  0
