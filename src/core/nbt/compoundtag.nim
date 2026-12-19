import api
import tagdepth

proc find(self: CompoundTag, name: string): Tag =
  self.tags.getOrDefault(name)

proc setTag(self: CompoundTag, name: string, tag: Tag) =
  self.tags[name] = tag

proc construct(self: CompoundTag) {.impl: "compoundtag_construct".} =
  construct(Tag(self), "")
  self.name = ""
  self.tags.clear()

proc construct(self: CompoundTag, name: string) {.impl: "compoundtag_constructV2".} =
  construct(Tag(self), name)
  self.name = name
  self.tags.clear()

proc construct(self: CompoundTag, other: CompoundTag) {.impl: "compoundtag_constructV3".} =
  let name = other.getName()
  construct(Tag(self), name)
  self.name = name
  self.tags = move(other.tags)

proc assign(self: CompoundTag, other: CompoundTag): CompoundTag {.impl: "compoundtag_assign".} =
  self.setName(other.getName())
  self.tags = move(other.tags)
  self

proc destruct(self: CompoundTag) {.impl: "compoundtag_destruct".} =
  discard

proc write(self: CompoundTag, output: IDataOutput) {.impl: "compoundtag_write".} =
  for key, tag in self.tags:
    Tag.writeNamedTag(key, tag, output)
  output.writeByte(0)

proc load(self: CompoundTag, input: IDataInput) {.impl: "compoundtag_load".} =
  self.tags.clear()
  # deeper nesting than any real data would overflow the stack
  if nesting >= maxNesting: return
  inc nesting
  defer: dec nesting
  var name = ""
  while true:
    let tag = Tag.readNamedTag(input, name)
    if tag == nil or tag.getId() == tagEnd:
      return
    self.setTag(name, tag)

proc getAllTags(self: CompoundTag, res: var seq[Tag]) {.impl: "compoundtag_getAllTags".} =
  for tag in self.tags.values:
    res.add(tag)

proc getId(self: CompoundTag): TagType {.impl: "compoundtag_getId".} =
  tagCompound

proc put(self: CompoundTag, name: string, tag: Tag) {.impl: "compoundtag_put".} =
  tag.setName(name)
  self.setTag(name, tag)

proc putByte(self: CompoundTag, name: string, value: uint8) {.impl: "compoundtag_putByte".} =
  self.setTag(name, newByteTag(name, value))

proc putShort(self: CompoundTag, name: string, value: int16) {.impl: "compoundtag_putShort".} =
  self.setTag(name, newShortTag(name, value))

proc putInt(self: CompoundTag, name: string, value: int32) {.impl: "compoundtag_putInt".} =
  self.setTag(name, newIntTag(name, value))

proc putInt64(self: CompoundTag, name: string, value: int64) {.impl: "compoundtag_putInt64".} =
  self.setTag(name, newInt64Tag(name, value))

proc putFloat(self: CompoundTag, name: string, value: float32) {.impl: "compoundtag_putFloat".} =
  self.setTag(name, newFloatTag(name, value))

proc putDouble(self: CompoundTag, name: string, value: float32) {.impl: "compoundtag_putDouble".} =
  self.setTag(name, newDoubleTag(name, float64(value)))

proc putString(self: CompoundTag, name: string, value: string) {.impl: "compoundtag_putString".} =
  self.setTag(name, newStringTag(name, value))

proc putByteArray(self: CompoundTag, name: string, value: TagMemoryChunk) {.impl: "compoundtag_putByteArray".} =
  self.setTag(name, newByteArrayTag(name, value))

proc putCompound(self: CompoundTag, name: string, tag: CompoundTag) {.impl: "compoundtag_putCompound".} =
  tag.setName(name)
  self.setTag(name, tag)

proc putBoolean(self: CompoundTag, name: string, value: bool) {.impl: "compoundtag_putBoolean".} =
  self.setTag(name, newByteTag(name, uint8(value)))

proc get(self: CompoundTag, name: string): Tag {.impl: "compoundtag_get".} =
  self.find(name)

proc contains(self: CompoundTag, name: string): bool {.impl: "compoundtag_contains".} =
  self.tags.contains(name)

