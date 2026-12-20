import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/utils/result.dart';

void main() {
  group('Result', () {
    test('Ok exposes data and folds to the ok branch', () {
      const Result<int> r = Ok(3);
      expect(r.isOk, isTrue);
      expect(r.dataOrNull, 3);
      expect(r.failureOrNull, isNull);
      expect(r.fold((_) => -1, (d) => d * 2), 6);
      expect(r.map((d) => '$d!').dataOrNull, '3!');
    });

    test('Err exposes the failure', () {
      const Result<int> r = Err(NetworkFailure());
      expect(r.isErr, isTrue);
      expect(r.dataOrNull, isNull);
      expect(r.failureOrNull, isA<NetworkFailure>());
      expect(r.map((d) => d + 1).isErr, isTrue);
    });
  });

  group('guard', () {
    test('wraps a value', () async {
      final r = await guard(() async => 'ok');
      expect(r.dataOrNull, 'ok');
    });

    test('maps ServerException to ServerFailure with status code', () async {
      final r = await guard<int>(() async => throw const ServerException('Room sold out', statusCode: 409));
      final f = r.failureOrNull;
      expect(f, isA<ServerFailure>());
      expect((f as ServerFailure).statusCode, 409);
      expect(f.message, 'Room sold out');
    });

    test('maps NetworkException and CacheException', () async {
      expect((await guard<int>(() async => throw const NetworkException())).failureOrNull, isA<NetworkFailure>());
      expect((await guard<int>(() async => throw const CacheException())).failureOrNull, isA<CacheFailure>());
    });

    test('maps anything else to UnknownFailure', () async {
      final r = await guard<int>(() async => throw StateError('boom'));
      expect(r.failureOrNull, isA<UnknownFailure>());
    });
  });
}
