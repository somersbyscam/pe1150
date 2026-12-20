#include <sys/file.h>
#include <fcntl.h>
#include <SDL2/SDL.h>
#include <GLES3/gl3.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

extern unsigned char *stbi_load(const char *, int *, int *, int *, int);
extern void stbi_image_free(void *);

static SDL_Window *window;
static SDL_GLContext context;
static int width, height, logicalWidth, logicalHeight;
static int captured, focused;
static int inbox = -1, owner = -1;
static struct sockaddr_un endpoint;
static SDL_GameController *pads[8];
static SDL_JoystickID padIds[8];

typedef struct {
    int kind, code, down, repeat, x, y;
    char text[4096];
} GameEvent;

enum {
    KEY = 1, TEXT, MOVE, DELTA, BUTTON, WHEEL, FOCUS, MINIMIZE, CLOSE, DROP, LEAVE, TOUCH,
    PAD_DEVICE, PAD_BUTTON, PAD_AXIS
};

static int openPad(int index) {
    if (!SDL_IsGameController(index)) return -1;
    SDL_GameController *pad = SDL_GameControllerOpen(index);
    if (!pad) return -1;
    SDL_JoystickID id = SDL_JoystickInstanceID(SDL_GameControllerGetJoystick(pad));
    for (int i = 0; i < 8; i++) {
        if (pads[i] && padIds[i] == id) { SDL_GameControllerClose(pad); return -1; }
    }
    for (int i = 0; i < 8; i++) {
        if (!pads[i]) { pads[i] = pad; padIds[i] = id; return (int)id; }
    }
    SDL_GameControllerClose(pad);
    return -1;
}

static int closePad(SDL_JoystickID id) {
    for (int i = 0; i < 8; i++) {
        if (pads[i] && padIds[i] == id) {
            SDL_GameControllerClose(pads[i]);
            pads[i] = NULL;
            return (int)id;
        }
    }
    return -1;
}

static int padButton(Uint8 button) {
    switch (button) {
        case SDL_CONTROLLER_BUTTON_A: return 0;
        case SDL_CONTROLLER_BUTTON_B: return 1;
        case SDL_CONTROLLER_BUTTON_X: return 2;
        case SDL_CONTROLLER_BUTTON_Y: return 3;
        case SDL_CONTROLLER_BUTTON_DPAD_UP: return 4;
        case SDL_CONTROLLER_BUTTON_DPAD_DOWN: return 5;
        case SDL_CONTROLLER_BUTTON_DPAD_LEFT: return 6;
        case SDL_CONTROLLER_BUTTON_DPAD_RIGHT: return 7;
        case SDL_CONTROLLER_BUTTON_LEFTSTICK: return 8;
        case SDL_CONTROLLER_BUTTON_RIGHTSTICK: return 9;
        case SDL_CONTROLLER_BUTTON_LEFTSHOULDER: return 10;
        case SDL_CONTROLLER_BUTTON_RIGHTSHOULDER: return 11;
        case SDL_CONTROLLER_BUTTON_BACK: return 12;
        case SDL_CONTROLLER_BUTTON_START: return 13;
        default: return -1;
    }
}

