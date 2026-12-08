package org.dayo.runtime.anime

data class Track(
    val url: String,
    val lang: String,
)

data class Video(
    val videoUrl: String,
    val videoTitle: String,
    val resolution: Int? = null,
    val headers: Map<String, String> = emptyMap(),
    val preferred: Boolean = false,
    val subtitleTracks: List<Track> = emptyList(),
    val audioTracks: List<Track> = emptyList(),
    val mpvArgs: List<Pair<String, String>> = emptyList(),
)

data class Episode(
    val url: String,
    val name: String,
    val episodeNumber: Float = -1f,
    val fillermark: Boolean = false,
    val scanlator: String? = null,
)
