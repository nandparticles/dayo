package org.dayo.runtime.anime

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test

class MpvOptionMapperTest {
    @Test
    fun mapsHeadersUserAgentAndTracks() {
        val video = Video(
            videoUrl = "https://example.test/video.m3u8",
            videoTitle = "1080p",
            headers = mapOf(
                "User-Agent" to "Dayo/1",
                "Referer" to "https://example.test/",
            ),
            subtitleTracks = listOf(Track("https://example.test/sub.vtt", "en")),
            audioTracks = listOf(Track("https://example.test/audio.m3u8", "ja")),
            mpvArgs = listOf("demuxer-max-bytes" to "32MiB"),
        )

        val result = MpvOptionMapper.map(video)

        assertEquals("Dayo/1", result.userAgent)
        assertEquals(
            listOf("User-Agent: Dayo/1", "Referer: https://example.test/"),
            result.httpHeaderFields,
        )
        assertEquals(listOf("sub-add=https://example.test/sub.vtt"), result.subtitleTracks)
        assertEquals(listOf("audio-add=https://example.test/audio.m3u8"), result.audioTracks)
        assertEquals(mapOf("demuxer-max-bytes" to "32MiB"), result.mpvArgs)
    }

    @Test
    fun rejectsHeaderCrLfAndInvalidHeaderNames() {
        assertThrows(IllegalArgumentException::class.java) {
            MpvOptionMapper.map(
                Video(
                    videoUrl = "https://example.test/video.m3u8",
                    videoTitle = "1080p",
                    headers = mapOf("Referer" to "https://example.test/\r\nInjected"),
                ),
            )
        }

        assertThrows(IllegalArgumentException::class.java) {
            MpvOptionMapper.map(
                Video(
                    videoUrl = "https://example.test/video.m3u8",
                    videoTitle = "1080p",
                    headers = mapOf("Bad Header" to "value"),
                ),
            )
        }

        assertThrows(IllegalArgumentException::class.java) {
            MpvOptionMapper.map(
                Video(
                    videoUrl = "https://example.test/video.m3u8",
                    videoTitle = "1080p",
                    headers = mapOf("Bad/Name" to "value"),
                ),
            )
        }

        val validToken = MpvOptionMapper.map(
            Video(
                videoUrl = "https://example.test/video.m3u8",
                videoTitle = "1080p",
                headers = mapOf("X^Valid-Token_1" to "value"),
            ),
        )
        assertEquals(listOf("X^Valid-Token_1: value"), validToken.httpHeaderFields)
    }

    @Test
    fun escapesMpvTrackUrls() {
        val result = MpvOptionMapper.map(
            Video(
                videoUrl = "https://example.test/video.m3u8",
                videoTitle = "1080p",
                subtitleTracks = listOf(Track("https://example.test/a\\b'", "en")),
            ),
        )

        assertEquals(listOf("sub-add=https://example.test/a\\\\b\\'"), result.subtitleTracks)
    }
}
