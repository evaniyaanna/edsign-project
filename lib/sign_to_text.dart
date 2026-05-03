import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class SignToTextPage extends StatefulWidget {
  const SignToTextPage({super.key});

  @override
  State<SignToTextPage> createState() => _SignToTextPageState();
}

class _SignToTextPageState extends State<SignToTextPage> {
  CameraController? controller;
  WebSocketChannel? channel;

  bool isStreaming = false;
  bool isProcessingFrame = false;

  // This will hold the processed frame returned from Python
  Uint8List? displayFrame;

  // 🔴 Base URL (We will append width and height dynamically)
  final String baseUrl = "ws://192.168.1.6:8000/ws/predict";

  @override
  void initState() {
    super.initState();
    initCamera();
  }

  Future<void> initCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first);

    controller = CameraController(
      frontCamera,
      ResolutionPreset.low,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await controller!.initialize();
    if (mounted) setState(() {});
  }

  void toggleStream() {
    if (isStreaming) {
      stopStream();
    } else {
      startStream();
    }
  }

  Future<void> startStream() async {
    if (controller == null || !controller!.value.isInitialized) return;

    setState(() => isStreaming = true);

    await controller!.startImageStream((CameraImage image) {
      if (isProcessingFrame) return;
      isProcessingFrame = true;

      // 1. Connect WebSocket if not connected, passing the resolution to Python
      if (channel == null) {
        final wsUrl = "$baseUrl?width=${image.width}&height=${image.height}";
        channel = WebSocketChannel.connect(Uri.parse(wsUrl));

        // Listen for the returned JPEG image
        channel!.stream.listen(
          (message) {
            if (mounted) setState(() => displayFrame = message as Uint8List);
            isProcessingFrame = false; // Unlock for the next frame
          },
          onError: (e) {
            print("WS Error: $e");
            stopStream();
          },
          onDone: stopStream,
        );
      }

      // 2. The Grayscale Hack: Send ONLY the Y plane (Luminance). ZERO MATH!
      // This is a tiny, raw 1D array of bytes.
      if (channel != null && isStreaming) {
        channel!.sink.add(image.planes[0].bytes);
      }
    });
  }

  Future<void> stopStream() async {
    if (!isStreaming) return;

    await controller?.stopImageStream();
    channel?.sink.close();
    channel = null;

    if (mounted) {
      setState(() {
        isStreaming = false;
        displayFrame = null;
      });
    }
  }

  @override
  void dispose() {
    stopStream();
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF7B7BE9),
      appBar: AppBar(
          title: const Text("Sign to text"),
          backgroundColor: const Color(0xFF4C5892)),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.black, borderRadius: BorderRadius.circular(16)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                // 3. Display the Image from Python, or the raw camera if not streaming
                child: isStreaming && displayFrame != null
                    ? Image.memory(displayFrame!,
                        gaplessPlayback: true,
                        fit: BoxFit.cover,
                        width: double.infinity)
                    : (controller != null && controller!.value.isInitialized)
                        ? CameraPreview(controller!)
                        : const Center(
                            child:
                                CircularProgressIndicator(color: Colors.white)),
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: toggleStream,
            icon: Icon(isStreaming ? Icons.stop_circle : Icons.play_arrow,
                size: 28),
            label: Text(isStreaming ? "STOP STREAM" : "START STREAM"),
            style: ElevatedButton.styleFrom(
              backgroundColor: isStreaming ? Colors.redAccent : Colors.green,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