static int keycode(SDL_Scancode key) {
    if (key >= SDL_SCANCODE_A && key <= SDL_SCANCODE_Z) return 'A' + key - SDL_SCANCODE_A;
    if (key >= SDL_SCANCODE_1 && key <= SDL_SCANCODE_9) return '1' + key - SDL_SCANCODE_1;
    if (key >= SDL_SCANCODE_F1 && key <= SDL_SCANCODE_F12) return 112 + key - SDL_SCANCODE_F1;
    if (key >= SDL_SCANCODE_KP_1 && key <= SDL_SCANCODE_KP_9) return 97 + key - SDL_SCANCODE_KP_1;
    switch (key) {
        case SDL_SCANCODE_0: return '0';
        case SDL_SCANCODE_KP_0: return 96;
        case SDL_SCANCODE_BACKSPACE: return 8;
        case SDL_SCANCODE_TAB: return 9;
        case SDL_SCANCODE_RETURN: case SDL_SCANCODE_KP_ENTER: return 13;
        case SDL_SCANCODE_LSHIFT: case SDL_SCANCODE_RSHIFT: return 16;
        case SDL_SCANCODE_LCTRL: case SDL_SCANCODE_RCTRL: return 17;
        case SDL_SCANCODE_LALT: case SDL_SCANCODE_RALT: return 18;
        case SDL_SCANCODE_PAUSE: return 19;
        case SDL_SCANCODE_CAPSLOCK: return 20;
        case SDL_SCANCODE_ESCAPE: return 27;
        case SDL_SCANCODE_SPACE: return 32;
        case SDL_SCANCODE_PAGEUP: return 33;
        case SDL_SCANCODE_PAGEDOWN: return 34;
        case SDL_SCANCODE_END: return 35;
        case SDL_SCANCODE_HOME: return 36;
        case SDL_SCANCODE_LEFT: return 37;
        case SDL_SCANCODE_UP: return 38;
        case SDL_SCANCODE_RIGHT: return 39;
        case SDL_SCANCODE_DOWN: return 40;
        case SDL_SCANCODE_INSERT: return 45;
        case SDL_SCANCODE_DELETE: return 46;
        case SDL_SCANCODE_KP_MULTIPLY: return 106;
        case SDL_SCANCODE_KP_PLUS: return 107;
        case SDL_SCANCODE_KP_MINUS: return 109;
        case SDL_SCANCODE_KP_PERIOD: return 110;
        case SDL_SCANCODE_KP_DIVIDE: return 111;
        case SDL_SCANCODE_SEMICOLON: return 186;
        case SDL_SCANCODE_EQUALS: return 187;
        case SDL_SCANCODE_COMMA: return 188;
        case SDL_SCANCODE_MINUS: return 189;
        case SDL_SCANCODE_PERIOD: return 190;
        case SDL_SCANCODE_SLASH: return 191;
        case SDL_SCANCODE_GRAVE: return 192;
        case SDL_SCANCODE_LEFTBRACKET: return 219;
        case SDL_SCANCODE_BACKSLASH: return 220;
        case SDL_SCANCODE_RIGHTBRACKET: return 221;
        case SDL_SCANCODE_APOSTROPHE: return 222;
        default: return 0;
    }
}

void gameSize(int *w, int *h, int *dpi) {
    SDL_GetWindowSize(window, &logicalWidth, &logicalHeight);
    SDL_GL_GetDrawableSize(window, &width, &height);
    *w = width;
    *h = height;
    *dpi = logicalWidth ? 96 * width / logicalWidth : 96;
}

static int openWindow(const char *driver, const char *title) {
    if (SDL_VideoInit(driver)) return 0;
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 2);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
    SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);
    // match the multisample color buffer
    SDL_GL_SetAttribute(SDL_GL_RED_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_GREEN_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_BLUE_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_ALPHA_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);
    SDL_GL_SetAttribute(SDL_GL_STENCIL_SIZE, 8);
    window = SDL_CreateWindow(title, SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, 1280, 720,
                              SDL_WINDOW_OPENGL | SDL_WINDOW_RESIZABLE | SDL_WINDOW_ALLOW_HIGHDPI);
    if (window) context = SDL_GL_CreateContext(window);
    if (context) return 1;
    if (window) SDL_DestroyWindow(window);
    window = NULL;
    SDL_VideoQuit();
    return 0;
}

