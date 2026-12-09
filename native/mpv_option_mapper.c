#include "mpv_option_mapper.h"

#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static int is_http_token_char(unsigned char byte) {
    if ((byte >= '0' && byte <= '9') ||
        (byte >= 'A' && byte <= 'Z') ||
        (byte >= 'a' && byte <= 'z')) {
        return 1;
    }
    return strchr("!#$%&'*+-.^_`|~", byte) != NULL;
}

int dayo_format_http_header(const char *name, const char *value,
                            char *output, size_t output_size) {
    if (name == NULL || value == NULL || output == NULL) {
        return -1;
    }
    if (name[0] == '\0') {
        return -1;
    }
    for (const char *cursor = name; *cursor != '\0'; ++cursor) {
        if (!is_http_token_char((unsigned char)*cursor)) {
            return -1;
        }
    }
    for (const char *cursor = value; *cursor != '\0'; ++cursor) {
        if (*cursor == '\r' || *cursor == '\n') {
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
            if (needed == SIZE_MAX) {
                return -1;
            }
            ++needed;
        }
    }
    if (needed == SIZE_MAX || needed >= output_size || needed > INT_MAX) {
        return -1;
    }

    if (url == output) {
        size_t position = needed;
        output[position] = '\0';
        for (size_t i = input_length; i > 0; --i) {
            char byte = url[i - 1];
            output[--position] = byte;
            if (byte == '\\' || byte == '\'') {
                output[--position] = '\\';
            }
        }
        return (int)needed;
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
