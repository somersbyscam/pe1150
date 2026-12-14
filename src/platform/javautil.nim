import api

var
  javaVM: pointer
  activityObject: pointer
  xblInviteJson: string

proc setVM(T: typedesc[JavaUtil], vm: pointer) {.impl: "javautil_setVM".} =
  javaVM = vm

proc getVM(T: typedesc[JavaUtil]): pointer {.impl: "javautil_getVM".} =
  javaVM

proc setActivityObject(T: typedesc[JavaUtil], activity: pointer) {.impl: "javautil_setActivityObject".} =
  activityObject = activity

proc getActivityObject(T: typedesc[JavaUtil]): pointer {.impl: "javautil_getActivityObject".} =
  activityObject

proc setXblInviteJson(T: typedesc[JavaUtil], json: string) {.impl: "javautil_setXblInviteJson".} =
  xblInviteJson = json

proc getXblInviteJson(T: typedesc[JavaUtil]): string {.impl: "javautil_getXblInviteJson".} =
  xblInviteJson
