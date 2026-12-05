#include "mpv_option_mapper.h"

#include <stdio.h>
#include <string.h>

int dayo_format_http_header(const char *name, const char *value,
                            char *output, size_t output_size) {
    if (name == NULL || value == NULL || output == NULL) {
        return -1;
    }
    if (name[0] == '\0') {
        return -1;
    }
    for (const char *cursor = name; *cursor != '\0'; ++cursor) {
        unsigned char byte = (unsigned char)*cursor;
        if (byte < 33 || byte > 126 || byte == ':') {
            return -1;
        }
    }
    for (const char *cursor = value; *cursor != '\0'; ++cursor) {
        if (*cursor == '\r' || *cursor == '\n' || *cursor == '\0') {
            return -1;
        }
    }

    int written = snprintf(output, output_size, "%s: %s", name, value);
    return written >= 0 && (size_t)written < output_size ? written : -1;
}

int dayo_escape_track_url(const char *url, char *output, size_t output_size) {
    if (url == NULL || output == NULL) {
        return -1;
    }
    size_t input_length = strlen(url);
    size_t needed = input_length;
    for (size_t i = 0; i < input_length; ++i) {
        if (url[i] == '\\' || url[i] == '\'') {
            ++needed;
        }
    }
    if (needed + 1 > output_size) {
        return -1;
    }

    size_t position = 0;
    for (size_t i = 0; i < input_length; ++i) {
        if (url[i] == '\\' || url[i] == '\'') {
            output[position++] = '\\';
        }
        output[position++] = url[i];
    }
    output[position] = '\0';
    return (int)position;
}
