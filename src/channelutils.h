#pragma once

#include <QString>

class QJsonObject;

// Shared channel/playlist helpers used by both SearchBackend and
// ChannelBackend. Kept in one place so normalization rules cannot drift.
namespace ChannelUtils {

QString stripTrailingSlash(QString s);
QString normalizeChannelUrl(const QString &query);
bool isChannelUrl(const QString &query);
QString channelVideosUrl(const QString &query);

// Absolute yt-dlp executable when found in PATH (avoids relying on bare
// `PATH` lookup at every QProcess::start call site).
QString ytdlpExecutable();
// Strict alias of isAllowedPlaybackTarget(), kept for existing callers:
// true only for a canonical 11-character video id or an http(s) URL on a
// YouTube host. Arbitrary schemeless strings are rejected.
bool isAllowedVideoUrl(const QString &idOrUrl);
// Strict validator for values that will be handed to yt-dlp or mpv as a
// playback target: either an http(s) URL on a YouTube host, or a canonical
// 11-character video id. Unlike isAllowedVideoUrl(), bare arbitrary strings
// are rejected. Use this at every new ingress point (mpv loadfile, MPRIS
// OpenUri, QML "Open in Browser").
bool isAllowedPlaybackTarget(const QString &target);
// Strict YouTube host check (exact or subdomain). Rejects
// youtube.com.evil.com and evil.com/?youtube.com which substring
// matching would wrongly allow.
bool isYouTubeHost(const QString &host);
// True only for an http(s) URL on a YouTube host. yt-dlp JSON is untrusted:
// channel_url/uploader_url fields must pass this before being used as the
// next fetch target or stored as a subscription key.
bool isAllowedChannelUrl(const QString &url);
// Conservative channel-id check for ids interpolated into YouTube URLs.
bool isPlausibleChannelId(const QString &id);
// Resolved stream URLs live on Google's CDN, not on a YouTube host, but they
// must still be http(s) with a host before being handed to a media player.
bool isAllowedStreamUrl(const QString &url);

QString cleanChannelName(const QString &url, const QString &handle);
QString pickBestThumbnail(const QJsonObject &obj);
QString pickVideoThumbnail(const QJsonObject &obj, const QString &videoId);
// Channel page HTML parsers (lightweight avatar/description/subscriber
// lookup — the flat-playlist JSON carries none of these). Each returns {}
// when the field is absent.
QString pickChannelAvatar(const QString &html);
QString pickChannelDescription(const QString &html);
QString pickChannelSubscriberText(const QString &html);
QString formatDuration(int secs);
QString formatCount(qint64 n);
// Upload timestamp from a yt-dlp flat-playlist entry: prefers `timestamp`,
// falls back to `release_timestamp`, then `upload_date` ("yyyyMMdd").
// Returns 0 when unknown.
qint64 parseVideoTimestamp(const QJsonObject &obj);
// Display date ("yyyy-MM-dd") derived from timestamp/upload_date fields.
QString formatUploadDate(const QJsonObject &obj, qint64 timestamp);

} // namespace ChannelUtils
