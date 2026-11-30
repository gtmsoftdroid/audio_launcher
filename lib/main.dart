import 'dart:convert';
import 'dart:io';

import 'package:audiolauncher/db/db.dart';
import 'package:audiolauncher/model/just_audio_common.dart';
import 'package:audiolauncher/model/model.dart';
import 'package:audiolauncher/services/sync-service.dart';
import 'package:audiolauncher/util/PrefUtil.dart';
import 'package:audiolauncher/util/common.dart';
import 'package:audiotags/audiotags.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hero_photo_viewer/flutter_hero_photo_viewer.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:installed_apps/app_info.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'services/audio_handler.dart';
import 'package:rxdart/rxdart.dart';
import 'package:path/path.dart' as path;
import "package:icon_file/icon_file.dart";
import 'package:open_app_file/open_app_file.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PrefUtil.init();

  if (Platform.isLinux) {
    sqfliteFfiInit();
  }
  databaseFactory = databaseFactoryFfi;
  runApp(const MyApp());
  //syncCollectionData((artists, albums){});
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Audio Launcher',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

List<String> mainPaths = [];

class _MyHomePageState extends State<MyHomePage> {
  List<AppInfo> _applications = [];
  final _player = AudioPlayer();
  String _currentFilesDir = "main";
  String _exploredPath = "";

  PermissionStatus? status;

  bool _isUpdatingColeccion = true;
  List<Artist> _artistsData = [];
  List<Album> _albumsData = [];
  final List<Song> _songsData = [];
  List _showingElements = [];

  Widget? _explorerPage;
  Widget? _applicationsPage;
  Widget? _musicColeccionPage;
  Widget? _settingsPage;

  int? _currentSelectedPage = 0;

  final bool _useButtonBar = false;
  final bool _showToast = false;
  List<String> _statePlaylist = [];

  Future<void> loadStorage() async {
    List<String> initialPaths = ["/storage/emulated/0"];

    String? externalSd = await getExternalSdCardPath();

    if (externalSd != null) {
      initialPaths.add(externalSd);
    }
    initialPaths.add("/storage/sdcard1");
    initialPaths.add("/");

    for (String pat in initialPaths) {
      print("testing path: " + pat);
      Directory d = Directory(pat);
      if (d.existsSync()) {
        print("existe " + pat);
        mainPaths.add(pat);
      } else {
        print("no existe " + pat);
      }

      // print("Obteniendo directorios de storage");

      // List<Directory>? listStorage = await getExternalStorageDirectories();

      // //Directory storageDir =  Directory("/storage");
      // //if (storageDir != null && storageDir.existsSync()) {
      // //List<FileSystemEntity> listStorage = storageDir.listSync();
      // if (listStorage != null) {
      //   print("Total de elementos de storage: " + listStorage.length.toString());
      //   for (Directory storageElement in listStorage) {
      //     String pathDir = storageElement.absolute.path;
      //     String name = path.basename(pathDir);
      //     print("sí es dir: " + pathDir);
      //     if (name != "emulated") {
      //       print("agregando no es emulated: " + pathDir);
      //       mainPaths.add(pathDir);
      //     } else {
      //       print("no agregando es emulated: " + pathDir);
      //     }
      //   }
      // }
      // } else {
      //   print("No existe /storage");
      // }
    }
  }

