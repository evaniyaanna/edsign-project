import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/services.dart' show AssetManifest;
import 'video_player_page.dart';

class VideoListPage extends StatefulWidget {
  final String folderPath;
  final String title;

  const VideoListPage({
    super.key,
    required this.folderPath,
    required this.title,
  });

  @override
  State<VideoListPage> createState() => _VideoListPageState();
}

class _VideoListPageState extends State<VideoListPage> {
  List<String> videoFiles = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadVideos();
  }

  Future<void> loadVideos() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);

    final assets = manifest.listAssets();

    final videos = assets
        .where((path) =>
            path.startsWith(widget.folderPath) && path.endsWith(".mp4"))
        .toList();

    videos.sort();

    setState(() {
      videoFiles = videos;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: videoFiles.length,
              itemBuilder: (context, index) {
                final videoPath = videoFiles[index];
                final word = videoPath.split('/').last.replaceAll(".mp4", "");

                return ListTile(
                  title: Text(word),
                  trailing: const Icon(Icons.play_arrow),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VideoPlayerPage(
                          videoPath: videoPath,
                          word: word,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
