#ifndef DAYO_MPV_OPTION_MAPPER_H
#define DAYO_MPV_OPTION_MAPPER_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

int dayo_format_http_header(const char *name, const char *value,
                            char *output, size_t output_size);

int dayo_escape_track_url(const char *url, char *output, size_t output_size);

#ifdef __cplusplus
}
#endif

#endif
