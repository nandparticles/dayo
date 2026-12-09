#include "mpv_option_mapper.h"

#include <assert.h>
#include <string.h>

int main(void) {
    char output[256];

    assert(dayo_format_http_header("Referer", "https://example.test/a",
                                   output, sizeof(output)) > 0);
    assert(strcmp(output, "Referer: https://example.test/a") == 0);

    assert(dayo_format_http_header("X-Test", "ok\r\nInjected",
                                   output, sizeof(output)) == -1);
    assert(dayo_format_http_header("Bad Header", "value",
                                   output, sizeof(output)) == -1);
    assert(dayo_format_http_header("Bad/Name", "value",
                                   output, sizeof(output)) == -1);
    assert(dayo_format_http_header("X^Valid-Token_1", "value",
                                   output, sizeof(output)) > 0);
    assert(strcmp(output, "X^Valid-Token_1: value") == 0);

    assert(dayo_escape_track_url("https://example.test/a b",
                                  output, sizeof(output)) > 0);
    assert(strcmp(output, "https://example.test/a b") == 0);

    assert(dayo_escape_track_url("https://example.test/a\\b'",
                                  output, sizeof(output)) > 0);
    assert(strcmp(output, "https://example.test/a\\\\b\\'") == 0);

    char in_place[64] = "track\\'url";
    const char expected_in_place[] = {
        't', 'r', 'a', 'c', 'k', '\\', '\\', '\\', '\'', 'u', 'r', 'l', '\0'
    };
    assert(dayo_escape_track_url(in_place, in_place, sizeof(in_place)) == 12);
    assert(strcmp(in_place, expected_in_place) == 0);

    assert(dayo_escape_track_url("https://example.test/a",
                                  output, 4) == -1);
    return 0;
}
