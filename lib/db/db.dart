import 'dart:io';

import 'package:audiolauncher/model/model.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DB {
  static Future<Database>? database;

  static Future<void> _initDatabase() async {
    //WidgetsFlutterBinding.ensureInitialized();
    var f = File(join(await getDatabasesPath(), "audio_info.db"));
    if(f.existsSync()){
      f.deleteSync();
    }
    database = openDatabase(
      join(await getDatabasesPath(), "audio_info.db"),
      version: 1,
      onCreate: (db, version) {
        Artist.getCreate().forEach((sql) async {
          await db.execute(sql);
        });
        Album.getCreate().forEach((sql) async {
          await db.execute(sql);
        });
        Song.getCreate().forEach((sql) async {
          await db.execute(sql);
        });
        Cover.getCreate().forEach((sql) async {
          await db.execute(sql);
        });
      },
    );
  }

  static DB? _instance;

  static Future<DB> getInstance() async {
    if (_instance == null) {
      await _initDatabase();
      _instance = DB();
    }
    _instance ??= DB();
    return _instance!;
  }

  Future<void> saveSongs(List<Artist> artists) async {
    for (Artist newArtist in artists) {
      Artist artist = await findOrSaveArtist(newArtist);
      for (Album newAlbum in newArtist.albums) {
        newAlbum.idArtist = artist.idArtist;
        Album album = await findOrSaveAlbum(newAlbum);
        for (Song newSong in newAlbum.songs) {
          newSong.idAlbum = album.idAlbum;
          newSong.idArtist = artist.idArtist;
        }
        saveNewSongs(newAlbum.songs);
      }
    }
  }

  Future<List<Artist>> getArtists() async {
    var db = await database;

    List<Artist> artists = [];

    var artistsData = await db!.query(
      "artists",
      orderBy: "artistName",
    );

    for (var artistData in artistsData) {
      artists.add(_artistMapper(artistData));
    }

    return artists;
  }

  Future<List<Album>> getAlbums() async {
    var db = await database;

    List<Album> albums = [];

    var albumsData = await db!.query(
      "albums",
      orderBy: "albumName",
    );

    for (var albumData in albumsData) {
      albums.add(_albumMapper(albumData));
    }

    return albums;
  }

  Future<List<Album>> getAlbumsForArtist(int idArtist) async {
    var db = await database;

    List<Album> albums = [];

    var albumsData = await db!.query(
      "albums",
      where: "idArtist = ?",
      whereArgs: [idArtist],
      orderBy: "albumName",
    );

    for (var albumData in albumsData) {
      albums.add(_albumMapper(albumData));
    }

    return albums;
  }

  Future<void> markAllAsNotFound() async {
    var db = await database;

    db!.update(
      "songs",
      {"founded": 0},
    );
  }

  Future<void> removeNotFound() async {
    var db = await database;
    await db!.delete(
      "songs",
      where: "founded = ?",
      whereArgs: [0],
    );
  }

  Future<List<Song>> findSongsWithPaths(List<String> paths) async {
    var db = await database;

    List<Song> songs = [];

    var songsData = await db!.query(
      "songs",
      where: "path in (" + _generateParameterListQm(paths.length) + ")",
      whereArgs: paths,
    );

    for (var songData in songsData) {
      songs.add(_songMapper(songData));
    }

    return songs;
  }

  Future<void> markSongsAsFound(List<int> idsSongs) async {
    var db = await database;
    await db!.update(
      "songs",
      {"founded": 1},
      where: "idSong in (" + _generateParameterListQm(idsSongs.length) + ")",
      whereArgs: idsSongs,
    );
  }

  Future<void> saveNewSongs(List<Song> songs) async {
    var db = await database;

    db!.transaction((tnx) async {
      for (var song in songs) {
        await tnx.insert("songs", song.toMap());
      }
    });
  }

  Future<Album> findOrSaveAlbum(Album newAlbum) async {
    var db = await database;
    var albums = await db!.query(
      "albums",
      where: "idArtist = ? AND albumName = ? ",
      whereArgs: [newAlbum.idArtist, newAlbum.albumName],
    );
    if (albums.length > 0) {
      return _albumMapper(albums[0]);
    } else {
      await addNewAlbum(newAlbum);
      return newAlbum;
    }
  }

  Future<Artist> findOrSaveArtist(Artist newArtist) async {
    var db = await database;
    var artists = await db!.query(
      "artists",
      where: "artistName = ?",
      whereArgs: [newArtist.artistName],
    );
    if (artists.length > 0) {
      return _artistMapper(artists[0]);
    } else {
      await addNewArtist(newArtist);
      return newArtist;
    }
  }

  Future<Album> addNewAlbum(Album album) async {
    var db = await database;
    album.idAlbum = await db!.insert("albums", album.toMap());
    return album;
  }

  Future<Artist> addNewArtist(Artist artist) async {
    var db = await database;
    artist.idArtist = await db!.insert("artists", artist.toMap());
    return artist;
  }

  Song _songMapper(Map<String, Object?> songData) {
    Song s = Song();

    s.idSong = songData["idSong"] as int;
    s.songName = songData["songName"] as String?;
    s.idArtist = songData["idArtist"] as int?;
    s.idAlbum = songData["idAlbum"] as int?;
    s.path = songData["path"] as String?;
    s.trackNumber = songData["trackNumber"] as int?;
    var fd = songData["founded"] as int;
    s.founded = fd == 1;
    s.idCover = songData["idCover"] as int?;

    return s;
  }
}

Artist _artistMapper(Map<String, Object?> artistData) {
  Artist a = Artist();
  a.idArtist = artistData["idArtist"] as int;
  a.artistName = artistData["artistName"] as String?;
  a.idCover = artistData["idCover"] as int?;
  return a;
}

Album _albumMapper(Map<String, Object?> albumData) {
  Album a = Album();
  a.idAlbum = albumData["idAlbum"] as int;
  a.albumName = albumData["albumName"] as String?;
  a.idArtist = albumData["idArtist"] as int?;
  a.idCover = albumData["idCover"] as int?;
  return a;
}

Cover _coverMapper(Map<String, Object?> coverData) {
  Cover c = Cover();
  c.idCover = coverData["idCover"] as int;
  c.path = coverData["path"] as String?;
  c.hash = coverData["hash"] as String?;
  return c;
}

String _generateParameterListQm(int length) {
  String parameterList = "";
  for (int i = 0; i < length; i++) {
    if (i > 0) {
      parameterList += ", ";
    }
    parameterList += "?";
  }
  return parameterList;
}
