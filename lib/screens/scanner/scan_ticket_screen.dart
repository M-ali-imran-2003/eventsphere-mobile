import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../models/scan_result_model.dart';
import '../../providers/attendee_provider.dart';
import '../../providers/event_provider.dart';
import '../../providers/scanner_provider.dart';
import '../../routes/app_router.dart';
import '../../services/lookup_exception.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_indicator.dart';

/// Organizer-only: camera QR scan + phone location -> check-in.
class ScanTicketScreen extends ConsumerWidget {
  const ScanTicketScreen({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final appBar = AppBar(title: const Text('Scan tickets'));

    return eventAsync.when(
      skipLoadingOnReload: true,
      loading: () => AppScaffold(appBar: appBar, body: const LoadingIndicator()),
      error: (e, _) => AppScaffold(
        appBar: appBar,
        body: ErrorView(
          message: apiErrorMessage(e),
          onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
        ),
      ),
      data: (event) {
        // Check-in compares the scanner location with the venue location.
        if (event.lat == null || event.lon == null) {
          return AppScaffold(
            appBar: appBar,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyView(
                      icon: Icons.location_off_rounded,
                      title: 'No venue location',
                      message:
                      'Ticket check-in compares your location with the venue. '
                          'Set the address on this event first.',
                    ),
                    FilledButton.icon(
                      onPressed: () => context.pushNamed(
                        AppRoutes.editEvent,
                        pathParameters: {'eventId': eventId},
                      ),
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Edit event'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return _ScannerView(eventId: eventId, eventTitle: event.title);
      },
    );
  }
}

enum _LocationStatus { checking, ready, denied, deniedForever, serviceOff, failed }

class _ScanOutcome {
  _ScanOutcome.success(this.result) : message = null;
  _ScanOutcome.failure(this.message) : result = null;

  final ScanResultModel? result;
  final String? message;

  bool get isSuccess => result != null;
}

class _ScannerView extends ConsumerStatefulWidget {
  const _ScannerView({required this.eventId, required this.eventTitle});

  final String eventId;
  final String eventTitle;

  @override
  ConsumerState<_ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends ConsumerState<_ScannerView> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 400,
  );

  _LocationStatus _location = _LocationStatus.checking;
  Position? _position;
  DateTime? _positionAt;

  bool _busy = false;
  bool _checking = false;
  String? _lastCode;
  DateTime? _lastAt;
  _ScanOutcome? _outcome;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmUpLocation());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- location

  /// Checks that location services are on and the permission is granted.
  Future<bool> _ensureLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) setState(() => _location = _LocationStatus.serviceOff);
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      if (mounted) setState(() => _location = _LocationStatus.denied);
      return false;
    }
    if (permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => _location = _LocationStatus.deniedForever);
      return false;
    }
    return true;
  }

  Future<Position> _fetchPosition() {
    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 12),
    );
  }

  void _storePosition(Position position) {
    _position = position;
    _positionAt = DateTime.now();
    if (mounted) setState(() => _location = _LocationStatus.ready);
  }

  /// Runs when the screen opens, so the first scan is fast.
  Future<void> _warmUpLocation() async {
    if (mounted) setState(() => _location = _LocationStatus.checking);
    if (!await _ensureLocation() || !mounted) return;
    try {
      _storePosition(await _fetchPosition());
    } catch (_) {
      if (mounted) setState(() => _location = _LocationStatus.failed);
    }
  }

  String _locationProblem() {
    switch (_location) {
      case _LocationStatus.serviceOff:
        return 'Location services are turned off. Turn them on to check tickets in.';
      case _LocationStatus.denied:
        return 'Location permission is needed to check tickets in.';
      case _LocationStatus.deniedForever:
        return 'Location permission is blocked. Enable it in the app settings.';
      default:
        return 'Could not get your location. Make sure GPS is on and try again.';
    }
  }

  /// A fresh position (or one from the last 20 seconds, for faster scanning).
  Future<Position> _currentPosition() async {
    final cached = _position;
    final at = _positionAt;
    if (cached != null && at != null && DateTime.now().difference(at) < const Duration(seconds: 20)) {
      return cached;
    }

    if (!await _ensureLocation()) throw LookupException(_locationProblem());

    try {
      final position = await _fetchPosition();
      _storePosition(position);
      return position;
    } catch (_) {
      if (mounted) setState(() => _location = _LocationStatus.failed);
      throw LookupException(_locationProblem());
    }
  }

  // ---------------------------------------------------------------- scanning

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        _handleCode(value);
        break;
      }
    }
  }

  Future<void> _handleCode(String code) async {
    final now = DateTime.now();
    if (_busy) return;
    // Ignore the same code for 3 seconds so a double read cannot double-submit.
    if (code == _lastCode && _lastAt != null && now.difference(_lastAt!) < const Duration(seconds: 3)) {
      return;
    }

    _busy = true;
    _lastCode = code;
    setState(() {
      _checking = true;
      _outcome = null;
    });

    try {
      final position = await _currentPosition();
      final result = await ref.read(scannerServiceProvider).checkIn(
        widget.eventId,
        qrCodeHash: code,
        latitude: position.latitude,
        longitude: position.longitude,
      );
      HapticFeedback.mediumImpact();
      ref.invalidate(eventAttendeesProvider(widget.eventId));
      if (!mounted) return;
      setState(() => _outcome = _ScanOutcome.success(result));
    } catch (e) {
      HapticFeedback.heavyImpact();
      if (!mounted) return;
      setState(() => _outcome = _ScanOutcome.failure(apiErrorMessage(e)));
    } finally {
      _busy = false;
      _lastAt = DateTime.now();
      if (mounted) setState(() => _checking = false);
    }
  }

  // ---------------------------------------------------------------------- UI

  Color get _frameColor {
    final outcome = _outcome;
    if (outcome == null) return Colors.white;
    return outcome.isSuccess ? AppColors.success : AppColors.error;
  }

  Widget _cameraArea() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) => _CameraError(
              error: error,
              onRetry: () => _controller.start(),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  border: Border.all(color: _frameColor, width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          if (_checking)
            Container(
              color: Colors.black45,
              child: const Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _locationBar() {
    final textTheme = Theme.of(context).textTheme;

    IconData icon;
    Color color;
    String text;
    String? actionLabel;
    VoidCallback? action;

    switch (_location) {
      case _LocationStatus.checking:
        icon = Icons.my_location_rounded;
        color = AppColors.brand600;
        text = 'Getting your location...';
        break;
      case _LocationStatus.ready:
        icon = Icons.location_on_rounded;
        color = AppColors.success;
        final accuracy = _position?.accuracy;
        text = accuracy != null
            ? 'Location ready (about ${accuracy.round()} m accuracy)'
            : 'Location ready';
        break;
      case _LocationStatus.denied:
        icon = Icons.location_disabled_rounded;
        color = AppColors.warning;
        text = 'Location permission is needed to check tickets in.';
        actionLabel = 'Allow';
        action = _warmUpLocation;
        break;
      case _LocationStatus.deniedForever:
        icon = Icons.location_disabled_rounded;
        color = AppColors.warning;
        text = 'Location permission is blocked. Enable it in the app settings.';
        actionLabel = 'Settings';
        action = () => Geolocator.openAppSettings();
        break;
      case _LocationStatus.serviceOff:
        icon = Icons.location_off_rounded;
        color = AppColors.warning;
        text = 'Location services are turned off.';
        actionLabel = 'Turn on';
        action = () => Geolocator.openLocationSettings();
        break;
      case _LocationStatus.failed:
        icon = Icons.error_outline_rounded;
        color = AppColors.error;
        text = 'Could not get your location.';
        actionLabel = 'Retry';
        action = _warmUpLocation;
        break;
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: textTheme.bodyMedium)),
          if (actionLabel != null) TextButton(onPressed: action, child: Text(actionLabel)),
        ],
      ),
    );
  }

  Widget _resultCard() {
    final textTheme = Theme.of(context).textTheme;

    if (_checking) {
      return AppCard(
        child: Row(
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 14),
            Text('Checking in...', style: textTheme.titleMedium),
          ],
        ),
      );
    }

    final outcome = _outcome;
    if (outcome == null) {
      return AppCard(
        child: Row(
          children: [
            const Icon(Icons.qr_code_scanner_rounded, color: AppColors.brand600, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Point the camera at a ticket QR code.',
                style: textTheme.titleSmall,
              ),
            ),
          ],
        ),
      );
    }

    if (outcome.isSuccess) {
      final result = outcome.result!;
      final details = [
        if (result.checkInTime != null) 'Checked in at ${formatTime(result.checkInTime!)}',
        if (result.distanceMeters != null) '${result.distanceMeters!.round()} m from the venue',
      ].join(' • ');

      return AppCard(
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.assignedName,
                    style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (result.tierName != null) Text(result.tierName!, style: textTheme.bodyLarge),
                  if (details.isNotEmpty) Text(details, style: textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.cancel_rounded, color: AppColors.error, size: 44),
          const SizedBox(width: 14),
          Expanded(child: Text(outcome.message ?? 'Check-in failed.', style: textTheme.bodyLarge)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Scan tickets'),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final unavailable = state.torchState == TorchState.unavailable;
              return IconButton(
                tooltip: 'Flashlight',
                icon: Icon(
                  state.torchState == TorchState.on
                      ? Icons.flash_on_rounded
                      : Icons.flash_off_rounded,
                ),
                onPressed: unavailable ? null : () => _controller.toggleTorch(),
              );
            },
          ),
          IconButton(
            tooltip: 'Switch camera',
            icon: const Icon(Icons.cameraswitch_rounded),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.eventTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _cameraArea()),
              const SizedBox(height: 12),
              _locationBar(),
              const SizedBox(height: 8),
              _resultCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error, required this.onRetry});

  final MobileScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;

    return Container(
      color: Colors.black87,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied ? Icons.no_photography_rounded : Icons.error_outline_rounded,
              color: Colors.white,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              denied
                  ? 'Camera permission is needed to scan tickets.'
                  : 'The camera could not start.'
                  '${error.errorDetails?.message != null ? '\n${error.errorDetails!.message}' : ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: denied ? () => Geolocator.openAppSettings() : onRetry,
              child: Text(denied ? 'Open settings' : 'Try again'),
            ),
            if (denied)
              TextButton(
                onPressed: onRetry,
                child: const Text(
                  'I allowed it, try again',
                  style: TextStyle(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}