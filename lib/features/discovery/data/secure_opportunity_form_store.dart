import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:we_can/features/discovery/data/opportunity_form_codec.dart';
import 'package:we_can/features/discovery/data/secure_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_form_store.dart';

/// Keeps a half-finished opportunity, see [SecureForm].
final class SecureOpportunityFormStore implements OpportunityFormStore {
  SecureOpportunityFormStore([FlutterSecureStorage? storage])
    : _form = SecureForm(
        key: key,
        encode: OpportunityFormCodec.encode,
        decode: OpportunityFormCodec.decode,
        storage: storage,
      );

  static const key = 'discovery.opportunity_form.v1';

  final SecureForm<OpportunityForm> _form;

  @override
  Future<OpportunityForm?> read() => _form.read();

  @override
  Future<void> save(OpportunityForm form) => _form.save(form);

  @override
  Future<void> clear() => _form.clear();
}
