import api

proc initTempEPtr*[T](): TempEPtr[T] =
  result.id = EntityUniqueID(id: -1)

proc invalidate*[T](self: var TempEPtr[T]) =
  self.entity = nil
  self.locked = false

proc unlock*[T](self: var TempEPtr[T]) =
  self.invalidate()

proc unset*[T](self: var TempEPtr[T]) =
  self.entity = nil
  self.id = EntityUniqueID(id: -1)
  self.locked = false
  if self.level != nil:

    self.level.unregisterTemporaryPointer(cast[ptr TickPtr](addr self)[])
  self.level = nil

proc set*[T](self: var TempEPtr[T], entity: T) =
  if cast[pointer](self.entity) == cast[pointer](entity):
    return
  if entity == nil or entity.level == nil:
    self.unset()
  else:

    self.id = entity.getUniqueID()
    self.level = entity.level
    self.level.registerTemporaryPointer(cast[ptr TickPtr](addr self)[])
    self.locked = false

proc lock*[T](self: var TempEPtr[T]): T =
  if not self.locked:
    if self.level != nil and self.id.id != -1:
      self.entity = cast[T](self.level.fetchEntity(self.id, false))
      if self.entity == nil:

        self.entity = cast[T](self.level.fetchEntity(self.id, false))
    self.locked = true
  self.entity

proc get*[T](self: var TempEPtr[T]): T =
  self.lock()

proc isSet*[T](self: TempEPtr[T]): bool =
  self.id.id != -1

proc destruct*[T](self: var TempEPtr[T]) =
  self.unset()
