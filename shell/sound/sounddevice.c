#define MA_NO_DECODING
#define MA_NO_ENCODING
#define MA_NO_GENERATION
#define MA_NO_RESOURCE_MANAGER
#define MA_NO_NODE_GRAPH
#define MA_NO_ENGINE
#define MINIAUDIO_IMPLEMENTATION
#include "miniaudio.h"

typedef void (*nb_sound_render)(void* user, float* frames, unsigned int count);

typedef struct nb_sound_device {
    ma_context context;
    ma_device device;
    nb_sound_render render;
    void* user;
} nb_sound_device;

static void nb_sound_callback(ma_device* device, void* output, const void* input, ma_uint32 count) {
    nb_sound_device* self = (nb_sound_device*)device->pUserData;
    (void)input;
    self->render(self->user, (float*)output, count);
}

nb_sound_device* nb_sound_open(int silent, unsigned int rate, nb_sound_render render, void* user) {
    nb_sound_device* self = (nb_sound_device*)calloc(1, sizeof(*self));
    ma_backend quiet[1];
    int attempt;
    if (self == NULL) return NULL;
    quiet[0] = ma_backend_null;
    self->render = render;
    self->user = user;
    for (attempt = silent ? 1 : 0; attempt < 2; attempt++) {
        ma_device_config config;
        if (ma_context_init(attempt ? quiet : NULL, attempt ? 1 : 0, NULL, &self->context) != MA_SUCCESS) continue;
        config = ma_device_config_init(ma_device_type_playback);
        config.playback.format = ma_format_f32;
        config.playback.channels = 2;
        config.sampleRate = rate;
        config.periodSizeInMilliseconds = 10;
        config.noClip = MA_TRUE;
        config.dataCallback = nb_sound_callback;
        config.pUserData = self;
        if (ma_device_init(&self->context, &config, &self->device) == MA_SUCCESS) {
            if (ma_device_start(&self->device) == MA_SUCCESS) return self;
            ma_device_uninit(&self->device);
        }
        ma_context_uninit(&self->context);
    }
    free(self);
    return NULL;
}

const char* nb_sound_backend(nb_sound_device* self) {
    return ma_get_backend_name(self->context.backend);
}

void nb_sound_pause(nb_sound_device* self, int paused) {
    if (paused) ma_device_stop(&self->device);
    else ma_device_start(&self->device);
}

void nb_sound_close(nb_sound_device* self) {
    ma_device_uninit(&self->device);
    ma_context_uninit(&self->context);
    free(self);
}


unsigned long long nb_sound_clock(void) {
    static ma_timer timer;
    static int ready = 0;
    if (!ready) { ma_timer_init(&timer); ready = 1; }
    return (unsigned long long)(ma_timer_get_time_in_seconds(&timer) * 1000000000.0);
}
