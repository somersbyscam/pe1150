import api

staticinit 1272:
  construct(PostprocessingManager.instance)

proc construct(self: var PostprocessingManager) {.impl: "postprocessingmanager_construct".} =
  self.mutex = 0
  self.lockedChunks = initHashSetStd[ChunkPos]()
  self.multithreaded = threadHardwareConcurrency() > 2

proc destruct(self: var PostprocessingManager) {.impl: "postprocessingmanager_destruct".} =
  self.lockedChunks.clear()

proc tryLock(self: var PostprocessingManager, pos: ChunkPos): PostprocessingManagerOwns {.impl: "postprocessingmanager_tryLock".} =
  if self.multithreaded:
    threadMutexLock(addr self.mutex)
    if self.lockedChunks.len != 0:
      for x in pos.x - 1 .. pos.x + 1:
        for z in pos.z - 1 .. pos.z + 1:
          if ChunkPos(x: x, z: z) in self.lockedChunks:
            threadMutexUnlock(addr self.mutex)
            return PostprocessingManagerOwns(pos: ChunkPos.INVALID)
    for x in pos.x - 1 .. pos.x + 1:
      for z in pos.z - 1 .. pos.z + 1:
        self.lockedChunks.incl ChunkPos(x: x, z: z)
    threadMutexUnlock(addr self.mutex)
  PostprocessingManagerOwns(pos: pos)

proc release(self: var PostprocessingManager, pos: ChunkPos) {.impl: "postprocessingmanager_release".} =
  if self.multithreaded:
    threadMutexLock(addr self.mutex)
    for x in pos.x - 1 .. pos.x + 1:
      for z in pos.z - 1 .. pos.z + 1:
        self.lockedChunks.excl ChunkPos(x: x, z: z)
    threadMutexUnlock(addr self.mutex)

proc construct(self: var PostprocessingManagerOwns, pos: ChunkPos) {.impl: "postprocessingmanager_constructV2".} =
  self.pos = pos

proc construct(self: var PostprocessingManagerOwns) {.impl: "postprocessingmanager_constructV3".} =
  self.pos = ChunkPos.INVALID

proc destruct(self: var PostprocessingManagerOwns) {.impl: "postprocessingmanager_destructV2".} =
  if self.pos.x != ChunkPos.INVALID.x or self.pos.z != ChunkPos.INVALID.z:
    PostprocessingManager.instance.release(self.pos)

proc toBool(self: PostprocessingManagerOwns): bool {.impl: "postprocessingmanager_toBool".} =
  self.pos.x != ChunkPos.INVALID.x or self.pos.z != ChunkPos.INVALID.z
