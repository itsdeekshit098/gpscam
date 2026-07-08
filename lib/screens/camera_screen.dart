import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/constants.dart';
import '../utils/responsive.dart';
import '../services/connectivity_service.dart';
import '../services/location_service.dart';
import '../services/time_service.dart';
import '../services/watermark_service.dart';
import '../services/storage_service.dart';
import '../services/database_service.dart';
import '../services/map_service.dart';
import '../models/photo_record.dart';
import '../widgets/no_internet_overlay.dart';
import 'gallery_screen.dart';

class CameraScreen extends StatefulWidget {
  final String category;
  final String userName;
  final String companyName;
  final bool isFleetMode;
  final VoidCallback? onOpenGallery; // used by SimpleCameraScaffold
  final VoidCallback? onOpenSettings; // used by SimpleCameraScaffold
  final VoidCallback? onSwitchToBusinessMode; // used by SimpleCameraScaffold; null in fleet mode

  const CameraScreen({
    Key? key,
    required this.category,
    required this.userName,
    required this.companyName,
    this.isFleetMode = true,
    this.onOpenGallery,
    this.onOpenSettings,
    this.onSwitchToBusinessMode,
  }) : super(key: key);

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;

  // Zoom parameters
  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  double _baseZoom = 1.0;
  bool _showZoomIndicator = false;
  Timer? _zoomIndicatorTimer;

  // Flash parameters
  FlashMode _flashMode = FlashMode.auto;

  // Photo session thumbnail
  File? _thumbnailFile;

  // Capture feedback
  bool _isFlashing = false;

  // Viewfinder live watermark parameters
  String _liveAddress = 'Fetching live address...';
  String _liveGps = 'Fetching GPS coordinates...';
  String _liveTime = '';
  Timer? _liveTimeTimer;
  StreamSubscription<Position>? _gpsSubscription;
  Position? _currentPosition;

  // Satellite map tile
  Uint8List? _mapTileBytes;
  bool _isFetchingMapTile = false;

  // Device orientation tracking
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  int _uiQuarterTurns = 0;

  bool _isCheckingPermissions = true;
  bool _cameraPermissionDenied = false;
  bool _locationPermissionDenied = false;

  @override
  void initState() {
    super.initState();
    _checkAndRequestPermissions();
    _loadLastPhotoThumbnail();
    _startOrientationListener();
  }

  Future<void> _checkAndRequestPermissions() async {
    if (!mounted) return;
    setState(() {
      _isCheckingPermissions = true;
      _cameraPermissionDenied = false;
      _locationPermissionDenied = false;
    });

    final cameraStatus = await Permission.camera.status;
    final locationStatus = await Permission.location.status;

    if (cameraStatus.isGranted &&
        (locationStatus.isGranted || locationStatus.isLimited)) {
      if (mounted) {
        setState(() {
          _isCheckingPermissions = false;
        });
      }
      _initializeCamera();
      _startLiveWatermarkUpdates();
      return;
    }

    final Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.location,
    ].request();

    final hasCamera = statuses[Permission.camera] == PermissionStatus.granted;
    final hasLocation =
        statuses[Permission.location] == PermissionStatus.granted ||
        statuses[Permission.location] == PermissionStatus.limited;

