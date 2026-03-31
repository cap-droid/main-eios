import 'package:eios/data/models/accepted_attendance.dart';
import 'package:eios/data/repositories/brs_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'bloc/attendance_bloc.dart';
import 'bloc/attendance_event.dart';
import 'bloc/attendance_state.dart';

class AttendanceCodeScreen extends StatelessWidget {
  const AttendanceCodeScreen({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AttendanceBloc(
        repository: context.read<BrsRepository>(),
      ),
      child: _AttendanceView(isActive: isActive),
    );
  }
}

class _AttendanceView extends StatefulWidget {
  const _AttendanceView({required this.isActive});

  final bool isActive;

  @override
  State<_AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends State<_AttendanceView>
    with WidgetsBindingObserver {
  static const _accentButton = Color(0xFF6C3F99);

  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode();

  MobileScannerController? _scannerController;
  bool _isCameraInitialized = false;
  bool _isScannerEnabled = false;
  bool _hasManualCode = false;
  String? _lastScannedCode;

  bool get _isActive => widget.isActive;
  bool get _supportsScanner =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _codeController.addListener(_handleCodeChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _codeController
      ..removeListener(_handleCodeChanged)
      ..dispose();
    _codeFocusNode.dispose();
    _disposeCamera();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _AttendanceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isActive && oldWidget.isActive) {
      _disableScanner();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isActive || !_supportsScanner || !_isScannerEnabled) {
      return;
    }

    switch (state) {
      case AppLifecycleState.resumed:
        _initializeCamera();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _disposeCamera();
        break;
    }
  }

  void _handleCodeChanged() {
    final hasManualCode = _codeController.text.trim().isNotEmpty;
    if (hasManualCode != _hasManualCode && mounted) {
      setState(() {
        _hasManualCode = hasManualCode;
      });
    }
  }

  Future<void> _initializeCamera() async {
    if (!mounted || _isCameraInitialized || !_supportsScanner || !_isScannerEnabled) {
      return;
    }

    await _disposeCamera();
    if (!mounted) {
      return;
    }

    try {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        autoStart: true,
      );
      _isCameraInitialized = true;
      if (mounted) {
        setState(() {});
      }
    } catch (error) {
      debugPrint('Error initializing camera: $error');
      _isCameraInitialized = false;
      _isScannerEnabled = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _enableScanner() async {
    if (!_supportsScanner || !_isActive) {
      return;
    }

    FocusScope.of(context).unfocus();
    _isScannerEnabled = true;
    if (mounted) {
      setState(() {});
    }
    await _initializeCamera();
  }

  Future<void> _disableScanner() async {
    _isScannerEnabled = false;
    _lastScannedCode = null;
    await _disposeCamera();
  }

  Future<void> _disposeCamera() async {
    _isCameraInitialized = false;
    if (_scannerController != null) {
      try {
        await _scannerController!.stop();
      } catch (_) {}
      try {
        await _scannerController!.dispose();
      } catch (_) {}
    }

    _scannerController = null;
    if (mounted) {
      setState(() {});
    }
  }

  void _submitCode(BuildContext context) {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      return;
    }

    FocusScope.of(context).unfocus();
    context.read<AttendanceBloc>().add(AttendanceCodeSubmitted(code));
  }

  void _handleBarcode(BarcodeCapture capture) {
    if (!_isActive || !mounted) {
      return;
    }

    final state = context.read<AttendanceBloc>().state;
    if (state.isLoading || state.isScannerLocked) {
      return;
    }

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) {
      return;
    }

