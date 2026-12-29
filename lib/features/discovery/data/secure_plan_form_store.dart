import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:we_can/features/discovery/data/plan_form_codec.dart';
import 'package:we_can/features/discovery/data/secure_form.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_form_store.dart';

/// Keeps a half-finished plan, see [SecureForm].
final class SecurePlanFormStore implements PlanFormStore {
  SecurePlanFormStore([FlutterSecureStorage? storage])
    : _form = SecureForm(
        key: key,
        encode: PlanFormCodec.encode,
        decode: PlanFormCodec.decode,
        storage: storage,
      );

  static const key = 'discovery.plan_form.v1';

  final SecureForm<PlanForm> _form;

  @override
  Future<PlanForm?> read() => _form.read();

  @override
  Future<void> save(PlanForm form) => _form.save(form);

  @override
  Future<void> clear() => _form.clear();
}