    if (mounted) {
      setState(() {
        _isCheckingPermissions = false;
        _cameraPermissionDenied = !hasCamera;
        _locationPermissionDenied = !hasLocation;
      });
      if (hasCamera && hasLocation) {
        _initializeCamera();
        _startLiveWatermarkUpdates();
      }
    }
  }

  void _startOrientationListener() {
    _accelSubscription = accelerometerEventStream().listen((
      AccelerometerEvent event,
    ) {
      if (!mounted) return;
      int newTurns = _uiQuarterTurns;
      if (event.y > 6.0) {
        newTurns = 0; // Portrait Up
      } else if (event.y < -6.0) {
        newTurns = 2; // Portrait Down
      } else if (event.x > 6.0) {
        newTurns = 1; // Top points Left
      } else if (event.x < -6.0) {
        newTurns = 3; // Top points Right
      }
      if (newTurns != _uiQuarterTurns) {
        setState(() {
          _uiQuarterTurns = newTurns;
        });
      }
    });
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw CameraException(
          'NoCameras',
          'No cameras available on this device.',
        );
      }

      // Find back camera
      int backCameraIndex = _cameras.indexWhere(
        (cam) => cam.lensDirection == CameraLensDirection.back,
      );
      if (backCameraIndex == -1) backCameraIndex = 0;
      _selectedCameraIndex = backCameraIndex;

      _controller = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );

      await _controller!.initialize();

      // Get zoom levels
      _minZoom = await _controller!.getMinZoomLevel();
      _maxZoom = await _controller!.getMaxZoomLevel();
      _currentZoom = _minZoom;

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to initialize camera: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadLastPhotoThumbnail() async {
    try {
      final photos = await DatabaseService().getPhotosByCategory(
        widget.category,
      );
      if (photos.isNotEmpty && mounted) {
        setState(() {
          _thumbnailFile = File(photos.first.filePath);
        });
      }
    } catch (e) {
      debugPrint('Error loading last thumbnail: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _zoomIndicatorTimer?.cancel();
    _liveTimeTimer?.cancel();
    _gpsSubscription?.cancel();
    _accelSubscription?.cancel();
    super.dispose();
  }

  // Zoom Pinch Handlers
  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoom = _currentZoom;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    if (_controller == null || !_controller!.value.isInitialized) return;

    double newZoom = _baseZoom * details.scale;
    newZoom = newZoom.clamp(_minZoom, _maxZoom);

    if (newZoom != _currentZoom) {
      setState(() {
        _currentZoom = newZoom;
        _showZoomIndicator = true;
      });
      // Fire and forget to avoid blocking gesture stream
      _controller!.setZoomLevel(newZoom);

      _zoomIndicatorTimer?.cancel();
      _zoomIndicatorTimer = Timer(const Duration(seconds: 1), () {
        if (mounted) {
          setState(() {
            _showZoomIndicator = false;
          });
        }
      });
    }
  }

  int _selectedCameraIndex = 0;

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;

    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    final CameraDescription newCamera = _cameras[_selectedCameraIndex];

    await _controller?.dispose();

    _controller = CameraController(
      newCamera,
      ResolutionPreset.veryHigh,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      _minZoom = await _controller!.getMinZoomLevel();
      _maxZoom = await _controller!.getMaxZoomLevel();
      _currentZoom = _minZoom;

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('Error switching camera: $e');
    }
  }

  // Flash Toggle Handlers
  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    FlashMode newMode;
    switch (_flashMode) {
      case FlashMode.auto:
        newMode = FlashMode.always;
        break;
      case FlashMode.always:
        newMode = FlashMode.off;
        break;
      case FlashMode.off:
      default:
        newMode = FlashMode.auto;
        break;
    }

    try {
      await _controller!.setFlashMode(newMode);
      setState(() {
        _flashMode = newMode;
      });
    } catch (e) {
      debugPrint('Error toggling flash: $e');
    }
  }

  IconData _getFlashIcon() {
    switch (_flashMode) {
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
      default:
        return Icons.flash_auto;
    }
  }

  String _getFlashLabel() {
    switch (_flashMode) {
      case FlashMode.always:
        return 'ON';
      case FlashMode.off:
        return 'OFF';
      case FlashMode.auto:
      default:
        return 'AUTO';
    }
  }

  // Shutter action
  Future<void> _takePicture() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _controller!.value.isTakingPicture) {
      return;
    }

    try {
      // 1. Capture the photo
      final XFile file = await _controller!.takePicture();

      // 2. Play white flash overlay & increment counter
      setState(() {
        _isFlashing = true;
      });

      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {
            _isFlashing = false;
          });
        }
      });

      // 3. Kick off async watermark/save sequence (Fire & Forget)
      _processPhotoInBackground(
        originalFile: File(file.path),
        category: widget.category,
        position: _currentPosition,
        address: _liveAddress,
        mapTileBytes: _mapTileBytes,
      );
    } catch (e) {
      debugPrint('Error capturing photo: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Capture error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _processPhotoInBackground({
    required File originalFile,
    required String category,
    required Position? position,
    required String address,
    Uint8List? mapTileBytes,
  }) async {
    final String pathToCheck = originalFile.path;
    DatabaseService.incrementProcessing();
    try {
      // 1. Use the passed-in live location if available, otherwise fetch location (fallback)
      Position? finalPosition = position;
      String finalAddress = address;

      if (finalPosition == null || finalAddress.startsWith('Fetching')) {
        final locationData = await LocationService.getLocationWithAddress();
        if (locationData != null) {
          finalPosition = locationData['position'] as Position;
          finalAddress = locationData['address'] ?? 'Address unavailable';
        }
      }

      final gpsStr = finalPosition != null
          ? LocationService.formatPosition(finalPosition)
          : 'Location unavailable';

      // 2. Fetch NTP Verified Time
      final verifiedTime = TimeService.getVerifiedTime();

      // 3. Add Watermark using Offscreen Canvas
      final watermarkedFile = await WatermarkService.addWatermark(
        imageFile: originalFile,
        userName: widget.userName,
        category: category,
        gpsCoordinates: gpsStr,
        address: finalAddress,
        companyName: widget.companyName,
        verifiedTime: verifiedTime,
        isFleetMode: widget.isFleetMode,
        mapTileBytes: mapTileBytes,
      );

      // 4. Save to permanent documents directory
      final savedPath = await StorageService.saveImageLocally(
        watermarkedFile,
        category,
        widget.userName,
      );

      if (savedPath != null) {
        // 5. Insert final record directly into database (only saved with stamp!)
        final finalRecord = PhotoRecord(
          filePath: savedPath,
          category: category,
          userName: widget.userName,
          latitude: finalPosition?.latitude ?? 0.0,
          longitude: finalPosition?.longitude ?? 0.0,
          address: finalAddress,
          timestamp: DateFormat('dd-MMM-yyyy hh:mm a').format(verifiedTime),
          createdAt: DateTime.now().toIso8601String(),
        );
        await DatabaseService().insertPhoto(finalRecord);

        // Update the thumbnail with the final watermarked photo file
        if (mounted) {
          setState(() {
            _thumbnailFile = File(savedPath);
          });
        }
      } else {
        throw Exception("Failed to save image to storage");
      }
    } catch (e) {
      debugPrint('Background processing error for $pathToCheck: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save photo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      DatabaseService.decrementProcessing();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityService().isConnected,
      builder: (context, isConnected, child) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: _isCheckingPermissions
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : (_cameraPermissionDenied || _locationPermissionDenied)
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _cameraPermissionDenied
                                ? Icons.camera_alt_outlined
                                : Icons.location_on_outlined,
                            color: Colors.white70,
                            size: 64,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            _cameraPermissionDenied
                                ? 'Camera Permission Required'
                                : 'Location Permission Required',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _cameraPermissionDenied
                                ? 'Please enable camera access in your device settings to capture proof photos with GPS Camera - GeoProof.'
                                : 'Please enable location access in your device settings to stamp verified GPS coordinates on your photos.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 32),
                          ElevatedButton(
                            onPressed: () async {
                              await openAppSettings();
                              _checkAndRequestPermissions();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Open Settings'),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'Go Back',
                              style: TextStyle(color: Colors.white54),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : !_isCameraInitialized
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      // Viewfinder
                      _buildPreview(),

                      // Dark Gradients on top and bottom for UI readability
                      _buildUIOverlayGradients(),

                      // Zoom Indicator (pinch feedback)
                      _buildZoomIndicator(),

                      // Visual Flash Feedback Overlay
                      _buildFlashOverlay(),

                      // Live Viewfinder Watermark Overlay (Mockup styling)
                      _buildLiveWatermarkOverlay(),

                      // Zoom Preset Buttons (0.5x / 1x / 2x)
                      _buildZoomPresetButtons(),

                      // Internet overlay rendered BEFORE top/bottom controls so controls are accessible
                      if (!isConnected)
                        Positioned.fill(
                          child: NoInternetOverlay(
                            onRetry: () =>
                                ConnectivityService().checkInitialConnection(),
                          ),
                        ),

                      // Top Controls (Close, Category Pill, Flash)
                      _buildTopBarControls(context, isConnected),

                      // Bottom Controls (Gallery, Shutter, Settings/Back)
                      _buildBottomBarControls(context, isConnected),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildPreview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double screenRatio = constraints.maxWidth / constraints.maxHeight;
        final double cameraRatio = _controller!.value.aspectRatio;

        // In portrait mode, aspect ratio of camera controller is height/width (landscape aspect ratio)
        // so to correct for portrait display, we scale it
        final scale = 1 / (cameraRatio * screenRatio);

        return GestureDetector(
          onScaleStart: _handleScaleStart,
          onScaleUpdate: _handleScaleUpdate,
          behavior: HitTestBehavior.translucent,
          child: ClipRect(
            child: Transform.scale(
              scale: scale < 1 ? 1 / scale : scale,
              child: Center(child: CameraPreview(_controller!)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUIOverlayGradients() {
    return Positioned.fill(
      child: Column(
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black.withOpacity(0.7), Colors.transparent],
              ),
            ),
          ),
          const Spacer(),
          Container(
            height: 160,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black.withOpacity(0.7), Colors.transparent],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBarControls(BuildContext context, bool isConnected) {
    final bool isTablet = Responsive.isTablet(context);
    final Size screenSize = MediaQuery.of(context).size;
    final bool showTitlePill =
        math.min(screenSize.width, screenSize.height) >= 700;

    return Positioned(
      top: isTablet ? 22 : 16,
      left: isTablet ? 30 : 16,
      right: isTablet ? 30 : 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double reservedSideSpace = isTablet ? 320.0 : 185.0;
          final double titleMaxWidth = math.min(
            isTablet ? 560.0 : 420.0,
            math.max(0.0, constraints.maxWidth - reservedSideSpace),
          );

          return SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CameraRoundButton(
                        icon: widget.isFleetMode
                            ? Icons.close
                            : Icons.settings_outlined,
                        onTap: widget.isFleetMode
                            ? () => Navigator.pop(context)
                            : (widget.onOpenSettings ?? () {}),
                      ),
                      if (!widget.isFleetMode &&
                          widget.onSwitchToBusinessMode != null) ...[
                        const SizedBox(width: 8),
                        _CameraRoundButton(
                          icon: Icons.business_center_outlined,
                          onTap: widget.onSwitchToBusinessMode!,
                        ),
                      ],
                    ],
                  ),
                ),
                if (showTitlePill && titleMaxWidth > 0)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: titleMaxWidth),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white24),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.isFleetMode
                            ? widget.category
                            : AppConstants.appName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTablet ? 16 : 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: isConnected ? _toggleFlash : null,
                    child: Opacity(
                      opacity: isConnected ? 1.0 : 0.5,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getFlashIcon(),
                              color: Colors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _getFlashLabel(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildZoomIndicator() {
    if (!_showZoomIndicator) return const SizedBox.shrink();
    return Positioned(
      bottom: 120,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24),
          ),
          child: Text(
            '${_currentZoom.toStringAsFixed(1)}x',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFlashOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _isFlashing ? 0.8 : 0.0,
          duration: const Duration(milliseconds: 50),
          child: Container(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildBottomBarControls(BuildContext context, bool isConnected) {
    final bool isTablet = Responsive.isTablet(context);
    final double sideButtonSize = isTablet ? 64.0 : 60.0;
    final double shutterSize = isTablet ? 88.0 : 84.0;
    final double shutterInnerSize = isTablet ? 70.0 : 68.0;

    return Positioned(
      bottom: isTablet ? 30 : 24,
      left: isTablet ? 30 : 24,
      right: isTablet ? 30 : 24,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left button: camera flip — available in both fleet and simple mode
              GestureDetector(
                onTap: isConnected ? _switchCamera : null,
                child: Opacity(
                  opacity: isConnected ? 1.0 : 0.5,
                  child: Container(
                    width: sideButtonSize,
                    height: sideButtonSize,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 2),
                    ),
                    child: const Icon(
                      Icons.flip_camera_ios,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),

              // Shutter Button
              GestureDetector(
                onTap: isConnected ? _takePicture : null,
                child: Opacity(
                  opacity: isConnected ? 1.0 : 0.5,
                  child: Container(
                    width: shutterSize,
                    height: shutterSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: Center(
                      child: Container(
                        width: shutterInnerSize,
                        height: shutterInnerSize,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Gallery Shortcut with Thumbnail
              ValueListenableBuilder<bool>(
                valueListenable: DatabaseService.isProcessingPhoto,
                builder: (context, isProcessing, child) {
                  return GestureDetector(
                    onTap: isProcessing
                        ? null
                        : () {
                            if (widget.onOpenGallery != null) {
                              widget.onOpenGallery!();
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const GalleryScreen(),
                                ),
                              ).then((_) => _loadLastPhotoThumbnail());
                            }
                          },
                    child: Container(
                      width: sideButtonSize,
                      height: sideButtonSize,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isProcessing ? Colors.white30 : Colors.white24,
                          width: 2,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _thumbnailFile != null &&
                                    _thumbnailFile!.existsSync()
                                ? Image.file(_thumbnailFile!, fit: BoxFit.cover)
                                : const Icon(
                                    Icons.photo_library,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                            if (isProcessing)
                              Container(
                                color: Colors.black45,
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Zoom preset buttons: 0.5x · 1x · 2x
  Widget _buildZoomPresetButtons() {
    final bool isTablet = Responsive.isTablet(context);
    final presets = [
      if (_minZoom <= 0.5) 0.5,
      1.0,
      if (_maxZoom >= 2.0) 2.0,
    ];
    return Positioned(
      bottom: isTablet ? 132 : 120,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: presets.map((preset) {
              final clamped = preset.clamp(_minZoom, _maxZoom);
              final isActive = (_currentZoom - clamped).abs() < 0.15;
              return GestureDetector(
                onTap: () {
                  if (_controller == null ||
                      !_controller!.value.isInitialized) {
                    return;
                  }
                  final zoom = clamped;
                  setState(() => _currentZoom = zoom); // update highlight immediately
                  _controller!.setZoomLevel(zoom);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    preset == 0.5 ? '.5x' : '${preset.toInt()}x',
                    style: TextStyle(
                      color: isActive ? Colors.black : Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _startLiveWatermarkUpdates() async {
    _updateLiveTime();
    _liveTimeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateLiveTime();
    });

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() {
          _liveGps = 'Location services disabled';
          _liveAddress = 'Please enable GPS';
        });
      }
      // Continue anyway in case they turn it on later, but we show the error
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() {
          _liveGps = 'Location permission required';
          _liveAddress = 'Please grant location access';
        });
      }
      return;
    }

    // Fire off an initial one-time fetch to get coordinates on screen ASAP
    Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        )
        .then((Position initialPosition) {
          if (!mounted) return;
          // Only apply if the stream hasn't already provided a more recent position
          if (_currentPosition == null) {
            _currentPosition = initialPosition;
            setState(() {
              _liveGps = LocationService.formatPosition(initialPosition);
            });
            _fetchMapTile(initialPosition.latitude, initialPosition.longitude);
            LocationService.getAddressFromPosition(initialPosition).then((
              address,
            ) {
              if (mounted && _currentPosition == initialPosition) {
                setState(() => _liveAddress = address);
              }
            });
          }
        })
        .catchError((e) {
          debugPrint('Initial GPS fetch error: $e');
        });

    // Start live GPS tracking stream
    _gpsSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen(
          (Position position) {
            _currentPosition = position;
            final formattedGps = LocationService.formatPosition(position);

            // Update coordinates instantly without waiting for address API
            if (mounted) {
              setState(() {
                _liveGps = formattedGps;
              });
            }

            // Fetch map tile (caches after first call)
            _fetchMapTile(position.latitude, position.longitude);

            // Fetch address asynchronously and update when ready
            LocationService.getAddressFromPosition(position).then((address) {
              if (mounted && _currentPosition == position) {
                setState(() {
                  _liveAddress = address;
                });
              }
            });
          },
          onError: (e) {
            debugPrint('Live GPS tracking error: $e');
          },
        );
  }

  Future<void> _fetchMapTile(double lat, double lon) async {
    if (_isFetchingMapTile) return;
    _isFetchingMapTile = true;
    try {
      final bytes = await MapService.getMapTile(lat, lon);
      if (mounted && bytes != null) {
        setState(() => _mapTileBytes = bytes);
      }
    } finally {
      _isFetchingMapTile = false;
    }
  }

  void _updateLiveTime() {
    final now = DateTime.now();
    final formatted = DateFormat('dd-MMM-yyyy hh:mm a').format(now);
    if (mounted) {
      setState(() {
        _liveTime = formatted;
      });
    }
  }

  Widget _buildLiveWatermarkOverlay() {
    final size = MediaQuery.of(context).size;
    final bool isTablet = Responsive.isTablet(context);
    final double shortestSide = math.min(size.width, size.height);
    final double horizontalMargin = isTablet ? 30.0 : 16.0;
    final bool isCompactWatermark = shortestSide < 700;

    final double bannerWidth = math.min(
      size.width - (horizontalMargin * 2),
      isTablet ? 640.0 : double.infinity,
    );

    // Scale fonts/spacing relative to the narrow screen edge (390pt baseline).
    final double scale = shortestSide / 390.0;
    final double titleFs = (15.0 * scale).clamp(11.0, 20.0);
    final double bodyFs = (11.0 * scale).clamp(9.0, 15.0);
    final double smallFs = (9.5 * scale).clamp(7.5, 13.0);
    final double pad = (10.0 * scale).clamp(8.0, 16.0);
    final double iconSz = (13.0 * scale).clamp(11.0, 17.0);
    // Map thumbnail: fixed square, sized proportionally
    final double mapSize = (shortestSide * 0.20).clamp(56.0, 88.0);

    // Text column — built first so IntrinsicHeight can size the map to match.
    Widget textColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.isFleetMode) ...[
          Text(
            widget.companyName.isNotEmpty
                ? widget.companyName
                : AppConstants.appBranding,
            style: TextStyle(
              color: const Color(0xFFFFB300),
              fontSize: titleFs,
              fontWeight: FontWeight.bold,
              height: 1.15,
            ),
          ),
          if (!isCompactWatermark) ...[
            SizedBox(height: pad * 0.2),
            Text(
              'Category: ${widget.category} | Name: ${widget.userName}',
              style: TextStyle(
                color: Colors.white,
                fontSize: bodyFs,
                height: 1.2,
              ),
            ),
          ],
        ] else ...[
          Text(
            () {
              final hasName = widget.userName.isNotEmpty;
              final hasCompany = widget.companyName.isNotEmpty;
              if (hasName && hasCompany) {
                return '${widget.userName} · ${widget.companyName}';
              }
              if (hasName) return widget.userName;
              if (hasCompany) return widget.companyName;
              return AppConstants.appBranding;
            }(),
            style: TextStyle(
              color: const Color(0xFFFFB300),
              fontSize: titleFs,
              fontWeight: FontWeight.bold,
              height: 1.15,
            ),
          ),
        ],
        SizedBox(height: pad * 0.4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.location_on, color: const Color(0xFFFFB300), size: iconSz),
            SizedBox(width: pad * 0.35),
            Expanded(
              child: Text(
                _liveAddress,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: bodyFs,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        SizedBox(height: pad * 0.25),
        Row(
          children: [
            Icon(Icons.my_location, color: Colors.white54, size: iconSz),
            SizedBox(width: pad * 0.35),
            Flexible(
              child: Text(
                _liveGps,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: smallFs,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: pad * 0.25),
        Row(
          children: [
            Icon(Icons.access_time, color: Colors.white54, size: iconSz),
            SizedBox(width: pad * 0.35),
            Flexible(
              child: Text(
                _liveTime,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: smallFs,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        if (!widget.isFleetMode && !isCompactWatermark) ...[
          SizedBox(height: pad * 0.25),
          Text(
            'GPS Camera - GeoProof',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: smallFs,
              height: 1.3,
            ),
          ),
        ],
      ],
    );

    // Map thumbnail — fixed square, sized proportionally but capped, with a
    // subtle ring + shadow so it reads as a distinct "chip" against the photo.
    Widget mapThumb = Container(
      width: mapSize,
      height: mapSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7.5),
        child: _mapTileBytes != null
            ? Image.memory(
                _mapTileBytes!,
                fit: BoxFit.cover,
                width: mapSize,
                height: mapSize,
              )
            : Container(
                color: Colors.grey[850],
                child: Icon(
                  Icons.map_outlined,
                  color: Colors.white38,
                  size: mapSize * 0.4,
                ),
              ),
      ),
    );

    Widget banner = Container(
      width: bannerWidth,
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: pad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.black.withValues(alpha: 0.68),
            Colors.black.withValues(alpha: 0.56),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          mapThumb,
          SizedBox(width: pad),
          Container(
            width: 1,
            height: mapSize * 0.85,
            color: Colors.white.withValues(alpha: 0.14),
          ),
          SizedBox(width: pad),
          Expanded(child: textColumn),
        ],
      ),
    );

    // Bottom offset: proportion of screen height (clears bottom controls).
    final double bottomOffset = isTablet ? 220.0 : size.height * 0.19;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      bottom: _uiQuarterTurns == 0
          ? bottomOffset
          : (_uiQuarterTurns == 2 ? null : null),
      top: _uiQuarterTurns == 2
          ? bottomOffset
          : (_uiQuarterTurns == 1 || _uiQuarterTurns == 3
                ? (size.height - bannerWidth) / 2
                : null),
      left: _uiQuarterTurns == 0 || _uiQuarterTurns == 2
          ? 0
          : (_uiQuarterTurns == 1 ? horizontalMargin : null),
      right: _uiQuarterTurns == 0 || _uiQuarterTurns == 2
          ? 0
          : (_uiQuarterTurns == 3 ? horizontalMargin : null),
      child: Center(
        child: RotatedBox(quarterTurns: _uiQuarterTurns, child: banner),
      ),
    );
  }
}

class _CameraRoundButton extends StatelessWidget {
  const _CameraRoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}
