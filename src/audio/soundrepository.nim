import api

proc get(self: var SoundRepository, name: string, item: var SoundItem): bool {.impl: "soundrepository_get".} =
  threadMutexLock(addr self.mutex)
  if name notin self.events:
    threadMutexUnlock(addr self.mutex)
    return false
  let event = self.events.getOrDefault(name)
  threadMutexUnlock(addr self.mutex)
  if event.loadedLookup.len == 0:
    return false
  let pick = Math.random(int32(event.loadedLookup.len))
  let index = event.loadedLookup[pick]
  if index < 0 or int(index) >= event.sounds.len:
    return false
  item = event.sounds[index]
  true

proc add(self: var SoundRepository, name: string, event: SoundEvent) {.impl: "soundrepository_add".} =
  threadMutexLock(addr self.mutex)
  if name notin self.events:
    self.events[name] = event
  threadMutexUnlock(addr self.mutex)

proc clearEventMap(self: var SoundRepository) {.impl: "soundrepository_clearEventMap".} =
  threadMutexLock(addr self.mutex)
  self.events.clear()
  threadMutexUnlock(addr self.mutex)
