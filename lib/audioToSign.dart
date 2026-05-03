import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:translator/translator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:video_player/video_player.dart';
import 'package:edsign/history_manager.dart';

class AudioToSignScreen extends StatefulWidget {
  const AudioToSignScreen({Key? key}) : super(key: key);

  @override
  State<AudioToSignScreen> createState() => _AudioToSignScreenState();
}

class _AudioToSignScreenState extends State<AudioToSignScreen>
    with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  final translator = GoogleTranslator();

  bool _isListening = false;
  bool isLoading = false;

  String _recognizedText = "";
  String _status = "Press mic and speak";

  VideoPlayerController? _videoController;

  List<String> _letterVideos = [];
  int _currentLetterIndex = 0;

  late AnimationController _pulseController;

  final String baseUrl = "http://192.168.1.6:5000";

  String selectedLanguage = "en_US";

  final Map<String, String> languages = {
    "English": "en_US",
    "Hindi": "hi_IN",
    "Malayalam": "ml_IN",
    "Tamil": "ta_IN",
    "Kannada": "kn_IN",
  };

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      lowerBound: 1,
      upperBound: 1.2,
    )..repeat(reverse: true);
  }

  // ==========================
  // LISTENING
  // ==========================

  Future<void> startListening() async {
    HapticFeedback.lightImpact();

    bool available = await _speech.initialize();

    if (!available) {
      setState(() => _status = "Speech not available");
      return;
    }

    setState(() {
      _isListening = true;
      _status = "Listening...";
      _recognizedText = "";
    });

    _speech.listen(
      localeId: selectedLanguage,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      partialResults: true,
      onResult: (result) {
        setState(() {
          _recognizedText = result.recognizedWords;
        });
      },
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();

    setState(() {
      _isListening = false;
      isLoading = true;
      _status = "Processing...";
    });

    if (_recognizedText.trim().isEmpty) {
      setState(() {
        _status = "No speech detected";
        isLoading = false;
      });
      return;
    }

    await processText(_recognizedText);

    setState(() => isLoading = false);
  }

  // ==========================
  // TRANSLATE
  // ==========================

  Future<String> translateToEnglish(String text) async {
    if (selectedLanguage == "en_US") return text;

    var translated = await translator.translate(text, to: "en");
    return translated.text;
  }

  Future<void> processText(String text) async {
    String englishText = await translateToEnglish(text);

    await HistoryManager.saveWord(englishText);

    await predictSign(englishText);
  }

  // ==========================
  // API CALL
  // ==========================

  Future<void> predictSign(String text) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/predict"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"text": text.toLowerCase()}),
      );

      if (!mounted) return;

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
        setState(() => _status = "No sign found");
      }
    } catch (e) {
      setState(() => _status = "Connection failed");
    }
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
    _speech.stop();

    _videoController?.dispose();
    _videoController = null;

    setState(() {
      _recognizedText = "";
      _status = "Cleared";
      _letterVideos.clear();
      _isListening = false;
    });
  }

  Color getStatusColor() {
    if (_status.contains("Listening")) return Colors.blue;
    if (_status.contains("Processing")) return Colors.orange;
    if (_status.contains("failed")) return Colors.red;
    return Colors.green;
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _speech.stop();
    _videoController?.dispose();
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
                      "Audio → Sign",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ✅ LANGUAGE CHIPS RESTORED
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

                    Text(
                      _recognizedText.isEmpty
                          ? "Say something..."
                          : _recognizedText,
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 30),

                    // 🎤 MIC BUTTON
                    ScaleTransition(
                      scale: _isListening
                          ? _pulseController
                          : const AlwaysStoppedAnimation(1),
                      child: GestureDetector(
                        onTap: () {
                          _isListening ? stopListening() : startListening();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isListening
                                ? Colors.red
                                : const Color(0xFF6A5ACD),
                            boxShadow: [
                              BoxShadow(
                                color: (_isListening
                                        ? Colors.red
                                        : const Color(0xFF6A5ACD))
                                    .withOpacity(0.6),
                                blurRadius: 20,
                                spreadRadius: 5,
                              )
                            ],
                          ),
                          child: Icon(
                            _isListening ? Icons.stop : Icons.mic,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    if (isLoading) const CircularProgressIndicator(),

                    const SizedBox(height: 20),

                    if (_videoController != null &&
                        _videoController!.value.isInitialized)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: AspectRatio(
                          aspectRatio: _videoController!.value.aspectRatio,
                          child: VideoPlayer(_videoController!),
                        ),
                      ),

                    const SizedBox(height: 15),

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

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: clearAll,
                      child: const Text("Clear",
                          style: TextStyle(color: Colors.white)),
                    )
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
