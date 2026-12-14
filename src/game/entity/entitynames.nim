import api

proc entityTypeToLocString(T: typedesc[GlobalScope], entityType: EntityType, rules: EntityTypeNamespaceRules): string {.impl: "entitynames_entityTypeToLocString".} =
  "entity." & GlobalScope.entityTypeToString(entityType, rules) & ".name"

proc entityTypeToString(T: typedesc[GlobalScope], entityType: EntityType, rules: EntityTypeNamespaceRules): string {.impl: "entitynames_entityTypeToString".} =
  if int32(entityType) != 1:
    for row in entityTypeMap:
      if row[0] == int32(entityType):
        return initEntityMapping(row[1], row[2]).getMappingName(rules)
  "unknown"

proc entityTypeIdWithoutCategories(T: typedesc[GlobalScope], t: EntityType, rules: EntityTypeNamespaceRules): string {.impl: "entitynames_entityTypeIdWithoutCategories".} =
  if int32(t) != 1:
    for e in entityTypeMap:
      if EntityClassTree.isOfType(EntityType(e[0]), t):
        return initEntityMapping(e[1], e[2]).getMappingName(rules)
  "unknown"

proc lookupActualEntityType(T: typedesc[GlobalScope], t: EntityType): EntityType {.impl: "entitynames_lookupActualEntityType".} =
  if int32(t) != 1:
    for e in entityTypeMap:
      if EntityClassTree.isOfType(EntityType(e[0]), t):
        return EntityType(e[0])
  EntityType(1)

proc entityTypeFromString(T: typedesc[GlobalScope], name: string): EntityType {.impl: "entitynames_entityTypeFromString".} =
  if name.len != 0 and name != "unknown":
    var sep = -1
    for i in 0 ..< name.len:
      if name[i] == ':':
        sep = i
        break
    let ns = if sep == -1: name else: name[0 ..< sep]
    let rest = Util.toLower(name[sep + 1 .. ^1])
    if sep == -1 or ns == "minecraft":
      for row in entityTypeMap:
        if row[1] == rest or row[2] == rest:
          return EntityType(row[0])
  EntityType(1)

proc entityTypeResolveAlias(T: typedesc[GlobalScope], name: string, rules: EntityTypeNamespaceRules): string {.impl: "entitynames_entityTypeResolveAlias".} =
  let t = GlobalScope.entityTypeFromString(name)
  if int32(t) != 1:
    for e in entityTypeMap:
      if e[0] == int32(t):
        return initEntityMapping(e[1], e[2]).getMappingName(rules)
  "unknown"
