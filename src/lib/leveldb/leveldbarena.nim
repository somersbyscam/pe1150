import api

proc construct(self: var LeveldbArena) {.impl: "leveldbarena_construct".} =
  self.memoryUsage = 0
  self.allocPtr = nil
  self.allocBytesRemaining = 0

proc destruct(self: var LeveldbArena) {.impl: "leveldbarena_destruct".} =
  for i in 0 ..< self.blocks.len:
    dealloc(self.blocks[i])
  self.blocks.setLen(0)

proc allocateFallback(self: var LeveldbArena, a0: uint32): LeveldbBuf {.impl: "leveldbarena_allocateFallback".} =
  if a0 > 4096 div 4:
    return self.allocateNewBlock(a0)
  self.allocPtr = self.allocateNewBlock(4096)
  self.allocBytesRemaining = 4096
  result = self.allocPtr
  self.allocPtr = ldbAt(self.allocPtr, a0)
  self.allocBytesRemaining -= a0

proc allocateNewBlock(self: var LeveldbArena, a0: uint32): LeveldbBuf {.impl: "leveldbarena_allocateNewBlock".} =
  result = cast[LeveldbBuf](alloc(int(a0)))
  self.blocks.add result
  self.memoryUsage = self.memoryUsage + a0 + 4

proc allocateAligned(self: var LeveldbArena, a0: uint32): LeveldbBuf {.impl: "leveldbarena_allocateAligned".} =
  let currentMod = uint32(cast[uint](self.allocPtr) and 7)
  let slop = if currentMod == 0: 0'u32 else: 8 - currentMod
  let needed = a0 + slop
  if needed <= self.allocBytesRemaining:
    result = ldbAt(self.allocPtr, slop)
    self.allocPtr = ldbAt(self.allocPtr, needed)
    self.allocBytesRemaining -= needed
  else:
    result = self.allocateFallback(a0)
