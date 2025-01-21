import 'dart:collection';

class Artist {
  int idArtist = 0;
  String? artistName;
  List<Album> albums = [];
  LinkedHashMap<String, Album> albumsMap = LinkedHashMap();
  int? idCover;

  Map<String, Object?> toMap() {
    return {
//      "idArtist": idArtist,
      "artistName": artistName,
      "idCover": idCover,
    };
  }

  static List<String> getCreate() {
    return [
      "CREATE TABLE IF NOT EXISTS artists (idArtist INTEGER PRIMARY KEY, artistName TEXT, idCover INTEGER);",
      "CREATE INDEX IF NOT EXISTS artists_idcover ON artists(idCover);",
    ];
  }
}

class Album {
  int idAlbum = 0;
  String? albumName;
  int? idArtist;
  List<Song> songs = [];
  int? idCover;

  Map<String, Object?> toMap() {
    return {
//      "idAlbum": idAlbum,
      "albumName": albumName,
      "idArtist": idArtist,
      "idCover": idCover,
    };
  }

  static List<String> getCreate() {
    return [
      "CREATE TABLE IF NOT EXISTS albums (idAlbum INTEGER PRIMARY KEY, albumName TEXT, idArtist INTEGER, idCover INTEGER);",
      "CREATE INDEX IF NOT EXISTS albums_idartist ON albums(idArtist);",
      "CREATE INDEX IF NOT EXISTS albums_idcover ON albums(idCover);",
    ];
  }
}

class Song {
  int idSong = 0;
  String? songName;
  int? idArtist;
  int? idAlbum;
  String? path;
  int? trackNumber;
  bool founded = true;
  int? idCover;

  Map<String, Object?> toMap() {
    return {
//      "idSong": idSong,
      "songName": songName,
      "idArtist": idArtist,
      "idAlbum": idAlbum,
      "path": path,
      "trackNumber": trackNumber,
      "founded": founded ? 1 : 0,
      "idCover": idCover,
    };
  }

  static List<String> getCreate() {
    return [
      "CREATE TABLE IF NOT EXISTS songs (idSong INTEGER PRIMARY KEY, songName TEXT, idArtist INTEGER, idAlbum INTEGER, path INTEGER, trackNumber INTEGER, idCover INTEGER, founded INTEGER);",
      "CREATE INDEX IF NOT EXISTS songs_idartist ON songs(idArtist);",
      "CREATE INDEX IF NOT EXISTS songs_idalbum ON songs(idAlbum);",
      "CREATE INDEX IF NOT EXISTS songs_idcover ON songs(idCover);",
      "CREATE INDEX IF NOT EXISTS songs_founded ON songs(founded);",
      "CREATE INDEX IF NOT EXISTS songs_path ON songs(path);",
    ];
  }
}

class Cover {
  int idCover = 0;
  String? path;
  String? hash;

  Map<String, Object?> toMap() {
    return {
//      "idCover": idCover,
      "path": path,
      "hash": hash,
    };
  }

  static List<String> getCreate() {
    return [
      "CREATE TABLE IF NOT EXISTS covers (idCover INTEGER PRIMARY KEY, path TEXT, hash TEXT);",
      "CREATE INDEX IF NOT EXISTS covers_hash ON covers(hash);",
    ];
  }
}