  bool _buttonsHandler(KeyEvent event) {
    var device = "${event.deviceType.label}(${event.deviceType.name})";
    var logicalKey = "${event.logicalKey.keyLabel}(${event.logicalKey.keyId})}";
    var physicalKey = "${event.physicalKey.usbHidUsage}";
    var char = event.character ?? "<null>";
    var runes = event.character == null ? "<null>" : event.character!.runes.string;
    if (_showToast) Fluttertoast.showToast(msg: "KeyPressed $event - $device - $logicalKey - $physicalKey - $char - $runes");

    if (event.logicalKey == LogicalKeyboardKey.goBack) {
      //Explorer page
      if (_currentSelectedPage == 1) {
        if (_currentFilesDir != "main") {
          String pathToMove = "main";

          if (!inMainPaths(_currentFilesDir)) {
            pathToMove = Directory(_currentFilesDir).parent.absolute.path;
          }

          setState(() {
            _currentFilesDir = pathToMove;
            if (_showToast) Fluttertoast.showToast(msg: "Going to $_currentFilesDir");
          });
        } else {
          if (_showToast) Fluttertoast.showToast(msg: "You are in top dir");
        }
      }
      return true;
    }

    /*
    if (HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.mediaTrackNext) || HardwareKeyboard.instance.isPhysicalKeyPressed(PhysicalKeyboardKey.mediaTrackNext)) {
      _player.seekToNext();
      if (_showToast) Fluttertoast.showToast(msg: "Pressed NEXT");
      return true;
    } else if (HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.mediaTrackPrevious) || HardwareKeyboard.instance.isPhysicalKeyPressed(PhysicalKeyboardKey.mediaTrackPrevious)) {
      _player.seekToPrevious();
      if (_showToast) Fluttertoast.showToast(msg: "Pressed PREV");
      return true;
    } else if (HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.mediaPlay) || HardwareKeyboard.instance.isPhysicalKeyPressed(PhysicalKeyboardKey.mediaPlay) || HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.mediaPlayPause) || HardwareKeyboard.instance.isPhysicalKeyPressed(PhysicalKeyboardKey.mediaPlayPause) || HardwareKeyboard.instance.isLogicalKeyPressed(LogicalKeyboardKey.mediaPause) || HardwareKeyboard.instance.isPhysicalKeyPressed(PhysicalKeyboardKey.mediaPause)) {
      tooglePlayPause(_player);
      if (_showToast) Fluttertoast.showToast(msg: "Pressed PLAY/PAUSE");
      return true;
    }
    */

    return false;
  }

  @override
  void initState() {
    super.initState();

    requestStoragePermission();
    _player.setVolume(1.0);
    initAudioService(_player);
    getApplications();
    HardwareKeyboard.instance.addHandler(_buttonsHandler);

    int? index = getPlayingIndex();
    List<String>? playlist = getPlaylist();

    if (index != null && playlist != null) {
      _statePlaylist = playlist;
      setupPlayer(_player, index, playlist);
    }

    getCollectionData((artists, albums) {
      setState(() {
        _artistsData = artists;
        _albumsData = albums;
        _showingElements = artists;
        _isUpdatingColeccion = false;
      });
    });

    try {
      loadStorage();
    } catch (e) {}

    /*
    try {
      // AAC example: https://dl.espressif.com/dl/audio/ff-16b-2c-44100hz.aac
      _player.setAudioSource(AudioSource.uri(Uri.parse("https://s3.amazonaws.com/scifri-episodes/scifri20181123-episode.mp3")));
    } on Exception catch (e) {
      print("Error loading audio source: $e");
    }
    */
  }

