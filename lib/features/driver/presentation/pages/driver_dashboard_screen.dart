import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/driver_shipment.dart';
import '../providers/driver_provider.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen>
    with WidgetsBindingObserver {
  Timer? _locationTimer;
  int? _sharingShipmentId;
  bool _actionInProgress = false;
  bool _publishingLocation = false;
  Completer<void>? _locationPublishCompletion;
  String? _trackingMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DriverProvider>().loadAssignedShipments();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<DriverProvider>().loadAssignedShipments();
    } else {
      unawaited(_pauseSharing());
    }
  }

  Future<void> _startOrResume(DriverShipment shipment) async {
    if (_actionInProgress) return;
    setState(() {
      _actionInProgress = true;
      _trackingMessage = null;
    });

    try {
      final provider = context.read<DriverProvider>();
      final currentSharingId = _sharingShipmentId;
      if (currentSharingId != null && currentSharingId != shipment.shipmentId) {
        _sharingShipmentId = null;
        _locationTimer?.cancel();
        _locationTimer = null;
        await _waitForLocationPublish();
        await provider.stopSharing(currentSharingId);
      }

      final position = await _currentPosition(shipment.maximumAccuracyMeters);
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        throw StateError(
          'Le partage GPS démarre uniquement application ouverte.',
        );
      }
      if (!shipment.isOutForDelivery) {
        await provider.startDelivery(shipment.shipmentId);
      }
      await _publishPosition(shipment, position);
      if (!mounted) return;

      setState(() {
        _sharingShipmentId = shipment.shipmentId;
        _trackingMessage =
            'Partage GPS actif pendant que l’application reste ouverte.';
      });
      _scheduleLocationUpdates(shipment);
      await provider.loadAssignedShipments();
    } catch (error) {
      if (mounted) {
        setState(() {
          _trackingMessage = _readableError(error);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _actionInProgress = false);
      }
    }
  }

  Future<void> _stopSharing() async {
    final shipmentId = _sharingShipmentId;
    if (shipmentId == null || _actionInProgress) return;

    setState(() {
      _actionInProgress = true;
      _trackingMessage = null;
    });
    _locationTimer?.cancel();
    _locationTimer = null;
    _sharingShipmentId = null;

    try {
      final provider = context.read<DriverProvider>();
      await _waitForLocationPublish();
      await provider.stopSharing(shipmentId);
      if (mounted) {
        setState(() => _trackingMessage = 'Partage GPS arrêté.');
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _trackingMessage =
              'Arrêt du partage non confirmé par le serveur : ${_readableError(error)}';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _actionInProgress = false);
      }
    }
  }

  Future<void> _pauseSharing() async {
    final shipmentId = _sharingShipmentId;
    if (shipmentId == null) return;

    _locationTimer?.cancel();
    _locationTimer = null;
    _sharingShipmentId = null;

    try {
      final provider = context.read<DriverProvider>();
      await _waitForLocationPublish();
      await provider.stopSharing(shipmentId);
      if (mounted) {
        setState(() => _trackingMessage = 'GPS suspendu en arrière-plan.');
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _trackingMessage =
              'La suspension GPS n’a pas été confirmée par le serveur : ${_readableError(error)}';
        });
      }
    }
  }

  void _scheduleLocationUpdates(DriverShipment shipment) {
    _locationTimer?.cancel();
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        shipment.locationUpdateIntervalSeconds <= 0) {
      return;
    }

    _locationTimer = Timer.periodic(
      Duration(seconds: shipment.locationUpdateIntervalSeconds),
      (_) => unawaited(_publishCurrentPosition(shipment)),
    );
  }

  Future<void> _publishCurrentPosition(DriverShipment shipment) async {
    if (_publishingLocation ||
        _sharingShipmentId != shipment.shipmentId ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }

    _publishingLocation = true;
    final completion = Completer<void>();
    _locationPublishCompletion = completion;
    try {
      final position = await _currentPosition(shipment.maximumAccuracyMeters);
      if (!mounted ||
          _sharingShipmentId != shipment.shipmentId ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      await _publishPosition(shipment, position);
      if (mounted) {
        setState(() {
          _trackingMessage =
              'Position envoyée à ${TimeOfDay.fromDateTime(position.timestamp).format(context)}.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _trackingMessage = _readableError(error));
      }
    } finally {
      _publishingLocation = false;
      completion.complete();
      if (identical(_locationPublishCompletion, completion)) {
        _locationPublishCompletion = null;
      }
    }
  }

  Future<void> _waitForLocationPublish() async {
    await _locationPublishCompletion?.future;
  }

  Future<void> _publishPosition(DriverShipment shipment, Position position) {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      throw StateError('La position GPS n’a pas été envoyée en arrière-plan.');
    }
    return context.read<DriverProvider>().publishLocation(
      shipmentId: shipment.shipmentId,
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      capturedAt: position.timestamp,
    );
  }

  Future<Position> _currentPosition(int maximumAccuracyMeters) async {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      throw StateError('Ouvrez l’application pour utiliser le GPS livreur.');
    }

    if (!await Geolocator.isLocationServiceEnabled()) {
      await Geolocator.openLocationSettings();
      throw StateError('Activez le service de localisation puis réessayez.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw StateError(
        'Autorisez la localisation « Lorsque l’app est active » pour partager le GPS.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (position.accuracy > maximumAccuracyMeters) {
      throw StateError(
        'Précision GPS insuffisante (${position.accuracy.round()} m). '
        'Attendez un meilleur signal avant de réessayer.',
      );
    }
    return position;
  }

  Future<void> _openNavigation(DriverShipmentDestination destination) async {
    final latitude = destination.latitude;
    final longitude = destination.longitude;
    if (latitude == null || longitude == null) {
      _showMessage('Les coordonnées de destination ne sont pas disponibles.');
      return;
    }

    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '$latitude,$longitude',
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      _showMessage('Impossible d’ouvrir l’application de navigation.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _readableError(Object error) => error
      .toString()
      .replaceFirst('Bad state: ', '')
      .replaceFirst('Exception: ', '');

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace livreur'),
        actions: [
          IconButton(
            onPressed: provider.isLoading
                ? null
                : provider.loadAssignedShipments,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser les colis',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildPrivacyNotice(),
          if (_trackingMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _buildTrackingMessage(),
            ),
          Expanded(child: _buildShipmentList(provider)),
        ],
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Le GPS est partagé uniquement après votre action, pendant que l’application est ouverte. Il est suspendu en arrière-plan.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingMessage() {
    final isActive = _sharingShipmentId != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: (isActive ? AppColors.success : AppColors.warning).withValues(
          alpha: 0.1,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _trackingMessage!,
        style: TextStyle(
          color: isActive ? AppColors.success : AppColors.textPrimary,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildShipmentList(DriverProvider provider) {
    if (provider.isLoading && provider.shipments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.shipments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: provider.loadAssignedShipments,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.shipments.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aucun colis ne vous est actuellement affecté.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadAssignedShipments,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: provider.shipments.length,
        itemBuilder: (context, index) =>
            _shipmentCard(provider.shipments[index]),
      ),
    );
  }

  Widget _shipmentCard(DriverShipment shipment) {
    final destination = shipment.destination;
    final isSharing = _sharingShipmentId == shipment.shipmentId;
    final buttonLabel = isSharing
        ? 'Arrêter le partage GPS'
        : shipment.isOutForDelivery
        ? 'Reprendre le partage GPS'
        : 'Démarrer la livraison';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Commande ${shipment.orderNumber ?? '#${shipment.shipmentId}'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(
                    shipment.isOutForDelivery ? 'En tournée' : 'Prêt',
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (destination != null) ...[
              const SizedBox(height: 8),
              Text(
                destination.recipientName ?? 'Destinataire',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(destination.address),
              if (destination.phone?.isNotEmpty == true)
                Text('Téléphone : ${destination.phone}'),
              if (destination.deliveryInstructions?.isNotEmpty == true)
                Text('Instructions : ${destination.deliveryInstructions}'),
            ],
            if (shipment.items.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                shipment.items
                    .map((item) => '${item.quantity} × ${item.name}')
                    .join(' · '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _actionInProgress
                      ? null
                      : isSharing
                      ? _stopSharing
                      : () => _startOrResume(shipment),
                  icon: _actionInProgress
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(isSharing ? Icons.location_off : Icons.gps_fixed),
                  label: Text(buttonLabel),
                ),
                if (destination != null)
                  OutlinedButton.icon(
                    onPressed: () => _openNavigation(destination),
                    icon: const Icon(Icons.navigation_outlined),
                    label: const Text('Itinéraire'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
