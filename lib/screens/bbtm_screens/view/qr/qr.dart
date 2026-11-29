import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bbtml_new/main.dart';
import 'package:bbtml_new/theme/app_colors_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../controllers/wifi.dart';

class QRPage extends StatefulWidget {
  final String data;
  final String name;
  const QRPage({required this.data, required this.name, super.key});

  @override
  State<QRPage> createState() => _QRPageState();
}

class _QRPageState extends State<QRPage> {
  GlobalKey globalKey = GlobalKey();
  String? _qrData;
  DateTime? _expiresAt;
  Future<void> convertQrCodeToImage(
      BuildContext context, String data, String name) async {
    try {
      if (_isExpired ||
          _expiresAt == null ||
          DateTime.now().isAfter(_expiresAt!)) {
        debugPrint('QR Code Expired');
        return;
      }

      final boundary = globalKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      // Render QR code image
      ui.Image qrImage = await boundary.toImage(pixelRatio: 3);

      const double margin = 20.0;
      const double logoSize = 120.0;
      const double textSize = 40.0;

      final double qrImageWidth = qrImage.width.toDouble();
      final double qrImageHeight = qrImage.height.toDouble();
      final double imageWidth = qrImageWidth + 2 * margin;
      final double imageHeight =
          qrImageHeight + 3 * margin + logoSize + textSize;

      // Prepare canvas
      ui.PictureRecorder recorder = ui.PictureRecorder();
      Canvas canvas =
          Canvas(recorder, Rect.fromLTWH(0, 0, imageWidth, imageHeight));

      // Draw white background
      canvas.drawRect(Rect.fromLTWH(0, 0, imageWidth, imageHeight),
          Paint()..color = Colors.white);

      // Draw QR code
      canvas.drawImageRect(
        qrImage,
        Rect.fromLTWH(0, 0, qrImageWidth, qrImageHeight),
        Rect.fromLTWH(margin, margin + logoSize + textSize + margin,
            qrImageWidth, qrImageHeight),
        Paint(),
      );

      // Draw logo
      final logoImage = AssetImage('assets/images/belbird_logo.png');
      final logo = await _loadImage(logoImage);

      final logoRect = Rect.fromLTWH(
        (imageWidth - logoSize) / 2,
        margin,
        logoSize,
        logoSize,
      );

      canvas.drawImageRect(
        logo,
        Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
        logoRect,
        Paint(),
      );

      // Draw name text below logo
      final textPainter = TextPainter(
        text: TextSpan(
          text: name,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 50,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout(minWidth: 0, maxWidth: imageWidth);

      final textOffset = Offset(
        (imageWidth - textPainter.width) / 2,
        logoRect.bottom + 5,
      );

      textPainter.paint(canvas, textOffset);

      // Create final image
      ui.Image finalImage = await recorder
          .endRecording()
          .toImage(imageWidth.toInt(), imageHeight.toInt());

      ByteData? byteData =
          await finalImage.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      // Save to temp file
      final directory = await getTemporaryDirectory();
      File imgFile = File("${directory.path}/qrCode.png");
      await imgFile.writeAsBytes(pngBytes);
      debugPrint("========${imgFile.path}");
      debugPrint("========${imgFile.path}");
      // Get the RenderBox for iPad popover (sharePositionOrigin)
      final box = navigatorKey.currentContext!.findRenderObject() as RenderBox?;
      final shareOrigin = (box != null)
          ? box.localToGlobal(Offset.zero) & box.size
          : Rect.fromLTWH(0, 0, 1, 1); // fallback if box not ready

      // Share using modern SharePlus API
      await SharePlus.instance.share(ShareParams(
        text:
            "Enjoy the ease of controlling your switches effortless operation, happy living!",
        files: [XFile(imgFile.path)],
        sharePositionOrigin: shareOrigin,
      ));
    } catch (e) {
      debugPrint("Error sharing QR code: $e");
    }
  }

  Future<ui.Image> _loadImage(ImageProvider provider) async {
    final Completer<ui.Image> completer = Completer();
    final ImageStream stream = provider.resolve(ImageConfiguration.empty);
    final ImageStreamListener listener =
        ImageStreamListener((ImageInfo info, bool synchronousCall) {
      completer.complete(info.image);
    });
    stream.addListener(listener);
    return completer.future;
  }

  Timer? _expiryTimer;
  Timer? _countdownTimer;

  bool _isExpired = false;
  int _remainingSeconds = 300;
  @override
  void initState() {
    super.initState();
    _generateNewQr();
  }

  void _generateNewQr() {
    _expiryTimer?.cancel();
    _countdownTimer?.cancel();

    final now = DateTime.now();
    _expiresAt = now.add(const Duration(minutes: 5));
    final decodedJson = jsonDecode(widget.data);
    _qrData = jsonEncode({
      ...decodedJson,
      'createdAt': now.millisecondsSinceEpoch,
      'expiresAt': _expiresAt!.millisecondsSinceEpoch,
    });

    setState(() {
      _isExpired = false;
      _remainingSeconds = 300;
    });

    _startExpiryTimer();
  }

  void _startExpiryTimer() {
    _expiryTimer?.cancel();
    _countdownTimer?.cancel();

    _expiryTimer = Timer(
      const Duration(minutes: 5),
      () {
        if (!mounted) return;

        setState(() {
          _isExpired = true;
          _remainingSeconds = 0;
        });
      },
    );

    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || _expiresAt == null) {
          timer.cancel();
          return;
        }

        final remaining = _expiresAt!.difference(DateTime.now()).inSeconds;

        if (remaining <= 0) {
          timer.cancel();
          _expiryTimer?.cancel();

          setState(() {
            _isExpired = true;
            _remainingSeconds = 0;
          });
          return;
        }

        setState(() {
          _remainingSeconds = remaining;
        });
      },
    );
  }

  String generateWifiQrData() {
    final createdAt = DateTime.now();
    final expiresAt = createdAt.add(
      const Duration(minutes: 5),
    );

    return jsonEncode({
      'data': _qrData,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
    });
  }

  String get remainingTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("QR CODE ")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              _isExpired
                  ? Column(
                      children: [
                        const Icon(
                          Icons.timer_off,
                          size: 60,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'QR Code Expired',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: _generateNewQr,
                          child: const Text('Generate New QR'),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        RepaintBoundary(
                          key: globalKey,
                          child: QrImageView(
                            data: _qrData!,
                            backgroundColor:
                                Theme.of(context).appColors.background,
                            version: QrVersions.auto,
                            gapless: true,
                            size: 200,
                            dataModuleStyle: QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.circle,
                              color: Theme.of(context).appColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'QR expires in $remainingTime',
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
              const SizedBox(
                height: 10,
              ),
              ElevatedButton(
                onPressed: _isExpired || _qrData == null
                    ? null
                    : () async {
                        if (_expiresAt == null ||
                            !DateTime.now().isBefore(_expiresAt!)) {
                          setState(() {
                            _isExpired = true;
                            _remainingSeconds = 0;
                          });
                          return;
                        }

                        await convertQrCodeToImage(
                          context,
                          _qrData!,
                          widget.name,
                        );
                      },
                child: const Text('Share'),
              ),
              const SizedBox(
                height: 20,
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  'WIFI is connected to Wifi Name',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              ValueListenableBuilder<String?>(
                valueListenable: NetworkService().wifiNameNotifier,
                builder: (context, wifiName, _) {
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      '"${wifiName ?? "Unknown"}"',
                      style:
                          Theme.of(context).textTheme.headlineMedium!.copyWith(
                                color: Theme.of(context).appColors.primary,
                              ),
                    ),
                  );
                },
              ),
              const SizedBox(
                height: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