const char *gameOpen(const char *driver, const char *title, const char *icon) {
    SDL_SetHint(SDL_HINT_VIDEO_X11_FORCE_EGL, "1");
    SDL_SetHint(SDL_HINT_TOUCH_MOUSE_EVENTS, "0");
    SDL_SetHint(SDL_HINT_MOUSE_TOUCH_EVENTS, "0");
    SDL_SetHint(SDL_HINT_MOUSE_RELATIVE_MODE_WARP, "0");
    SDL_SetHint(SDL_HINT_IME_SHOW_UI, "1");
    SDL_SetHint("SDL_VIDEO_WAYLAND_WMCLASS", "synonim");
    SDL_SetHint("SDL_VIDEO_X11_WMCLASS", "synonim");
    if (SDL_Init(SDL_INIT_EVENTS | SDL_INIT_GAMECONTROLLER)) {
        if (SDL_Init(SDL_INIT_EVENTS)) return SDL_GetError();
    }
    if (!*driver) driver = SDL_getenv("SDL_VIDEODRIVER");
    if (driver && *driver) {
        if (!openWindow(driver, title)) return SDL_GetError();
    } else if ((!getenv("WAYLAND_DISPLAY") || !openWindow("wayland", title)) &&
               !openWindow("x11", title)) return SDL_GetError();
    SDL_SetWindowMinimumSize(window, 320, 240);
    int w, h, n;
    unsigned char *pixels = stbi_load(icon, &w, &h, &n, 4);
    if (pixels) {
        SDL_Surface *surface = SDL_CreateRGBSurfaceWithFormatFrom(pixels, w, h, 32, w*4, SDL_PIXELFORMAT_RGBA32);
        if (surface) {
            SDL_SetWindowIcon(window, surface);
            SDL_FreeSurface(surface);
        }
        stbi_image_free(pixels);
    }
    SDL_StopTextInput();
    focused = (SDL_GetWindowFlags(window) & SDL_WINDOW_INPUT_FOCUS) != 0;
    return NULL;
}

const char *gameDriver(void) { return SDL_GetCurrentVideoDriver(); }
const char *gameRenderer(void) { return (const char *)glGetString(GL_RENDERER); }
void gamePresent(void) { SDL_GL_SwapWindow(window); }
void gameTitle(const char *title) { SDL_SetWindowTitle(window, title); }
void gameResize(int w, int h) { if (w > 0 && h > 0) SDL_SetWindowSize(window, w, h); }
void gameFullscreen(int enabled) { SDL_SetWindowFullscreen(window, enabled ? SDL_WINDOW_FULLSCREEN_DESKTOP : 0); }
void gameText(int enabled) { if (enabled) SDL_StartTextInput(); else SDL_StopTextInput(); }
void gameCapture(int enabled) {
    captured = enabled;
    SDL_SetRelativeMouseMode(enabled && focused ? SDL_TRUE : SDL_FALSE);
}

static int scaleX(int x) { return logicalWidth ? x * width / logicalWidth : x; }
static int scaleY(int y) { return logicalHeight ? y * height / logicalHeight : y; }

