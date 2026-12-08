package org.dayo.runtime.anime

data class MpvPlaybackOptions(
    val userAgent: String?,
    val httpHeaderFields: List<String>,
    val subtitleTracks: List<String>,
    val audioTracks: List<String>,
    val mpvArgs: Map<String, String>,
)

object MpvOptionMapper {
    fun map(video: Video): MpvPlaybackOptions {
        val headers = video.headers.map { (name, value) ->
            formatHeader(name, value)
        }
        val subAdd = video.subtitleTracks.map { track ->
            "sub-add=${escapeMpvValue(track.url)}"
        }
        val audioAdd = video.audioTracks.map { track ->
            "audio-add=${escapeMpvValue(track.url)}"
        }
        val userAgent = video.headers.entries
            .firstOrNull { it.key.equals("User-Agent", ignoreCase = true) }
            ?.value
            ?.takeIf(::safeHeaderValue)

        return MpvPlaybackOptions(
            userAgent = userAgent,
            httpHeaderFields = headers,
            subtitleTracks = subAdd,
            audioTracks = audioAdd,
            mpvArgs = video.mpvArgs.toMap(),
        )
    }

    private fun formatHeader(name: String, value: String): String {
        require(safeHeaderToken(name)) { "Invalid HTTP header name" }
        require(safeHeaderValue(value)) { "Invalid HTTP header value" }
        return "$name: $value"
    }

    private fun safeHeaderToken(value: String): Boolean =
        value.isNotEmpty() &&
            value.all {
                it in '0'..'9' ||
                    it in 'A'..'Z' ||
                    it in 'a'..'z' ||
                    it in "!#$%&'*+-.^_`|~"
            }

    private fun safeHeaderValue(value: String): Boolean =
        value.none { it == '\r' || it == '\n' || it == '\u0000' }

    private fun escapeMpvValue(value: String): String =
        value.replace("\\", "\\\\").replace("'", "\\'")
}
