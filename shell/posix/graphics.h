#pragma once
#include <GLES3/gl3.h>
#ifdef __ANDROID__
#include <android/log.h>
#define shaderError(...) __android_log_print(ANDROID_LOG_ERROR, "synonim", __VA_ARGS__)
#else
#include <stdio.h>
#define shaderError(...) fprintf(stderr, __VA_ARGS__)
static inline void gameShaderSource(GLuint shader, GLsizei count, char **lines, const GLint *lengths) {
    glShaderSource(shader, count, (const GLchar *const *)lines, lengths);
}
#define glShaderSource gameShaderSource
#endif

static void compileGameShader(GLuint shader) {
    GLint ok = 0;
    glCompileShader(shader);
    glGetShaderiv(shader, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[2048] = {0};
        glGetShaderInfoLog(shader, sizeof(log), NULL, log);
        shaderError("shader %u failed %s", shader, log);
    }
}

static void linkGameProgram(GLuint program) {
    GLint ok = 0;
    glLinkProgram(program);
    glGetProgramiv(program, GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[2048] = {0};
        glGetProgramInfoLog(program, sizeof(log), NULL, log);
        shaderError("program %u failed %s", program, log);
    }
}

#define glCompileShader compileGameShader
#define glLinkProgram linkGameProgram
