import api
import game/components/componentstypes

proc bindAlways*(): bool {.raises: [].} = true

proc bindAlwaysAt*(index: int32): bool {.raises: [].} = true

proc bindingHash*(name: string): StringHash = initStringHash(name)

proc lookupContainerName*(name: ContainerEnumName): string = ContainerModel.ContainerEnumNameMap[name]

proc makeAutoPlaceItem*(name: ContainerEnumName, flag: bool): AutoPlaceItem =
  construct(result, ContainerModel.ContainerEnumNameMap[name], flag)

proc propStringOf(json: JsonValue, name: string, default: string): string =
  if not json.isNull() and json.isObject():
    let member = json[name]
    if member.isString():
      return member.asString("")
  default

proc propIntOf(json: JsonValue, name: string, default: int32): int32 =
  if not json.isNull() and json.isObject():
    let member = json[name]
    if member.isInt() or member.isUInt():
      return member.asInt(0)
  default

proc propBoolOf(json: JsonValue, name: string, default: bool): bool =
  if not json.isNull() and json.isObject():
    let member = json[name]
    if member.isBool():
      return member.asBool(false)
  default

proc propString*(bag: UIPropertyBag, name: string, default: string = ""): string =
  propStringOf(bag.bag.json, name, default)

proc propInt*(bag: UIPropertyBag, name: string, default: int32 = 0): int32 =
  propIntOf(bag.bag.json, name, default)

proc propBool*(bag: UIPropertyBag, name: string, default: bool = false): bool =
  propBoolOf(bag.bag.json, name, default)

proc textEditBag*(data: var TextEditScreenEventData): UIPropertyBag {.raises: [].} =
  cast[UIPropertyBag](data.properties)

proc textEditMode*(data: var TextEditScreenEventData): int32 {.raises: [].} =
  data.unk10

proc pointerHeldReleased*(data: var PointerHeldScreenEventData): bool {.raises: [].} =
  data.moved

proc rawInputFields*(data: var RawInputScreenEventData): tuple[key: int32, kind: int8, pressed: bool, mapped: bool] {.raises: [].} =
  (data.id, cast[int8](data.inputType), data.state == 1, data.unk6)

proc toggleFields*(data: var ToggleChangeEventData): tuple[index: int32, state: bool] {.raises: [].} =
  (data.index, data.state)