int gamePoll(GameEvent *out) {
    SDL_Event event;
    memset(out, 0, sizeof(*out));
    while (SDL_PollEvent(&event)) {
        switch (event.type) {
        case SDL_QUIT: out->kind = CLOSE; return 1;
        case SDL_WINDOWEVENT:
            switch (event.window.event) {
            case SDL_WINDOWEVENT_CLOSE: out->kind = CLOSE; return 1;
            case SDL_WINDOWEVENT_LEAVE: out->kind = LEAVE; return 1;
            case SDL_WINDOWEVENT_FOCUS_GAINED:
            case SDL_WINDOWEVENT_FOCUS_LOST:
                out->kind = FOCUS;
                out->down = focused = event.window.event == SDL_WINDOWEVENT_FOCUS_GAINED;
                gameCapture(captured);
                return 1;
            case SDL_WINDOWEVENT_MINIMIZED:
            case SDL_WINDOWEVENT_RESTORED:
                out->kind = MINIMIZE;
                out->down = event.window.event == SDL_WINDOWEVENT_MINIMIZED;
                return 1;
            default: continue;
            }
        case SDL_KEYDOWN: case SDL_KEYUP:
            out->kind = KEY;
            out->code = keycode(event.key.keysym.scancode);
            out->down = event.type == SDL_KEYDOWN;
            out->repeat = event.key.repeat;
            out->x = (event.key.keysym.mod & KMOD_CTRL) != 0;
            return 1;
        case SDL_TEXTINPUT:
            out->kind = TEXT;
            SDL_strlcpy(out->text, event.text.text, sizeof(out->text));
            return 1;
        case SDL_MOUSEMOTION:
            out->kind = captured ? DELTA : MOVE;
            out->x = captured ? event.motion.xrel : scaleX(event.motion.x);
            out->y = captured ? event.motion.yrel : scaleY(event.motion.y);
            return 1;
        case SDL_MOUSEBUTTONDOWN: case SDL_MOUSEBUTTONUP:
            out->kind = BUTTON;
            out->code = event.button.button == SDL_BUTTON_RIGHT ? 2 :
                        event.button.button == SDL_BUTTON_MIDDLE ? 3 : event.button.button;
            out->x = scaleX(event.button.x);
            out->y = scaleY(event.button.y);
            out->down = event.type == SDL_MOUSEBUTTONDOWN;
            return 1;
        case SDL_MOUSEWHEEL:
            out->kind = WHEEL;
            out->code = event.wheel.y * (event.wheel.direction == SDL_MOUSEWHEEL_FLIPPED ? -120 : 120);
            return 1;
        case SDL_DROPFILE:
            out->kind = DROP;
            SDL_strlcpy(out->text, event.drop.file, sizeof(out->text));
            SDL_free(event.drop.file);
            return 1;
        case SDL_FINGERDOWN: case SDL_FINGERUP: case SDL_FINGERMOTION:
            out->kind = TOUCH;
            out->code = (int)(event.tfinger.fingerId & 0x7fffffff);
            out->down = event.type == SDL_FINGERDOWN ? 0 : event.type == SDL_FINGERUP ? 1 : 2;
            out->x = event.tfinger.x * width;
            out->y = event.tfinger.y * height;
            return 1;
        case SDL_CONTROLLERDEVICEADDED: {
            int id = openPad(event.cdevice.which);
            if (id < 0) continue;
            out->kind = PAD_DEVICE;
            out->code = id + 1;
            out->down = 1;
            return 1;
        }
        case SDL_CONTROLLERDEVICEREMOVED: {
            int id = closePad(event.cdevice.which);
            if (id < 0) continue;
            out->kind = PAD_DEVICE;
            out->code = id + 1;
            out->down = 0;
            return 1;
        }
        case SDL_CONTROLLERBUTTONDOWN: case SDL_CONTROLLERBUTTONUP: {
            int btn = padButton(event.cbutton.button);
            if (btn < 0) continue;
            out->kind = PAD_BUTTON;
            out->x = (int)event.cbutton.which + 1;
            out->code = btn;
            out->down = event.type == SDL_CONTROLLERBUTTONDOWN;
            return 1;
        }
        case SDL_CONTROLLERAXISMOTION:
            out->kind = PAD_AXIS;
            out->x = (int)event.caxis.which + 1;
            out->code = event.caxis.axis;
            out->y = event.caxis.value;
            return 1;
        default: continue;
        }
    }
    if (inbox >= 0 && recv(inbox, out->text, sizeof(out->text)-1, MSG_DONTWAIT) > 0) {
        out->kind = DROP;
        SDL_RaiseWindow(window);
        return 1;
    }
    return 0;
}

int gameInbox(const char *dir) {
    if (!dir || !*dir) return 0;
    endpoint.sun_family = AF_UNIX;
    if (snprintf(endpoint.sun_path, sizeof(endpoint.sun_path), "%s/import.sock", dir) >= sizeof(endpoint.sun_path)) return 0;
    int fd = socket(AF_UNIX, SOCK_DGRAM | SOCK_CLOEXEC | SOCK_NONBLOCK, 0);
    if (fd < 0) return 0;
    int lock = open(dir, O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    if (lock < 0) { close(fd); return 0; }
    if (!flock(lock, LOCK_EX | LOCK_NB)) {
        unlink(endpoint.sun_path);
        if (bind(fd, (struct sockaddr *)&endpoint, sizeof(endpoint))) {
            close(fd);
            close(lock);
            return 0;
        }
        owner = lock;
        inbox = fd;
        return 0;
    }
    close(lock);
    if (!connect(fd, (struct sockaddr *)&endpoint, sizeof(endpoint))) {
        inbox = fd;
        return 1;
    }
    close(fd);
    return 0;
}

int gameSend(const char *path) {
    size_t n = strlen(path);
    return n < 4096 && send(inbox, path, n, MSG_NOSIGNAL) == (ssize_t)n;
}

void gameClose(void) {
    for (int i = 0; i < 8; i++) {
        if (pads[i]) { SDL_GameControllerClose(pads[i]); pads[i] = NULL; }
    }
    if (inbox >= 0) {
        close(inbox);
        if (owner >= 0) { unlink(endpoint.sun_path); close(owner); }
    }
    if (context) SDL_GL_DeleteContext(context);
    if (window) SDL_DestroyWindow(window);
    SDL_Quit();
}