  bool _backButtonHandler() {
    if (_showToast) Fluttertoast.showToast(msg: "BACK Pressed");
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _backButtonHandler(),
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              itemCount: 5,
              onPageChanged: (pageIndex) {
                _currentSelectedPage = pageIndex;
              },
              itemBuilder: (context, item) {
                Widget? page;
                switch (item) {
                  case 0:
                    page = getAudioPlayerPage(_player, context);
                    break;
                  case 1:
                    page = getFileExplorerPage(_currentFilesDir);
                    break;
                  case 2:
                    page = getMusicExplorerPage();
                    break;
                  case 3:
                    page = getApplicationsGridPage(_applications);
                    break;
                  case 4:
                    page = getConfigurationPage();
                    break;
                }
                return page!;
              },
            ),
          ),
          _useButtonBar
              ? Padding(
                  padding: const EdgeInsets.all(0.0),
                  child: Container(
                    color: Colors.black,
                    child: Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: IconButton(
                              onPressed: () {},
                              icon: Icon(
                                Icons.arrow_back_ios,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: IconButton(
                              onPressed: () {},
                              icon: Icon(
                                Icons.circle_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: IconButton(
                              onPressed: () {},
                              icon: Icon(
                                Icons.square_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Container(),
        ],
      ),
    );
  }

  void getApplications() async {
    if (Platform.isLinux) {
      return;
    }
    final apps = await InstalledApps.getInstalledApps(excludeNonLaunchableApps: true, excludeSystemApps: true, withIcon: true);
    setState(() {
      _applications = apps;
    });
  }

  Widget getAudioPlayerPage(AudioPlayer player, BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showPlaylist(context);
        },
        backgroundColor: Colors.transparent,
        child: Icon(
          Icons.list,
          color: Colors.white,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      body: SafeArea(
        child: Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(),
              // Display play/pause button and volume/speed sliders.
              ControlButtons(player),
              // Display seek bar. Using StreamBuilder, this widget rebuilds
              // each time the position, buffered position or duration changes.
              StreamBuilder<PositionData>(
                stream: _positionDataStream,
                builder: (context, snapshot) {
                  final positionData = snapshot.data;
                  return SeekBar(
                    duration: positionData?.duration ?? Duration.zero,
                    position: positionData?.position ?? Duration.zero,
                    bufferedPosition: Duration.zero,
                    //bufferedPosition: positionData?.bufferedPosition ?? Duration.zero,
                    onChangeEnd: _player.seek,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPlaylist(BuildContext context) {
    if (_statePlaylist.isNotEmpty) {
      List<Widget> elements = [];

      for (int i = 0; i < _statePlaylist.length; i++) {
        elements.add(SimpleDialogOption(
          child: Text(
            basename(_statePlaylist[i]),
          ),
          onPressed: () {
            setupPlayer(_player, i, _statePlaylist);
            Navigator.pop(context);
          },
        ));
      }
      SimpleDialog dialog = SimpleDialog(
        title: const Text('Playlist'),
        children: elements,
      );
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return dialog;
        },
      );
    }
  }

  Stream<PositionData> get _positionDataStream => Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(_player.positionStream, _player.bufferedPositionStream, _player.durationStream, (position, bufferedPosition, duration) => PositionData(position, bufferedPosition, duration ?? Duration.zero));

  Widget getApplicationsGridPage(List<AppInfo> applications) {
    _applicationsPage ??= Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        title: Text(
          "Aplicaciones",
          style: TextStyle(color: Colors.white),
        ),
      ),
      backgroundColor: Color.fromARGB(50, 150, 150, 150),
      body: GridView(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8.0,
          mainAxisSpacing: 8.0,
        ),
        children: [
          ...applications.map((app) => AppGridItem(
                application: app,
              ))
        ],
      ),
    );

    return _applicationsPage!;
  }

  void requestStoragePermission() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    AndroidDeviceInfo? androidInfo;
    try {
      androidInfo = await deviceInfo.androidInfo;
    } catch (e) {}

    //String currentDirPath = "/home/gabriel/Descargas";
    if (Platform.isAndroid && androidInfo != null && androidInfo.version.sdkInt > 29) {
      status = await Permission.manageExternalStorage.request();
    } else {
      status = await Permission.storage.request();
    }
  }

  Widget getFileExplorerPage(String folderPath) {
    if (folderPath == _exploredPath) {
      return _explorerPage!;
    }
    _exploredPath = folderPath;

    List<FileSystemEntity> entities = [];
    List<FileSystemEntity> allElements = [];

    if (folderPath == "main") {
      for (int i = 0; i < mainPaths.length; i++) {
        entities.add(Directory(mainPaths[i]));
      }
    } else {
      Directory currentDir = Directory(folderPath);

      try {
        entities = currentDir.listSync(); //.sort((file1, file2) => file1.toString().compareTo(file2.toString()));
      } catch (e) {
        print(e);
      }

      entities.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
      if (!inMainPaths(folderPath)) {
        FileSystemEntity parent = currentDir.parent;
        allElements.add(parent);
      } else {
        allElements.add(Directory("main"));
      }
    }

    Iterable<FileSystemEntity> directories = entities.whereType<Directory>();
    Iterable<FileSystemEntity> files = entities.whereType<File>();

    allElements.addAll(directories);
    allElements.addAll(files);

    ScrollController scrollController = ScrollController();

    _explorerPage = Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        title: Text(
          "Explorador de archivos",
          style: TextStyle(color: Colors.white),
        ),
      ),
      backgroundColor: Colors.black,
      body: Column(
        children: <Widget>[
          Row(
            children: [
              Container(
                child: Text(
                  folderPath,
                  style: TextStyle(
                    color: Colors.blueAccent.shade100,
                    fontSize: 15,
                  ),
                ),
              )
            ],
          ),
          Expanded(
            child: ListView.builder(
                key: PageStorageKey("explorer"),
                controller: scrollController,
                itemCount: allElements.length,
                itemBuilder: (BuildContext context, int index) {
                  FileSystemEntity element = allElements[index];
                  String path = element.path;
                  String pathLowercase = path.toLowerCase();
                  bool isDir = element.statSync().type == FileSystemEntityType.directory;
                  String sub = "";
                  if (isDir) {
                    try {
                      sub = "${Directory(path).listSync().length} elementos";
                    } catch (e) {}
                  }

                  return ListTile(
                    //textColor: Colors.white,
                    title: Text(
                      index == 0 && !((folderPath == "/") ^ (folderPath == "main")) ? ".." : basename(path),
                      style: const TextStyle(color: Colors.white),
                    ),
                    dense: false,
                    subtitle: index == 0 || !isDir
                        ? null
                        : Text(
                            sub,
                            style: const TextStyle(color: Colors.white),
                          ),
                    leading: isDir
                        ? Icon(
                            Icons.folder,
                            color: Colors.yellow,
                            size: 32,
                          )
                        : isAnAudioFile(pathLowercase)
                            ? const Icon(Icons.library_music, color: Colors.blue, size: 32)
                            : isAnImageFile(pathLowercase)
                                ? const Icon(Icons.image, color: Colors.green, size: 32)
                                : pathLowercase == "main"
                                    ? Icon(
                                        Icons.home,
                                        color: Colors.yellow,
                                        size: 32,
                                      )
                                    : const Icon(Icons.file_copy_outlined, color: Colors.blueGrey, size: 32),
                    onTap: () {
                      if (isDir || pathLowercase == "main") {
                        setState(() {
                          _currentFilesDir = path;
                          scrollController.jumpTo(0);
                        });
                      } else if (isAnAudioFile(pathLowercase)) {
                        var (index, paths) = getAllFilesByType(allElements, audioExtensions, path);

                        savePlayingIndex(index);
                        savePlaylist(paths);
                        _statePlaylist = paths;
                        setupPlayer(_player, index, paths);
                        _player.play();
                      } else if (isAnImageFile(pathLowercase)) {
                        var (index, paths) = getAllFilesByType(allElements, imageExtensions, path);
                        HeroPhotoViewer.open(
                          context,
                          photos: paths.map((p) {
                            return HeroPhoto(image: FileImage(File(p)));
                          }).toList(),
                          initialIndex: index,
                        );
                      } else {
                        OpenAppFile.open(path);
                      }
                    },
                  );
                }),
          )
        ],
      ),
    );
    return _explorerPage!;
  }

  Widget getMusicExplorerPage() {
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        title: Text(
          "Colección musical",
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isUpdatingColeccion = true;
              });
              syncCollectionData(mainPaths, (artists, albums) {
                setState(() {
                  _albumsData = albums;
                  _artistsData = artists;
                  _showingElements = artists;
                  _isUpdatingColeccion = false;
                });
              });
            },
            icon: Icon(
              Icons.refresh,
              color: Colors.white,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.black,
      body: GridView(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8.0,
          mainAxisSpacing: 8.0,
        ),
        children: [
          ..._showingElements.map((element) => MusicCollectionGridItem(
                element: element,
              ))
        ],
      ),
    );
  }

  Widget getConfigurationPage() {
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: Colors.blueGrey,
        title: Text(
          "Configuración",
          style: TextStyle(color: Colors.white),
        ),
      ),
      backgroundColor: Colors.black,
      body: Container(),
    );
  }

  bool isAnAudioFile(String path) {
    for (int i = 0; i < audioExtensions.length; i++) {
      if (path.endsWith(audioExtensions[i])) {
        return true;
      }
    }
    return false;
  }

  bool isAnImageFile(String path) {
    for (int i = 0; i < imageExtensions.length; i++) {
      if (path.endsWith(imageExtensions[i])) {
        return true;
      }
    }
    return false;
  }

  bool inMainPaths(String path) {
    for (int i = 0; i < mainPaths.length; i++) {
      if (path.endsWith(mainPaths[i])) {
        return true;
      }
    }
    return false;
  }
}

