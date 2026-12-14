import api

proc read(T: typedesc[NbtIo], input: IDataInput): CompoundTag {.impl: "nbtio_read".} =
  var name = ""
  let tag = Tag.readNamedTag(input, name)
  if tag != nil and tag.getId() == tagCompound:
    result = CompoundTag(tag)