    final code = barcodes.first.displayValue;
    if (code != null && code.isNotEmpty && code != _lastScannedCode) {
      _lastScannedCode = code;
      context.read<AttendanceBloc>().add(AttendanceCodeSubmitted(code));
    }
  }

  void _showSuccessDialog(AcceptedAttendance attendance) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 10),
            Text('Успешно'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (attendance.disciplineTitle != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Дисциплина: ${attendance.disciplineTitle}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            if (attendance.date != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('Дата: ${attendance.date}'),
              ),
            if (attendance.teacher != null)
              Text(
                'Преподаватель: ${attendance.teacher!.fio ?? "Не указан"}',
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          toolbarHeight: 48,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          title: const Text(
            'Отметка посещаемости',
            style: TextStyle(color: Colors.black),
          ),
        ),
        body: BlocListener<AttendanceBloc, AttendanceState>(
          listener: (context, state) {
            if (state.status == AttendanceStatus.success &&
                state.successResult != null) {
              _showSuccessDialog(state.successResult!);
              _codeController.clear();
              _lastScannedCode = null;
              context.read<AttendanceBloc>().add(AttendanceResultHandled());
            }

            if (state.status == AttendanceStatus.error &&
                state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 2),
                ),
              );
              _lastScannedCode = null;
              context.read<AttendanceBloc>().add(AttendanceResultHandled());
            }
          },
          child: BlocBuilder<AttendanceBloc, AttendanceState>(
            builder: (context, state) {
              final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
              final keyboardVisible = keyboardInset > 0;

              return AnimatedPadding(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(bottom: keyboardInset),
                child: Column(
                  children: [
                    Expanded(
                      flex: keyboardVisible ? 2 : 3,
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Stack(
                            children: [
                              Container(
                                margin: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Theme.of(context).primaryColor,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: (!_isScannerEnabled &&
                                              _supportsScanner &&
                                              _isActive)
                                          ? _enableScanner
                                          : null,
                                      child: _buildScannerView(),
                                    ),
                                  ),
                                ),
                              ),
                              if (state.isLoading)
                                Container(
                                  margin: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              if (!state.isLoading &&
                                  _isActive &&
                                  _supportsScanner &&
                                  _isCameraInitialized)
                                Positioned(
                                  top: 28,
                                  left: 28,
                                  right: 28,
                                  child: Row(
                                    children: [
                                      const Expanded(child: SizedBox()),
                                      Expanded(
                                        flex: 3,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black54,
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                          ),
                                          child: const Text(
                                            'Наведите камеру на QR-код',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Material(
                                            color: Colors.black54,
                                            shape: const CircleBorder(),
                                            child: InkWell(
                                              customBorder:
                                                  const CircleBorder(),
                                              onTap: _disableScanner,
                                              child: const Padding(
                                                padding: EdgeInsets.all(10),
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: keyboardVisible ? 3 : 2,
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: keyboardVisible ? 0 : 220,
                          ),
                          child: Column(
                            mainAxisAlignment: keyboardVisible
                                ? MainAxisAlignment.start
                                : MainAxisAlignment.spaceEvenly,
                            children: [
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: _accentButton,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Text(
                                        'ИЛИ',
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        height: 1,
                                        color: _accentButton,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: keyboardVisible ? 14 : 0),
                              const Text(
                                'Введите код вручную',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),
                              SizedBox(height: keyboardVisible ? 14 : 0),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const Expanded(child: SizedBox()),
                                  Expanded(
                                    flex: 6,
                                    child: TextField(
                                      controller: _codeController,
                                      focusNode: _codeFocusNode,
                                      enabled: !state.isLoading,
                                      decoration: InputDecoration(
                                        hintText: 'Код',
                                        hintStyle: TextStyle(
                                          color: Colors.grey.shade500,
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          borderSide: const BorderSide(
                                            color: _accentButton,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          borderSide: const BorderSide(
                                            color: _accentButton,
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          borderSide: const BorderSide(
                                            color: _accentButton,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        letterSpacing: 2,
                                        color: Colors.black,
                                      ),
                                      onSubmitted: (_) {
                                        if (!state.isLoading && _hasManualCode) {
                                          _submitCode(context);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Center(
                                      child: IconButton.filled(
                                        onPressed:
                                            state.isLoading || !_hasManualCode
                                            ? null
                                            : () => _submitCode(context),
                                        style: IconButton.styleFrom(
                                          backgroundColor: _accentButton,
                                          disabledBackgroundColor:
                                              _accentButton.withValues(alpha: 0.3),
                                          foregroundColor: Colors.white,
                                        ),
                                        icon: const Icon(Icons.send_rounded),
                                        tooltip: 'Отправить код',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (!keyboardVisible) const SizedBox(height: 4),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildScannerView() {
    if (!_supportsScanner) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.keyboard_alt_outlined,
                  color: Colors.white54,
                  size: 64,
                ),
                SizedBox(height: 16),
                Text(
                  'На Windows доступен ручной ввод кода',
                  style: TextStyle(color: Colors.white54),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_isScannerEnabled) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.qr_code_scanner, color: Colors.white70, size: 84),
                SizedBox(height: 16),
                Text(
                  'Нажмите, чтобы включить камеру',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_isCameraInitialized || _scannerController == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return MobileScanner(
      controller: _scannerController,
      onDetect: _handleBarcode,
    );
  }
}
