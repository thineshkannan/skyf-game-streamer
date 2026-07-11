import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const GameStreamerApp());
}

class GameStreamerApp extends StatelessWidget {
  const GameStreamerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFFFF0000), // YouTube Red
        scaffoldBackgroundColor: const Color(0xFF121212),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFFF0000), width: 2),
          ),
        ),
      ),
      home: const StreamDashboard(),
    );
  }
}

class StreamDashboard extends StatefulWidget {
  const StreamDashboard({Key? key}) : super(key: key);

  @override
  State<StreamDashboard> createState() => _StreamDashboardState();
}

class _StreamDashboardState extends State<StreamDashboard> {
  static const _channel = MethodChannel('com.gamestreamer/screen_capture');
  MediaStream? _localStream;
  bool _isStreaming = false;

  final TextEditingController _rtmpUrlController = TextEditingController(
    text: "rtmp://a.rtmp.youtube.com/live2",
  );
  final TextEditingController _streamKeyController = TextEditingController();
  String _selectedResolution = "720p";

  Future<void> _toggleStream() async {
    if (_isStreaming) {
      await _stopBroadcast();
      return;
    }

    if (_streamKeyController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your YouTube Stream Key")),
      );
      return;
    }

    // Request necessary background permissions
    Map<Permission, PermissionStatus> statuses = await [
      Permission.microphone,
    ].request();

    if (!statuses[Permission.microphone]!.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Microphone permission is required to stream audio.")),
      );
      return;
    }

    try {
      // 1. Invoke the native Android Intent for display capture
      final bool absolutePermissionGranted = 
          await _channel.invokeMethod('requestScreenCapturePermission');

      if (absolutePermissionGranted) {
        // 2. Map system display directly into video/audio tracks
        final Map<String, dynamic> mediaConstraints = {
          'audio': true, 
          'video': {
            'width': _selectedResolution == "1080p" ? 1920 : 1280,
            'height': _selectedResolution == "1080p" ? 1080 : 720,
            'frameRate': 30,
          }
        };

        _localStream = await navigator.mediaDevices.getDisplayMedia(mediaConstraints);
        
        final completeUrl = "${_rtmpUrlController.text}/${_streamKeyController.text.trim()}";
        _connectStreamToRtmpPipeline(_localStream!, completeUrl);

        setState(() {
          _isStreaming = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Stream started! You can now minimize the app and open your game.")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to start screen capture: $e")),
      );
    }
  }

  void _connectStreamToRtmpPipeline(MediaStream stream, String rtmpDestination) {
    // Media pipeline placeholder targeting your YouTube RTMP destination node.
    debugPrint("Routing media tracks to: $rtmpDestination");
  }

  Future<void> _stopBroadcast() async {
    _localStream?.getTracks().forEach((track) => track.stop());
    _localStream?.dispose();
    _localStream = null;
    setState(() {
      _isStreaming = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Live broadcast terminated.")),
    );
  }

  @override
  void dispose() {
    _rtmpUrlController.dispose();
    _streamKeyController.dispose();
    _localStream?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("🔴 YouTube Live Game Streamer"),
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Dashboard Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isStreaming ? Colors.red : Colors.grey.shade800,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _isStreaming ? Icons.sensors : Icons.sensors_off,
                    size: 48,
                    color: _isStreaming ? Colors.red : Colors.grey,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _isStreaming ? "BROADCAST ACTIVE" : "STREAM DISCONNECTED",
                    style: TextStyle(
                      fontSize: 16, 
                      fontWeight: FontWeight.bold,
                      color: _isStreaming ? Colors.red : Colors.grey,
                    ),
                  ),
                  if (_isStreaming) ...[
                    const SizedBox(height: 5),
                    const Text(
                      "Your entire phone screen is casting background audio/video.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ]
                ],
              ),
            ),
            const SizedBox(height: 25),

            const Text("Stream Setup Configuration", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            
            TextField(
              controller: _rtmpUrlController,
              decoration: const InputDecoration(labelText: "RTMP Server URL"),
              enabled: !_isStreaming,
            ),
            const SizedBox(height: 15),
            
            TextField(
              controller: _streamKeyController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "YouTube Stream Key",
                hintText: "Paste your primary stream key here",
              ),
              enabled: !_isStreaming,
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Target Quality Resolution:", style: TextStyle(fontSize: 16)),
                DropdownButton<String>(
                  value: _selectedResolution,
                  dropdownColor: const Color(0xFF1E1E1E),
                  items: ["720p", "1080p"].map((String value) {
                    return DropdownMenuItem<String>(value: value, child: Text(value));
                  }).toList(),
                  onChanged: _isStreaming ? null : (newValue) {
                    setState(() {
                      _selectedResolution = newValue!;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 35),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isStreaming ? Colors.grey.shade800 : const Color(0xFFFF0000),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _toggleStream,
                child: Text(
                  _isStreaming ? "STOP LIVE BROADCAST" : "START BACKGROUND STREAM",
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
