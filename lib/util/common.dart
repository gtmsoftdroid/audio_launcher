import 'dart:collection';
import 'dart:io';

import 'package:audiolauncher/model/model.dart';
import 'package:audiotags/audiotags.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

final List<String> audioExtensions = [".mp3", ".m4a", ".ogg", ".flac", ".alac", ".aac", ".wav"];
final List<String> imageExtensions = [".bmp", ".jpg", ".jpeg", ".png", ".tiff", ".webp", ".gif"];

(int, List<String>) getAllFilesByType(List<FileSystemEntity> files, List<String> extensions, String? pathSearched) {
  List<String> paths = [];
  int currentIndex = -1;
  for (var f in files) {
    String path = f.path;
    for (int i = 0; i < extensions.length; i++) {
      if (path.toLowerCase().endsWith(extensions[i])) {
        paths.add(path);
        if (pathSearched != null && path == pathSearched) {
          currentIndex = paths.length - 1;
        }
        break;
      }
    }
  }
  return (currentIndex, paths);
}

(List<Directory>, List<File>) getSortedFilesAndDirectoriesWithExtension(Directory directory, List<String> extensions) {
  if (!directory.existsSync()) {
    return ([], []);
  }
  List<FileSystemEntity> entities = [];

  try {
    entities = directory.listSync(); //.sort((file1, file2) => file1.toString().compareTo(file2.toString()));
  } catch (e) {
    print(e);
  }

  entities.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
  Iterable<FileSystemEntity> directoriesIterable = entities.whereType<Directory>();
  Iterable<FileSystemEntity> filesIterable = entities.whereType<File>();

  List<Directory> directories = directoriesIterable.map((d) => Directory(d.path)).toList();
  List<File> files = [];

  for (FileSystemEntity fse in filesIterable) {
    for (int i = 0; i < extensions.length; i++) {
      if (fse.path.toLowerCase().endsWith(extensions[i])) {
        files.add(File(fse.path));
      }
    }
  }

  return (directories, files);
}

Future<List<Artist>> getAudioInfoFromFiles(List<File> files) async {
  LinkedHashMap<String, Artist> artists = LinkedHashMap();

  for (File f in files) {
    Tag? tag = await AudioTags.read(f.path);
    if (tag != null) {
      String artistName = tag.albumArtist ?? tag.trackArtist ?? "Unknown";
      Artist? artist;

      if (artists.containsKey(artistName.toLowerCase())) {
        artist = artists[artistName.toLowerCase()];
      } else {
        artist = Artist();
        artist.artistName = artistName;
        artists[artistName.toLowerCase()] = artist;
      }

      String albumName = tag.album ?? "Unknown";
      Album? album;
      if (artist!.albumsMap.containsKey(albumName.toLowerCase())) {
        album = artist.albumsMap[albumName.toLowerCase()];
      } else {
        album = Album();
        album.albumName = albumName;
        artist.albumsMap[albumName.toLowerCase()] = album;
      }

      Song song = Song();
      song.path = f.path;
      song.songName = tag.title ?? basename(f.path);
      song.trackNumber = tag.trackNumber;
      song.founded = true;

      album!.songs.add(song);
    }
  }

  artists.forEach((k, artist) => artist.albums = artist.albumsMap.values.toList());

  return artists.values.toList();
}

Future<String?> getExternalSdCardPath() async {
  try {
    List<Directory>? extDirectories = await getExternalStorageDirectories();
    if (extDirectories != null) {
      List<String> dirs = extDirectories[1].toString().split('/');
      String rebuiltPath = '/' + dirs[1] + '/' + dirs[2];
      //print("rebuilt path: " + rebuiltPath);
      return rebuiltPath;
    }
  } catch (e) {}
  return null;
}
