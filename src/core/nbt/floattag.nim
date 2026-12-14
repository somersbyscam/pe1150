import api
import core/util/coreutiltext

proc construct(self: FloatTag, name: string) {.impl: "floattag_construct".} =
  construct(Tag(self), name)

proc construct(self: FloatTag, name: string, data: float32) {.impl: "floattag_constructV2".} =
  construct(Tag(self), name)
  self.data = data

proc write(self: FloatTag, output: IDataOutput) {.impl: "floattag_write".} =
  output.writeFloat(self.data)

proc load(self: FloatTag, input: IDataInput) {.impl: "floattag_load".} =
  self.data = input.readFloat()

proc getId(self: FloatTag): TagType {.impl: "floattag_getId".} =
  tagFloat

proc toString(self: FloatTag): string {.impl: "floattag_toString".} =
  streamFloat(self.data)

proc copy(self: FloatTag): Tag {.impl: "floattag_copy".} =
  newFloatTag(self.getName(), self.data)

func unorderedOrEqual(a, b: float32): bool =
  zfEq(a, b) or a != a or b != b

proc equals(self: FloatTag, other: Tag): bool {.impl: "floattag_equals".} =
  Tag_equals(self, other) and unorderedOrEqual(self.data, FloatTag(other).data)

proc destruct(self: FloatTag) {.impl: "floattag_destruct".} =
  discard