proc contains(self: CompoundTag, name: string, kind: TagType): bool {.impl: "compoundtag_containsV2".} =
  let tag = self.find(name)
  tag != nil and tag.getId() == kind

proc getByte(self: CompoundTag, name: string): uint8 {.impl: "compoundtag_getByte".} =
  if self.contains(name, tagByte):
    result = ByteTag(self.find(name)).data

proc getShort(self: CompoundTag, name: string): int16 {.impl: "compoundtag_getShort".} =
  if self.contains(name, tagShort):
    result = ShortTag(self.find(name)).data

proc getInt(self: CompoundTag, name: string): int32 {.impl: "compoundtag_getInt".} =
  if self.contains(name, tagInt):
    result = IntTag(self.find(name)).data

proc getInt64(self: CompoundTag, name: string): int64 {.impl: "compoundtag_getInt64".} =
  if self.contains(name, tagInt64):
    result = Int64Tag(self.find(name)).data

proc getFloat(self: CompoundTag, name: string): float32 {.impl: "compoundtag_getFloat".} =
  if self.contains(name, tagFloat):
    result = FloatTag(self.find(name)).data

proc getDouble(self: CompoundTag, name: string): float64 {.impl: "compoundtag_getDouble".} =
  if self.contains(name, tagDouble):
    result = DoubleTag(self.find(name)).data

proc getString(self: CompoundTag, name: string): string {.impl: "compoundtag_getString".} =
  if self.contains(name, tagString):
    result = StringTag(self.find(name)).data

proc getByteArray(self: CompoundTag, name: string): TagMemoryChunk {.impl: "compoundtag_getByteArray".} =
  if self.contains(name, tagByteArray):
    result = ByteArrayTag(self.find(name)).data

proc getIntArray(self: CompoundTag, name: string): TagMemoryChunk {.impl: "compoundtag_getIntArray".} =
  if self.contains(name, tagIntArray):
    result = IntArrayTag(self.find(name)).data

proc getCompound(self: CompoundTag, name: string): CompoundTag {.impl: "compoundtag_getCompound".} =
  if self.contains(name, tagCompound):
    result = CompoundTag(self.find(name))

proc getList(self: CompoundTag, name: string): ListTag {.impl: "compoundtag_getList".} =
  if self.contains(name, tagList):
    result = ListTag(self.find(name))

proc getBoolean(self: CompoundTag, name: string): bool {.impl: "compoundtag_getBoolean".} =
  self.getByte(name) != 0

proc toString(self: CompoundTag): string {.impl: "compoundtag_toString".} =
  $self.tags.len & " entries"

proc print(self: CompoundTag, prefix: string, stream: var PrintStream) {.impl: "compoundtag_print".} =
  Tag_print(self, prefix, stream)
  let inner = prefix & "   "
  for tag in self.tags.values:
    tag.print(inner, stream)

proc isEmpty(self: CompoundTag): bool {.impl: "compoundtag_isEmpty".} =
  self.tags.len == 0

proc copy(self: CompoundTag): Tag {.impl: "compoundtag_copy".} =
  self.clone()

proc clone(self: CompoundTag): CompoundTag {.impl: "compoundtag_clone".} =
  result = newCompoundTag(self.getName())
  for key, tag in self.tags:
    result.put(key, tag.copy())

proc equals(self: CompoundTag, other: Tag): bool {.impl: "compoundtag_equals".} =
  if not Tag_equals(self, other):
    return false
  let o = CompoundTag(other)
  if self.tags.len != o.tags.len:
    return false
  var mine: seq[(string, Tag)]
  for key, tag in self.tags:
    mine.add((key, tag))
  var i = 0
  for key, tag in o.tags:
    if mine[i][0] != key:
      return false
    if not mine[i][1].equals(tag):
      return false
    inc i
  true

proc rawView(self: CompoundTag): SortedMap[string, Tag] {.impl: "compoundtag_rawView".} =
  self.tags

proc remove(self: CompoundTag, name: string) {.impl: "compoundtag_remove".} =
  self.tags.del(name)

proc safeRemove(self: CompoundTag, name: string): bool {.impl: "compoundtag_safeRemove".} =
  self.tags.del(name)
