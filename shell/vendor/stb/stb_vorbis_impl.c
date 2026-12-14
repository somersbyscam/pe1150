/* stb_vorbis 1.25 of https://github.com/nothings/stb (public domain or MIT), unchanged: the decoder of ogg vorbis
   files for the sounds and the music a pack brings as .ogg. the data comes from memory, never from a file */
#define STB_VORBIS_NO_STDIO
#include "stb_vorbis.c"

/* the format of an open decoder without its struct crossing into nim */
int nb_vorbis_format(stb_vorbis* f, int* channels, int* rate) {
    stb_vorbis_info info = stb_vorbis_get_info(f);
    *channels = info.channels;
    *rate = (int)info.sample_rate;
    return 1;
}
