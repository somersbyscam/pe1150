import api

proc construct(self: var AABBBucket) {.impl: "aabbbucket_construct".} =
  self.bounds = initAABB()
  self.dirtyCounter = 0
  self.boxes = @[]
  self.dirty = false
  self.needsFinalizeFlag = false

proc clearDirty(self: var AABBBucket) {.impl: "aabbbucket_clearDirty".} =
  self.dirty = false
  self.dirtyCounter = 0

proc mergeAABBs(self: var AABBBucket) {.impl: "aabbbucket_mergeAABBs".} =
  let epsilon = cast[float32](0x34000000'u32)
  while true:
    if self.boxes.len < 2:
      return
    var merged = false
    var i = 0
    while i < self.boxes.len:
      if not self.boxes[i].blocked:
        let volumeI = self.boxes[i].box.getVolume()
        var j = i + 1
        while j < self.boxes.len:
          if not self.boxes[j].blocked:
            let combined = self.boxes[i].box.merge(self.boxes[j].box)
            let volumeC = combined.getVolume()
            let volumeJ = self.boxes[j].box.getVolume()

            if not (volumeC > volumeJ + (volumeI + epsilon)):
              self.boxes[i].box = combined
              self.boxes[i].blocked = false
              self.boxes[j] = self.boxes[^1]
              self.boxes.setLen(self.boxes.len - 1)
              merged = true
              break
          inc j
      inc i
    if not merged:
      return

proc markDirty(self: var AABBBucket) {.impl: "aabbbucket_markDirty".} =
  self.dirty = true

proc isDirty(self: var AABBBucket): bool {.impl: "aabbbucket_isDirty".} =
  let n = self.dirtyCounter
  self.dirtyCounter = n +% 1
  if n < 5:
    return self.dirty
  self.dirtyCounter = 0
  self.dirty = true
  true

proc needsFinalize(self: AABBBucket): bool {.impl: "aabbbucket_needsFinalize".} =
  self.needsFinalizeFlag

proc clearNeedsFinalize(self: var AABBBucket) {.impl: "aabbbucket_clearNeedsFinalize".} =
  self.needsFinalizeFlag = false
