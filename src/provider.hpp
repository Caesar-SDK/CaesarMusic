#pragma once
#include "music_quality.hpp"
#include <cstdint>
#include <memory>
#include <string>
#include <vector>

namespace music {
struct Track {
    std::string id, title, artist, album, cover;
    int duration = 0; // seconds
    std::string media; // optional file media MID; not necessarily the song MID
    std::string songId; // numeric song ID for comment threads, not a MID
    double gainDb=0, peak=0; // optional QQ track loudness; neutral when absent
    std::string albumMid, artistMid; // album and first credited artist, if supplied
};
struct Playlist {
    std::string id, title, cover, creator, description;
    int count = 0;
    bool owned = false;
    bool discovered = false; // public square item; unlike the user's saved list
};
struct CatalogDetail {
    Playlist info;
    std::vector<Track> tracks;
};
struct Comment {
    std::string id, name, avatar, content;
    std::int64_t timestamp = 0; // Unix seconds
    int likes = 0;
};
struct CommentPage {
    std::vector<Comment> hot, latest;
    int total = 0;
    std::string next; // opaque; empty at end. Use only with this track.
};
struct Account { std::string id, name, avatar; };
struct Login {
    std::vector<unsigned char> png;
    std::string status;
    bool done = false, expired = false;
};

// Blocking methods: dispatch network calls off the UI thread. Copies share
// their own login state. Only profile metadata is exposed to the UI.
class Provider {
public:
    explicit Provider(std::string baseUrl = "http://127.0.0.1:3200");
    Account account() const;
    Account refreshAccountProfile() const;
    Login beginLogin();
    Login pollLogin();
    void cancelLogin();
    // Permanent cooperative shutdown; never removes persisted credentials.
    void cancelPending() noexcept;
    void logout();
    std::vector<Track> recommend() const;
    // Public catalogue. Charts use raw topId (not a playlist ID);
    // creator contains the update label for these entries only.
    std::vector<Playlist> charts() const;
    std::vector<Track> chartTracks(const std::string& id) const;
    std::vector<Playlist> discoverPlaylists() const;
    std::vector<Track> liked() const;
    // Explicit heart-button action only. Throws if QQ did not confirm the result.
    void setLiked(const Track& track, bool liked) const;
    // Signed-in user's library, in server order. "Liked" has its own view.
    std::vector<Playlist> createdPlaylists() const;
    std::vector<Playlist> savedPlaylists() const;
    // Authenticated playlist edits, following a user action only.
    Playlist createPlaylist(const std::string& title) const;
    void renamePlaylist(const Playlist&, const std::string& title) const;
    void deletePlaylist(const Playlist&) const;
    void addToPlaylist(const Playlist&, const std::vector<Track>&) const;
    void removeFromPlaylist(const Playlist&, const std::vector<Track>&) const;
    void unfavoritePlaylist(const Playlist&) const;
    // Also opens public playlists returned by discoverPlaylists().
    std::vector<Track> playlistTracks(const Playlist& playlist) const;
    // Public read only, even after login. First page includes hot comments.
    CommentPage comments(const Track& track, const std::string& cursor = {}) const;
    std::vector<Track> search(const std::string& query) const;
    // Albums/artists reuse Playlist's card metadata. id is a QQ MID, never
    // a numeric playlist ID. Use the matching detail method to open one.
    std::vector<Playlist> searchAlbums(const std::string& query) const;
    std::vector<Playlist> searchArtists(const std::string& query) const;
    CatalogDetail albumDetail(const std::string& mid) const;
    CatalogDetail artistDetail(const std::string& mid) const; // 50 most popular songs
    std::vector<Playlist> artistAlbums(const std::string& mid) const;
    // Personal radio (one 15-song batch) and purchases require a QQ login.
    std::vector<Track> personalFM() const;
    std::vector<Track> purchasedSongs() const;
    std::vector<Playlist> purchasedAlbums() const;
    PlaybackStream playStream(const Track& track, std::string_view preferred = "exhigh") const;
    std::string playUrl(const Track& track) const;
    std::string lyric(const Track& track) const;
private:
    struct State;
    std::shared_ptr<State> state_;
};

// Pure parser tests; no HTTP, login or persisted storage access.
bool ProviderFixtureTests();
}
