import api

proc construct(self: AgentCommandComponent, entity: Entity) {.impl: "agentcommandcomponent_construct".} =
  self.entity = entity
  self.currentCommand = nil
  self.unk8 = 0

proc initFromDefinition(self: AgentCommandComponent) {.impl: "agentcommandcomponent_initFromDefinition".} =
  let yaw = self.entity.rot.y
  let half = if yaw == 0.0'f32: 0.0'f32 elif yaw < 0.0'f32: cast[float32](0xbf000000'u32) else: 0.5'f32
  let q = ftoi(half + cast[float32](0x3c360b61'u32) * yaw)
  self.entity.rot.y = float32((q mod 4) * 90)
  self.entity.rot.x = 0.0'f32

proc tick(self: AgentCommandComponent) {.impl: "agentcommandcomponent_tick".} =
  var n: int32
  if self.currentCommand == nil:
    if self.unk8 < 1:
      return
    n = self.unk8 - 1
  else:
    if not self.currentCommand.isDone():
      self.currentCommand.tick()
      return
    self.currentCommand.fireCommandDoneEvent()
    self.currentCommand = nil
    let scalar = cast[Agent](self.entity).getMoveSpeedScalar()
    n = ftoi(10.0'f32 / scalar)
  self.unk8 = n

proc addCommand(self: AgentCommandComponent, command: AgentCommandsCommand): bool {.impl: "agentcommandcomponent_addCommand".} =
  if self.currentCommand != nil and not self.currentCommand.isDone():
    return false
  self.currentCommand = command
  self.currentCommand.execute()
  true

proc hasCommand(self: AgentCommandComponent): bool {.impl: "agentcommandcomponent_hasCommand".} = self.currentCommand != nil or self.unk8 > 0

proc getEntity(self: AgentCommandComponent): Entity {.impl: "agentcommandcomponent_getEntity".} = self.entity
