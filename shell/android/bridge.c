#include <jni.h>
#include <stdlib.h>
#include <string.h>

#define GAME(name) Java_org_synonim_client_GameActivity_##name
#define ACTION(name, call) JNIEXPORT void JNICALL GAME(name)(JNIEnv *env, jobject self) { call(); }

void NimMain(void);
void synStart(const char *, const char *, const char *, const char *, const char *, const char *, int, int, int);
void synResize(int, int, int);
void synLost(void);
int synFrame(void);
int synNetworkTick(void);
void synPause(void);
void synResume(void);
void synFocus(int);
void synTrim(void);
void synStop(void);
void synTouch(int, int, int, int);
void synKey(int, int);
void synGamepadDevice(int, int, int);
void synGamepadKey(int, int, int);
void synGamepadMotion(int, float, float, float, float, float, float, float, float);
int synImport(const char *, const char *);
void synEdit(const char *, int);
void synStorageResult(int);
void synImageResult(const char *);

static JavaVM *vm;
static jobject activity;
static jmethodID keyboard, pickImage;
static jmethodID hasStorageAccess, requestStorage, checkStorage;

int synPickImage(void) {
    JNIEnv *env;
    if (!activity || !pickImage || (*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK) return 0;
    (*env)->CallVoidMethod(env, activity, pickImage);
    if (!(*env)->ExceptionCheck(env)) return 1;
    (*env)->ExceptionClear(env);
    return 0;
}

JNIEXPORT void JNICALL GAME(imageResult)(JNIEnv *env, jobject self, jstring path) {
    const char *file = path ? (*env)->GetStringUTFChars(env, path, NULL) : NULL;
    if (path && !file) return;
    synImageResult(file);
    if (file) (*env)->ReleaseStringUTFChars(env, path, file);
}

int synStorageAccess(int request) {
    JNIEnv *env;
    if (!activity || (*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK) return -1;
    if ((*env)->CallBooleanMethod(env, activity, hasStorageAccess))
        return (*env)->CallBooleanMethod(env, activity, checkStorage) ? 1 : -1;
    if (!request) return -1;
    (*env)->CallVoidMethod(env, activity, requestStorage);
    return 0;
}

JNIEXPORT void JNICALL GAME(storageResult)(JNIEnv *env, jobject self, jboolean granted) {
    synStorageResult(granted != 0);
}

void synKeyboard(int mode, const char *text, int limit, int flags) {
    JNIEnv *env;
    if (!activity || (*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK) return;
    jsize n = text ? strlen(text) : 0;
    jbyteArray bytes = (*env)->NewByteArray(env, n);
    if (!bytes) return;
    if (n) (*env)->SetByteArrayRegion(env, bytes, 0, n, (const jbyte *)text);
    (*env)->CallVoidMethod(env, activity, keyboard, mode, bytes, limit, flags);
    (*env)->DeleteLocalRef(env, bytes);
}

JNIEXPORT void JNICALL GAME(start)(JNIEnv *env, jobject self, jstring root, jstring external, jstring data,
                                    jstring region, jstring package, jstring model, jint w, jint h, jint dpi) {
    if (!vm) {
        (*env)->GetJavaVM(env, &vm);
        NimMain();
    }
    activity = (*env)->NewGlobalRef(env, self);
    jclass cls = (*env)->GetObjectClass(env, self);
    keyboard = (*env)->GetMethodID(env, cls, "keyboard", "(I[BII)V");
    pickImage = (*env)->GetMethodID(env, cls, "pickImage", "()V");
    hasStorageAccess = (*env)->GetMethodID(env, cls, "hasStorageAccess", "()Z");
    requestStorage = (*env)->GetMethodID(env, cls, "requestStorage", "()V");
    checkStorage = (*env)->GetMethodID(env, cls, "checkStorage", "()Z");
    (*env)->DeleteLocalRef(env, cls);
    const char *profile = (*env)->GetStringUTFChars(env, root, NULL);
    const char *storage = (*env)->GetStringUTFChars(env, external, NULL);
    const char *assets = (*env)->GetStringUTFChars(env, data, NULL);
    const char *locale = (*env)->GetStringUTFChars(env, region, NULL);
    const char *id = (*env)->GetStringUTFChars(env, package, NULL);
    const char *device = (*env)->GetStringUTFChars(env, model, NULL);
    if (profile && storage && assets && locale && id && device && keyboard)
        synStart(profile, storage, assets, locale, id, device, w, h, dpi);
    if (device) (*env)->ReleaseStringUTFChars(env, model, device);
    if (id) (*env)->ReleaseStringUTFChars(env, package, id);
    if (locale) (*env)->ReleaseStringUTFChars(env, region, locale);
    if (assets) (*env)->ReleaseStringUTFChars(env, data, assets);
    if (storage) (*env)->ReleaseStringUTFChars(env, external, storage);
    if (profile) (*env)->ReleaseStringUTFChars(env, root, profile);
}

JNIEXPORT void JNICALL GAME(stop)(JNIEnv *env, jobject self) {
    synStop();
    (*env)->DeleteGlobalRef(env, activity);
    activity = NULL;
}
JNIEXPORT void JNICALL GAME(resize)(JNIEnv *env, jobject self, jint w, jint h, jint dpi) {
    synResize(w, h, dpi);
}
JNIEXPORT jint JNICALL GAME(frame)(JNIEnv *env, jobject self) {
    return synFrame();
}
JNIEXPORT jboolean JNICALL GAME(networkTick)(JNIEnv *env, jobject self) {
    return synNetworkTick() != 0;
}
JNIEXPORT void JNICALL GAME(focus)(JNIEnv *env, jobject self, jboolean focused) {
    synFocus(focused);
}
JNIEXPORT void JNICALL GAME(touch)(JNIEnv *env, jobject self, jint id, jint action, jint x, jint y) {
    synTouch(id, action, x, y);
}
JNIEXPORT void JNICALL GAME(key)(JNIEnv *env, jobject self, jint code, jboolean down) {
    synKey(code, down);
}
JNIEXPORT void JNICALL GAME(gamepadDevice)(JNIEnv *env, jobject self, jint id, jboolean connected, jboolean crete) {
    synGamepadDevice(id, connected, crete);
}
JNIEXPORT void JNICALL GAME(gamepadKey)(JNIEnv *env, jobject self, jint id, jint code, jboolean down) {
    synGamepadKey(id, code, down);
}
JNIEXPORT void JNICALL GAME(gamepadMotion)(JNIEnv *env, jobject self, jint id,
                                           jfloat lx, jfloat ly, jfloat rx, jfloat ry,
                                           jfloat lt, jfloat rt, jfloat hx, jfloat hy) {
    synGamepadMotion(id, lx, ly, rx, ry, lt, rt, hx, hy);
}
JNIEXPORT void JNICALL GAME(edit)(JNIEnv *env, jobject self, jbyteArray data, jint caret) {
    if (!data) {
        synEdit(NULL, caret);
        return;
    }
    jsize n = (*env)->GetArrayLength(env, data);
    char *text = malloc((size_t)n + 1);
    if (!text) return;
    (*env)->GetByteArrayRegion(env, data, 0, n, (jbyte *)text);
    text[n] = 0;
    synEdit(text, caret);
    free(text);
}

ACTION(lost, synLost)
ACTION(pauseGame, synPause)
ACTION(resumeGame, synResume)
ACTION(trim, synTrim)

int synKeyboardHeight(void) {
    JNIEnv *env;
    if (!activity || (*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK) return 0;
    jclass cls = (*env)->GetObjectClass(env, activity);
    jfieldID height = (*env)->GetFieldID(env, cls, "keyboardHeight", "I");
    (*env)->DeleteLocalRef(env, cls);
    return (*env)->GetIntField(env, activity, height);
}

JNIEXPORT jboolean JNICALL GAME(importFile)(JNIEnv *env, jobject self, jstring path, jbyteArray name) {
    jsize size = (*env)->GetArrayLength(env, name);
    if (size > 1024) return JNI_FALSE;
    char text[1025];
    (*env)->GetByteArrayRegion(env, name, 0, size, (jbyte *)text);
    text[size] = 0;
    const char *file = (*env)->GetStringUTFChars(env, path, NULL);
    if (!file) return JNI_FALSE;
    int accepted = synImport(file, text);
    (*env)->ReleaseStringUTFChars(env, path, file);
    return accepted != 0;
}
