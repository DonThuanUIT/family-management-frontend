import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/event_transparency_repository.dart';
import '../datasources/event_transparency_remote_datasource.dart';
import '../models/event_transparency_report_models.dart';

class EventTransparencyRepositoryImpl implements EventTransparencyRepository {
  final EventTransparencyRemoteDataSource _remoteDataSource;

  const EventTransparencyRepositoryImpl(this._remoteDataSource);

  @override
  Future<EventTransparencyReportModel> getTransparencyReport(String eventId) {
    return _remoteDataSource.getTransparencyReport(eventId);
  }

  @override
  Future<Uint8List> exportTransparencyReport(
    String eventId, {
    String format = 'pdf',
  }) {
    return _remoteDataSource.exportTransparencyReport(eventId, format: format);
  }
}

final eventTransparencyRemoteDataSourceProvider =
    Provider<EventTransparencyRemoteDataSource>((ref) {
      return EventTransparencyRemoteDataSource(ref.watch(dioClientProvider));
    });

final eventTransparencyRepositoryProvider =
    Provider<EventTransparencyRepository>((ref) {
      return EventTransparencyRepositoryImpl(
        ref.watch(eventTransparencyRemoteDataSourceProvider),
      );
    });