class MusicCollectionGridItem extends StatelessWidget {
  final dynamic element;
  const MusicCollectionGridItem({
    this.element,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        if (element is Artist) {
          Artist artist = element as Artist;
          List<Album> albums = await (await DB.getInstance()).getAlbumsForArtist(artist.idArtist);
        } else if (element is Album) {
          Album album = element as Album;
        } else if (element is Song) {}
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              Icons.folder,
              color: Colors.amber,
              size: 60,
            ),
          ),
          Text(
            element is Artist
                ? (element as Artist).artistName!
                : element is Album
                    ? (element as Album).albumName!
                    : (element is Song)
                        ? (element as Song).songName!
                        : (""),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class AppGridItem extends StatelessWidget {
  final AppInfo? application;
  const AppGridItem({
    this.application,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        InstalledApps.startApp(application!.packageName);
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            child: Image.memory(
              application!.icon!,
              fit: BoxFit.contain,
              width: 60,
            ),
          ),
          Text(
            application!.name,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

Future<Tag?>? getAudioInfo(AudioPlayer player) {
  Future<Tag?>? tag;
  if (player.sequenceState != null && player.sequenceState!.currentSource != null) {
    String path = player.sequenceState!.currentSource!.tag;
    tag = AudioTags.read(path);
  }
  return tag;
}

class ControlButtons extends StatelessWidget {
  final AudioPlayer player;

  const ControlButtons(this.player, {super.key});

  @override
  Widget build(BuildContext context) {
    double bodyHeight = MediaQuery.of(context).size.height - 48; // - Scaffold.of(context).appBarMaxHeight!;
    double bodyWidth = MediaQuery.of(context).size.width;
    return Column(
      children: [
        StreamBuilder<int?>(
          stream: player.currentIndexStream,
          builder: (context, snapshot) {
            return FutureBuilder(
                future: getAudioInfo(player),
                builder: (context, AsyncSnapshot<Tag?> snapshot) {
                  String? artist;
                  String? album;
                  String? songName;
                  List<Picture> pictures = List.empty();
                  if (snapshot.hasData && snapshot.data != null) {
                    artist = snapshot.data!.albumArtist;
                    album = snapshot.data!.album;
                    songName = snapshot.data!.title;
                    pictures = snapshot.data!.pictures;
                  }
                  if (songName == null || songName == "") {
                    if (player != null && player.sequenceState != null && player.sequenceState.currentSource != null) {
                      String file = player.sequenceState!.currentSource!.tag;
                      String filename = path.basename(file);
                      int lastIndex = filename.lastIndexOf(".");
                      if (lastIndex != -1) {
                        songName = filename.substring(0, lastIndex);
                      }
                    }
                  }
                  if (player.currentIndex != null) {
                    savePlayingIndex(player.currentIndex!);
                  }
                  //Fluttertoast.showToast(msg: "Song change:  " + (songName == null ? "sin titulo" : songName!));
                  return Stack(
                    children: [
                      pictures.isEmpty
                          ? Container(
                              child: SizedBox(
                                height: bodyHeight,
                                width: bodyWidth,
                              ),
                            )
                          : Image.memory(
                              pictures[0].bytes,
                              height: bodyHeight,
                              width: bodyWidth,
                            ),
                      Container(
                        width: bodyWidth,
                        height: bodyHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  songName ?? "Canción desconocida",
                                  overflow: TextOverflow.fade,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    backgroundColor: Color(0xb0333333),
                                  ),
                                ),
                                Text(artist ?? "Artista desconocido",
                                    overflow: TextOverflow.fade,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      backgroundColor: Color(0xb0333333),
                                    )),
                                Text(album ?? "Album desconocido",
                                    overflow: TextOverflow.fade,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      backgroundColor: Color(0xb0333333),
                                    )),
                                Container(
                                  height: 10,
                                ),
                                Container(
                                  //decoration: BoxDecoration(color:Color(0xb0333333),),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Opens volume slider dialog
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          // styling the button
                                          shape: CircleBorder(),
                                          padding: EdgeInsets.all(20),
                                          backgroundColor: Color(0xb0333333), // Button color
                                          foregroundColor: Colors.white, // Splash color
                                        ),
                                        child: const Icon(
                                          Icons.repeat,
                                          color: Colors.white,
                                        ),
                                        onPressed: () {
                                          player.setLoopMode(LoopMode.all);
                                          // showSliderDialog(
                                          //   context: context,
                                          //   title: "Adjust volume",
                                          //   divisions: 10,
                                          //   min: 0.0,
                                          //   max: 1.0,
                                          //   value: player.volume,
                                          //   stream: player.volumeStream,
                                          //   onChanged: player.setVolume,
                                          // );
                                        },
                                      ),

                                      ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            // styling the button
                                            shape: CircleBorder(),
                                            padding: EdgeInsets.all(20),
                                            backgroundColor: Color(0xb0333333), // Button color
                                            foregroundColor: Colors.white, // Splash color
                                          ),
                                          child: const Icon(Icons.skip_previous),
                                          onPressed: () {
                                            player.seekToPrevious();
                                          }),

                                      /// This StreamBuilder rebuilds whenever the player state changes, which
                                      /// includes the playing/paused state and also the
                                      /// loading/buffering/ready state. Depending on the state we show the
                                      /// appropriate button or loading indicator.

                                      StreamBuilder<PlayerState>(
                                        stream: player.playerStateStream,
                                        builder: (context, snapshot) {
                                          final playerState = snapshot.data;
                                          final processingState = playerState?.processingState;
                                          final playing = playerState?.playing;
                                          if (processingState == ProcessingState.loading || processingState == ProcessingState.buffering) {
                                            return Container(
                                              margin: const EdgeInsets.all(8.0),
                                              width: 64.0,
                                              height: 64.0,
                                              child: const CircularProgressIndicator(),
                                            );
                                          } else if (playing != true) {
                                            return ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                // styling the button
                                                shape: CircleBorder(),
                                                padding: EdgeInsets.all(20),
                                                backgroundColor: Color(0xb0333333), // Button color
                                                foregroundColor: Colors.white, // Splash color
                                              ),
                                              child: const Icon(
                                                Icons.play_arrow,
                                                size: 32,
                                              ),
                                              onPressed: player.play,
                                            );
                                          } else if (processingState != ProcessingState.completed) {
                                            return ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                // styling the button
                                                shape: CircleBorder(),
                                                padding: EdgeInsets.all(20),
                                                backgroundColor: Color(0xb0333333), // Button color
                                                foregroundColor: Colors.white, // Splash color
                                              ),
                                              child: const Icon(
                                                Icons.pause,
                                                size: 32,
                                              ),
                                              onPressed: player.pause,
                                            );
                                          } else {
                                            return ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                // styling the button
                                                shape: CircleBorder(),
                                                padding: EdgeInsets.all(20),
                                                backgroundColor: Color(0xb0333333), // Button color
                                                foregroundColor: Colors.white, // Splash color
                                              ),
                                              child: const Icon(
                                                Icons.replay,
                                                size: 32,
                                              ),
                                              onPressed: () => player.seek(Duration.zero),
                                            );
                                          }
                                        },
                                      ),
                                      ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            // styling the button
                                            shape: CircleBorder(),
                                            padding: EdgeInsets.all(20),
                                            backgroundColor: Color(0xb0333333), // Button color
                                            foregroundColor: Colors.white, // Splash color
                                          ),
                                          child: const Icon(Icons.skip_next),
                                          onPressed: () {
                                            player.seekToNext();
                                          }),
                                      // Opens speed slider dialog
                                      StreamBuilder<double>(
                                        stream: player.speedStream,
                                        builder: (context, snapshot) => ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            // styling the button
                                            shape: CircleBorder(),
                                            padding: EdgeInsets.all(20),
                                            backgroundColor: Color(0xb0333333), // Button color
                                            foregroundColor: Colors.white, // Splash color
                                          ),
                                          child: Icon(Icons.shuffle),
                                          onPressed: () {
                                            player.shuffle();
                                            // showSliderDialog(
                                            //   context: context,
                                            //   title: "Adjust speed",
                                            //   divisions: 10,
                                            //   min: 0.5,
                                            //   max: 1.5,
                                            //   value: player.speed,
                                            //   stream: player.speedStream,
                                            //   onChanged: player.setSpeed,
                                            // );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                });
          },
        ),
      ],
    );
  }
}

void savePlayingIndex(int index) {
  PrefUtil.getSharedPreferences().setInt("current.playing.index", index);
}

int? getPlayingIndex() {
  int? index = PrefUtil.getSharedPreferences().getInt("current.playing.index");
  return index;
}

void savePlaylist(List<String> playlist) {
  String json = jsonEncode(playlist);
  PrefUtil.getSharedPreferences().setString("current.playing.list", json);
}

List<String>? getPlaylist() {
  String? json = PrefUtil.getSharedPreferences().getString("current.playing.list");
  if (json != null) {
    List<dynamic> dynamlist = jsonDecode(json);
    List<String> list = List.empty(growable: true);
    for (var d in dynamlist) {
      list.add(d.toString());
    }
    return list;
  }

  return null;
}

void setupPlayer(AudioPlayer player, int index, List<String> paths) {
  final playlist = ConcatenatingAudioSource(
    useLazyPreparation: true,
    //shuffleOrder: DefaultShuffleOrder(),
    // Specify the playlist items
    children: [
      for (int i = 0; i < paths.length; i++) AudioSource.file(paths[i], tag: paths[i]),
    ],
  );
  player.setAudioSource(playlist, initialIndex: index, initialPosition: Duration.zero);
}
