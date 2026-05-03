import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:video_player/video_player.dart';
import 'package:translator/translator.dart';
import 'package:edsign/history_manager.dart';

class TextToSignScreen extends StatefulWidget {
  const TextToSignScreen({Key? key}) : super(key: key);

  @override
  State<TextToSignScreen> createState() => _TextToSignScreenState();
}

class _TextToSignScreenState extends State<TextToSignScreen> {
  final TextEditingController _controller = TextEditingController();
  final translator = GoogleTranslator();

  VideoPlayerController? _videoController;

  String _status = "Enter text and translate";
  bool isLoading = false;

  List<String> _letterVideos = [];
  int _currentLetterIndex = 0;

  final String baseUrl = "http://192.168.1.6:5000";

  String selectedLanguage = 'en';

  final Map<String, String> languages = {
    'English': 'en',
    'Hindi': 'hi',
    'Malayalam': 'ml',
    'Tamil': 'ta',
    'Kannada': 'kn',
  };

  // ==========================
  // TRANSLATE + API
  // ==========================

  Future<void> predictSign(String text) async {
    if (text.trim().isEmpty) return;

    HapticFeedback.lightImpact();

    setState(() {
      isLoading = true;
      _status = "Processing...";
    });

    try {
      String englishText = text;

      if (selectedLanguage != 'en') {
        var translation =
            await translator.translate(text, from: selectedLanguage, to: 'en');
        englishText = translation.text;
      }

      await HistoryManager.saveWord(englishText);

      final response = await http.post(
        Uri.parse("$baseUrl/predict"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"text": englishText.toLowerCase()}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["type"] == "word") {
          _letterVideos.clear();
          await loadVideo(data["video_url"]);

          setState(() {
            _status = data["label"];
          });
        } else if (data["type"] == "letters") {
          _letterVideos = List<String>.from(data["videos"]);
          _currentLetterIndex = 0;
          playNextLetter();
        }
      } else {
        setState(() {
          _status = "No video found";
        });
      }
    } catch (e) {
      setState(() {
        _status = "Connection failed";
      });
    }

    setState(() => isLoading = false);
  }

  // ==========================
  // VIDEO
  // ==========================

  Future<void> loadVideo(String url) async {
    _videoController?.dispose();

    _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
    await _videoController!.initialize();
    await _videoController!.play();

    if (!mounted) return;
    setState(() {});
  }

  Future<void> playNextLetter() async {
    if (_currentLetterIndex >= _letterVideos.length) return;

    await loadVideo(_letterVideos[_currentLetterIndex]);

    _videoController!.addListener(() {
      if (_videoController!.value.position >=
          _videoController!.value.duration) {
        _currentLetterIndex++;
        playNextLetter();
      }
    });
  }

  // ==========================
  // CLEAR
  // ==========================

  void clearAll() {
    _videoController?.dispose();
    _videoController = null;

    _controller.clear();

    setState(() {
      _status = "Cleared";
      _letterVideos.clear();
    });
  }

  Color getStatusColor() {
    if (_status.contains("Processing")) return Colors.orange;
    if (_status.contains("failed")) return Colors.red;
    if (_status.contains("Cleared")) return Colors.grey;
    return Colors.green;
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ==========================
  // UI
  // ==========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF333366),
              Color(0xFF4B3F72),
              Color(0xFF6A5ACD),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                width: MediaQuery.of(context).size.width * 0.9,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Text → Sign",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 🌐 LANGUAGE CHIPS
                    Wrap(
                      spacing: 8,
                      children: languages.entries.map((entry) {
                        return ChoiceChip(
                          label: Text(entry.key,
                              style: const TextStyle(color: Colors.white)),
                          selected: selectedLanguage == entry.value,
                          selectedColor: Colors.deepPurple,
                          backgroundColor: Colors.white.withOpacity(0.1),
                          onSelected: (_) {
                            setState(() {
                              selectedLanguage = entry.value;
                            });
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),

                    // INPUT FIELD
                    TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Enter text...",
                        hintStyle: const TextStyle(color: Colors.white70),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // BUTTON
                    isLoading
                        ? const CircularProgressIndicator()
                        : ElevatedButton(
                            onPressed: () {
                              predictSign(_controller.text);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6A5ACD),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 30, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text("Translate"),
                          ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: clearAll,
                      child: const Text(
                        "Clear",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // VIDEO
                    AnimatedOpacity(
                      opacity: _videoController != null ? 1 : 0,
                      duration: const Duration(milliseconds: 400),
                      child: _videoController != null &&
                              _videoController!.value.isInitialized
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: AspectRatio(
                                aspectRatio:
                                    _videoController!.value.aspectRatio,
                                child: VideoPlayer(_videoController!),
                              ),
                            )
                          : const SizedBox(),
                    ),

                    const SizedBox(height: 15),

                    // STATUS CHIP
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: getStatusColor().withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _status,
                        style: TextStyle(color: getStatusColor()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
