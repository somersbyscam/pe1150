import api

proc construct(self: var RakNetBPSTrackerTimeAndValue2) {.impl: "raknetbpstracker_construct".} =
  discard

proc destruct(self: var RakNetBPSTrackerTimeAndValue2) {.impl: "raknetbpstracker_destruct".} =
  discard

proc construct(self: var RakNetBPSTrackerTimeAndValue2, t: uint64, v1: uint64) {.impl: "raknetbpstracker_constructV2".} =
  self.value1 = v1
  self.time = t

proc construct(self: var RakNetBPSTracker) {.impl: "raknetbpstracker_constructV3".} =
  self.total1 = 0
  self.lastSec1 = 0
  self.dataQueue.queueArray = nil
  self.dataQueue.head = 0
  self.dataQueue.tail = 0
  self.dataQueue.allocationSize = 0

proc reset(self: var RakNetBPSTracker, file: cstring, line: uint32) {.impl: "raknetbpstracker_reset".} =
  self.total1 = 0
  self.lastSec1 = 0
  clear(self.dataQueue, file, line)

proc destruct(self: var RakNetBPSTracker) {.impl: "raknetbpstracker_destructV2".} =
  if self.dataQueue.allocationSize != 0 and not self.dataQueue.queueArray.isNil:
    rakDeleteArray(self.dataQueue.queueArray)

proc getTotal1(self: RakNetBPSTracker): uint64 {.impl: "raknetbpstracker_getTotal1".} =
  self.total1

proc clearExpired1(self: var RakNetBPSTracker, time: uint64) {.impl: "raknetbpstracker_clearExpired1".} =
  while size(self.dataQueue) != 0 and self.dataQueue[0'u32].time + 1000000'u64 < time:
    self.lastSec1 = self.lastSec1 - self.dataQueue[0'u32].value1
    discard pop(self.dataQueue)
