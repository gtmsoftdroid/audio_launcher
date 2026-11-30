import 'dart:io';

import 'package:audiolauncher/db/db.dart';
import 'package:audiolauncher/model/model.dart';
import 'package:audiolauncher/util/common.dart';

Future<void> getCollectionData(Function? postSync) async {
  List<Artist> artists = [];
  try {
  artists = await ((await DB.getInstance())).getArtists();  
  } catch (e) {    
  }
  
  List<Album> albums = [];
  try {
    albums= await (await DB.getInstance()).getAlbums();  
  } catch (e) {    
  }
  
  if (postSync != null) {
    postSync(artists, albums);
  }
}

Future<void> syncCollectionData(List<String> pathsToSearch, Function? postSync) async {
  await (await DB.getInstance()).markAllAsNotFound();
  //Buscar archivos y obtener metadata
  for (String path in pathsToSearch) {
    Directory directory = Directory(path);
    _processPath(directory);
  }
  (await DB.getInstance()).removeNotFound();

  //postfunction para actualizar la información
  getCollectionData(postSync);
}

void _processPath(Directory directory) {
  var (directories, files) = getSortedFilesAndDirectoriesWithExtension(directory, audioExtensions);
  if (files.isNotEmpty) {
    _processFiles(files);
  }
  if (directories.isNotEmpty) {
    for (Directory dir in directories) {
      _processPath(dir);
    }
  }
}

Future<void> _processFiles(List<File> files) async {
  List<File> newFiles = await getNotFilesInDb(files);
  List<Artist> artists = await getAudioInfoFromFiles(newFiles);
  (await DB.getInstance()).saveSongs(artists);
}

Future<List<File>> getNotFilesInDb(List<File> files) async {
  List<Song> songsFound = await (await DB.getInstance()).findSongsWithPaths(files.map((f) => f.path).toList());
  Set<String> pathsSet = songsFound.map((s) => s.path!).toSet();
  List<File> filesNotFound = [];
  for (File f in files) {
    if (!pathsSet.contains(f.path)) {
      filesNotFound.add(f);
    }
  }
  (await DB.getInstance()).markSongsAsFound(songsFound.map((s) => s.idAlbum!).toList());
  return filesNotFound;
}
