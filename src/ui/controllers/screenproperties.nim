import api
import game/components/componentstypes

template containerName*(e: ContainerEnumName): string =
  ContainerModel.ContainerEnumNameMap[e]

proc autoPlaceItem*(e: ContainerEnumName, flag: bool): AutoPlaceItem =
  AutoPlaceItem(name: containerName(e), unk4: flag)

proc getString*(json: JsonValue, name: string, default: string): string =
  if not json.isNull() and json.isObject():
    if json[name].isString():
      return json[name].asString()
  default

proc getString*(bag: UIPropertyBag, name: string, default: string): string =
  getString(bag.bag.json, name, default)

proc getInt*(json: JsonValue, name: string, default: int32): int32 =
  if not json.isNull() and json.isObject():
    if json[name].isInt() or json[name].isUInt():
      return json[name].asInt()
  default

proc getInt*(bag: UIPropertyBag, name: string, default: int32): int32 =
  getInt(bag.bag.json, name, default)

proc getBool*(json: JsonValue, name: string, default: bool): bool =
  if not json.isNull() and json.isObject():
    if json[name].isBool():
      return json[name].asBool()
  default

proc getBool*(bag: UIPropertyBag, name: string, default: bool): bool =
  getBool(bag.bag.json, name, default)

proc propertyBag*(data: TextEditScreenEventData): UIPropertyBag =
  cast[UIPropertyBag](data.properties)

template bindStringTo*(self: ScreenController, name: string, body: untyped) =
  self.bindString(initStringHash(name), (proc (): string {.closure, raises: [].} = body), (proc (): bool {.closure, raises: [].} = true))

template bindBoolTo*(self: ScreenController, name: string, body: untyped) =
  self.bindBool(initStringHash(name), (proc (): bool {.closure, raises: [].} = body), (proc (): bool {.closure, raises: [].} = true))

template bindIntTo*(self: ScreenController, name: string, body: untyped) =
  self.bindInt(initStringHash(name), (proc (): int32 {.closure, raises: [].} = body), (proc (): bool {.closure, raises: [].} = true))

template bindFloatTo*(self: ScreenController, name: string, body: untyped) =
  self.bindFloat(initStringHash(name), (proc (): float32 {.closure, raises: [].} = body), (proc (): bool {.closure, raises: [].} = true))

template bindColorTo*(self: ScreenController, name: string, body: untyped) =
  self.bindColor(initStringHash(name), (proc (): Color {.closure, raises: [].} = body), (proc (): bool {.closure, raises: [].} = true))

template bindGridSizeTo*(self: ScreenController, name: string, body: untyped) =
  self.bindGridSize(initStringHash(name), (proc (): (int32, int32) {.closure, raises: [].} = body), (proc (): bool {.closure, raises: [].} = true))

template bindStringForCollectionTo*(self: ScreenController, collection: string, name: string, body: untyped) =
  self.bindStringForCollection(initStringHash(collection), initStringHash(name), (proc (index {.inject.}: int32): string {.closure, raises: [].} = body), (proc (index: int32): bool {.closure, raises: [].} = true))

template bindBoolForCollectionTo*(self: ScreenController, collection: string, name: string, body: untyped) =
  self.bindBoolForCollection(initStringHash(collection), initStringHash(name), (proc (index {.inject.}: int32): bool {.closure, raises: [].} = body), (proc (index: int32): bool {.closure, raises: [].} = true))

template bindIntForCollectionTo*(self: ScreenController, collection: string, name: string, body: untyped) =
  self.bindIntForCollection(initStringHash(collection), initStringHash(name), (proc (index {.inject.}: int32): int32 {.closure, raises: [].} = body), (proc (index: int32): bool {.closure, raises: [].} = true))

template bindFloatForCollectionTo*(self: ScreenController, collection: string, name: string, body: untyped) =
  self.bindFloatForCollection(initStringHash(collection), initStringHash(name), (proc (index {.inject.}: int32): float32 {.closure, raises: [].} = body), (proc (index: int32): bool {.closure, raises: [].} = true))

template bindColorForCollectionTo*(self: ScreenController, collection: string, name: string, body: untyped) =
  self.bindColorForCollection(initStringHash(collection), initStringHash(name), (proc (index {.inject.}: int32): Color {.closure, raises: [].} = body), (proc (index: int32): bool {.closure, raises: [].} = true))

template bindStringForAnyCollectionTo*(self: ScreenController, name: string, body: untyped) =
  self.bindStringForAnyCollection(initStringHash(name), (proc (collection {.inject.}: string, index {.inject.}: int32): string {.closure, raises: [].} = body))

template bindBoolForAnyCollectionTo*(self: ScreenController, name: string, body: untyped) =
  self.bindBoolForAnyCollection(initStringHash(name), (proc (collection {.inject.}: string, index {.inject.}: int32): bool {.closure, raises: [].} = body))

template bindIntForAnyCollectionTo*(self: ScreenController, name: string, body: untyped) =
  self.bindIntForAnyCollection(initStringHash(name), (proc (collection {.inject.}: string, index {.inject.}: int32): int32 {.closure, raises: [].} = body))

template bindFloatForAnyCollectionTo*(self: ScreenController, name: string, body: untyped) =
  self.bindFloatForAnyCollection(initStringHash(name), (proc (collection {.inject.}: string, index {.inject.}: int32): float32 {.closure, raises: [].} = body))

template onButtonClick*(self: MinecraftScreenController, name: string, body: untyped) =
  self.registerButtonClickHandler(int16(self.getNameId(name)), (proc (bag {.inject.}: UIPropertyBag): UiViewRequest {.closure, raises: [].} = body))

template sh*(name: static string): uint32 =
  const value = initStringHash(name).hash
  value

proc setProp*(bag: UIPropertyBag, name: string, value: JsonValue) =
  bag.bag.changeVersion = bag.bag.changeVersion +% 1
  let slot = addr bag.bag.json.mget(name)
  slot[] = value
  bag.handlePropertyChangedNotifications(name, slot[], UIPropertyBagContextObject(0))

proc setProp*(bag: UIPropertyBag, name: string, value: bool) =
  setProp(bag, name, toJson(value))

proc setProp*(bag: UIPropertyBag, name: string, value: int32) =
  setProp(bag, name, toJson(value))

proc setProp*(bag: UIPropertyBag, name: string, value: float32) =
  setProp(bag, name, toJson(value))

proc setProp*(bag: UIPropertyBag, name: string, value: string) =
  setProp(bag, name, toJson(value))

proc setProp*(bag: UIPropertyBag, name: string, value: uint32) =
  setProp(bag, name, toJson(value))
