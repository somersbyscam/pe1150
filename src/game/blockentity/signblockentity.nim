import api
import game/blockentity/blockentitycontainer
import game/components/componentstypes
import core/util/jsontext

proc construct(self: SignBlockEntity, pos: BlockPos) {.impl: "signblockentity_construct".} =
  construct(BlockEntity(self), betSign, pos, "Sign")
  self.messages = ["", "", "", ""]
  self.selectedLine = -1
  self.editable = true
  self.rendererId = BlockEntityRendererId(2)

proc save(self: SignBlockEntity, tag: CompoundTag): bool {.impl: "signblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putString("Text1", self.messages[0])
  tag.putString("Text2", self.messages[1])
  tag.putString("Text3", self.messages[2])
  tag.putString("Text4", self.messages[3])
  true

proc load(self: SignBlockEntity, tag: CompoundTag) {.impl: "signblockentity_load".} =
  self.editable = false
  BlockEntity_load(self, tag)
  for i in 0 ..< 4:
    self.messages[i] = tag.getString("Text" & $(i + 1))
    let text = self.messages[i]
    if text.len != 0 and text[0] == '{' and text[text.len - 1] == '}':
      var root = jsonNull()
      if jsonParse(text, root, true) and not root.isNull:

        self.setMessage(mget(root, "text").asString(text), int32(i))

proc setMessage(self: SignBlockEntity, message: string, line: int32) {.impl: "signblockentity_setMessage".} =
  var text = message
  let newline = text.find('\n')
  if newline != -1:
    text.setLen(newline)
  self.messages[line] = text

proc getUpdatePacket(self: SignBlockEntity, region: BlockSource): Packet {.impl: "signblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: SignBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "signblockentity_onUpdatePacket".} =
  self.load(tag)

proc getShadowRadius(self: SignBlockEntity, region: BlockSource): float32 {.impl: "signblockentity_getShadowRadius".} =
  if region.getBlock(self.position).isType(Block.mSign): 0.2'f32 else: 0.0'f32

proc onChanged(self: SignBlockEntity, region: BlockSource) {.impl: "signblockentity_onChanged".} =
  if not region.getLevel2().isClientSide():
    discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)

proc getMessage(self: SignBlockEntity, line: int32): string {.impl: "signblockentity_getMessage".} =
  self.messages[line]

proc getSelectedLine(self: SignBlockEntity): int32 {.impl: "signblockentity_getSelectedLine".} =
  self.selectedLine

proc setSelectedLine(self: SignBlockEntity, line: int32) {.impl: "signblockentity_setSelectedLine".} =
  self.selectedLine = line

proc isEditable(self: SignBlockEntity): bool {.impl: "signblockentity_isEditable".} =
  self.editable

proc setEditable(self: SignBlockEntity, editable: bool) {.impl: "signblockentity_setEditable".} =
  self.editable = editable

proc destruct(self: SignBlockEntity) {.impl: "signblockentity_destruct".} =
  self.messages = ["", "", "", ""]
  BlockEntity_destruct(self)
