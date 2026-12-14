import api
import game/entity/entitydatautil

proc construct(self: var NpcComponent, entity: Entity) {.impl: "npccomponent_construct".} =
  self.entity = entity
  if not self.entity.entityData.hasData(0x28):
    self.entity.entityData.defineString(0x28, "")
  else:
    self.entity.entityData.setString(0x28, "")
  if not self.entity.entityData.hasData(0x2a):
    self.entity.entityData.defineString(0x2a, "")
  else:
    self.entity.entityData.setString(0x2a, "")
  self.entity.setNameTag("NPC")

proc initFromDefinition(T: typedesc[NpcComponent]) {.impl: "npccomponent_initFromDefinition".} = discard

proc readAdditionalSaveData(self: var NpcComponent, tag: CompoundTag) {.impl: "npccomponent_readAdditionalSaveData".} =
  if tag.contains(NpcComponent.NAME_TAG):
    self.entity.setNameTag(tag.getString(NpcComponent.NAME_TAG))
  if tag.contains(NpcComponent.INTERACTIVE_TAG):
    self.entity.entityData.setString(0x28, tag.getString(NpcComponent.INTERACTIVE_TAG))
  if tag.contains(NpcComponent.URL_TAG):
    self.entity.entityData.setString(0x2a, tag.getString(NpcComponent.URL_TAG))

proc addAdditionalSaveData(self: var NpcComponent, tag: CompoundTag) {.impl: "npccomponent_addAdditionalSaveData".} =
  tag.putString(NpcComponent.NAME_TAG, self.entity.getNameTag())
  let text = self.entity.entityData.getString(0x28)
  if text.len != 0:
    tag.putString(NpcComponent.INTERACTIVE_TAG, text)
  let link = self.entity.entityData.getString(0x2a)
  if link.len != 0:
    tag.putString(NpcComponent.URL_TAG, link)

proc getName(self: NpcComponent): string {.impl: "npccomponent_getName".} = self.entity.getNameTag()

proc getInteractiveText(self: NpcComponent): string {.impl: "npccomponent_getInteractiveText".} = self.entity.entityData.getString(0x28)

proc getHyperLink(self: NpcComponent): string {.impl: "npccomponent_getHyperLink".} = self.entity.entityData.getString(0x2a)

proc getInteraction(self: var NpcComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "npccomponent_getInteraction".} =
  if interaction.shouldCapture():
    let comp = addr self
    interaction.capture(proc () {.closure, raises: [].} =
      player.openNpcInteractScreen(comp.entity))
  interaction.setInteractText("action.interact.talk")
  true

proc setName(self: var NpcComponent, name: string, send: bool) {.impl: "npccomponent_setName".} =
  if not send and self.entity.getLevel().isClientSide():
    self.entity.setNameTag(name)
    self.sendChangedPacket()
    return
  self.entity.setNameTag(name)

proc sendChangedPacket(self: var NpcComponent) {.impl: "npccomponent_sendChangedPacket".} =
  let packet = SetEntityDataPacket(unk4: 2, unk8: 1, runtimeId: self.entity.getRuntimeID(), items: self.entity.getEntityData().packDirty())
  self.entity.getLevel().getPacketSender().send(packet)

proc setInteractiveText(self: var NpcComponent, text: string, send: bool) {.impl: "npccomponent_setInteractiveText".} =
  if not send and self.entity.getLevel().isClientSide():
    self.entity.entityData.setString(0x28, text)
    self.sendChangedPacket()
    return
  self.entity.entityData.setString(0x28, text)

proc setHyperLink(self: var NpcComponent, link: string, send: bool) {.impl: "npccomponent_setHyperLink".} =
  if not send and self.entity.getLevel().isClientSide():
    self.entity.entityData.setString(0x2a, link)
    self.sendChangedPacket()
    return
  self.entity.entityData.setString(0x2a, link)
