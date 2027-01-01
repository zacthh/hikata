// In-memory Firebase platform fakes used only by the screenshot harness.
// These let the real app widgets, providers and services run without a
// network or a real Firebase project.

import 'dart:async';

import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart'
    as fsp;
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    as fap;
import 'package:firebase_core/firebase_core.dart' show FirebaseApp;
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart'
    as fcp;

// ---------------------------------------------------------------------------
// Firebase Core
// ---------------------------------------------------------------------------

class FakeFirebaseAppPlatform extends fcp.FirebaseAppPlatform {
  FakeFirebaseAppPlatform(super.name, super.options);

  @override
  bool get isAutomaticDataCollectionEnabled => false;

  @override
  Future<void> delete() async {}

  @override
  Future<void> setAutomaticDataCollectionEnabled(bool enabled) async {}

  @override
  Future<void> setAutomaticResourceManagementEnabled(bool enabled) async {}
}

class FakeFirebasePlatform extends fcp.FirebasePlatform {
  final List<fcp.FirebaseAppPlatform> _apps = [];

  @override
  List<fcp.FirebaseAppPlatform> get apps => List.unmodifiable(_apps);

  @override
  Future<fcp.FirebaseAppPlatform> initializeApp({
    String? name,
    fcp.FirebaseOptions? options,
  }) async {
    final appName = name ?? fcp.defaultFirebaseAppName;
    for (final app in _apps) {
      if (app.name == appName) return app;
    }
    final app = FakeFirebaseAppPlatform(
      appName,
      options ??
          const fcp.FirebaseOptions(
            apiKey: 'test-api-key',
            appId: '1:1:test:1',
            messagingSenderId: '1',
            projectId: 'hikata-test',
          ),
    );
    _apps.add(app);
    return app;
  }

  @override
  fcp.FirebaseAppPlatform app([String name = fcp.defaultFirebaseAppName]) {
    for (final app in _apps) {
      if (app.name == name) return app;
    }
    throw fcp.FirebaseException(
      plugin: 'core',
      code: 'no-app',
      message: 'No Firebase App has been created - call Firebase.initializeApp()',
    );
  }
}

// ---------------------------------------------------------------------------
// Firebase Auth
// ---------------------------------------------------------------------------

class _FakeMultiFactor extends fap.MultiFactorPlatform {
  _FakeMultiFactor(fap.FirebaseAuthPlatform auth) : super(auth);
}

class FakeUserPlatform extends fap.UserPlatform {
  FakeUserPlatform(
    fap.FirebaseAuthPlatform auth,
    fap.MultiFactorPlatform multiFactor,
    fap.InternalUserDetails user,
  ) : super(auth, multiFactor, user);
}

class FakeFirebaseAuthPlatform extends fap.FirebaseAuthPlatform {
  FakeFirebaseAuthPlatform({
    required String uid,
    required String email,
    String? displayName,
    String? photoUrl,
  }) {
    _user = FakeUserPlatform(
      this,
      _FakeMultiFactor(this),
      fap.InternalUserDetails(
        userInfo: fap.InternalUserInfo(
          uid: uid,
          email: email,
          displayName: displayName,
          photoUrl: photoUrl,
          isAnonymous: false,
          isEmailVerified: true,
          creationTimestamp: 1767225600000,
          lastSignInTimestamp: 1767225600000,
        ),
        providerData: const [],
      ),
    );
  }

  late final FakeUserPlatform _user;
  final StreamController<fap.UserPlatform?> _authController =
      StreamController<fap.UserPlatform?>.broadcast();

  @override
  fap.FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  fap.FirebaseAuthPlatform setInitialValues({
    fap.InternalUserDetails? currentUser,
    String? languageCode,
  }) =>
      this;

  @override
  fap.UserPlatform? get currentUser => _user;

  @override
  set currentUser(fap.UserPlatform? userPlatform) {}

  @override
  String? get languageCode => 'id';

  @override
  Stream<fap.UserPlatform?> authStateChanges() async* {
    yield _user;
  }

  @override
  Stream<fap.UserPlatform?> idTokenChanges() async* {
    yield _user;
  }

  @override
  Stream<fap.UserPlatform?> userChanges() async* {
    yield _user;
  }

  @override
  Future<void> signOut() async {
    if (!_authController.isClosed) _authController.add(null);
  }

  @override
  Future<void> dispose() async {
    await _authController.close();
    await super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Cloud Firestore
// ---------------------------------------------------------------------------

class FakeFirebaseFirestorePlatform extends fsp.FirebaseFirestorePlatform {
  FakeFirebaseFirestorePlatform({super.appInstance});

  /// Full document path (e.g. `users/u1/quiz_history/q1`) -> data.
  final Map<String, Map<String, dynamic>> docs = {};

  int _autoIdCounter = 0;

  String nextId() => 'auto_${_autoIdCounter++}';

  @override
  fsp.FirebaseFirestorePlatform delegateFor({
    required FirebaseApp app,
    required String databaseId,
  }) =>
      this;

  @override
  fsp.CollectionReferencePlatform collection(String collectionPath) {
    return FakeCollectionReference(this, _trimSlashes(collectionPath));
  }

  @override
  fsp.DocumentReferencePlatform doc(String documentPath) {
    return FakeDocumentReference(this, _trimSlashes(documentPath));
  }

  @override
  Future<T?> runTransaction<T>(
    fsp.TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    return transactionHandler(_FakeTransactionPlatform(this));
  }

  void seed(String path, Map<String, dynamic> data) {
    docs[_trimSlashes(path)] = _deepCopyMap(data);
  }
}

class _FakeTransactionPlatform extends fsp.TransactionPlatform {
  _FakeTransactionPlatform(this._firestore);

  final FakeFirebaseFirestorePlatform _firestore;

  @override
  List<fsp.InternalTransactionCommand> get commands => const [];

  @override
  Future<fsp.DocumentSnapshotPlatform> get(String documentPath) async {
    final path = _trimSlashes(documentPath);
    final data = _firestore.docs[path];
    return fsp.DocumentSnapshotPlatform(
      _firestore,
      path,
      data == null ? null : Map<String, Object?>.from(data),
      fsp.InternalSnapshotMetadata(hasPendingWrites: false, isFromCache: false),
    );
  }

  @override
  fsp.TransactionPlatform delete(String documentPath) {
    _firestore.docs.remove(_trimSlashes(documentPath));
    return this;
  }

  @override
  fsp.TransactionPlatform update(
    String documentPath,
    Map<fsp.FieldPath, dynamic> data,
  ) {
    final path = _trimSlashes(documentPath);
    final existing = _firestore.docs[path] ?? <String, dynamic>{};
    data.forEach((fieldPath, value) {
      _setNested(existing, fieldPath.components, _sanitizeForStore(value));
    });
    _firestore.docs[path] = existing;
    return this;
  }

  @override
  fsp.TransactionPlatform set(
    String documentPath,
    Map<String, dynamic> data, [
    fsp.SetOptions? options,
  ]) {
    final path = _trimSlashes(documentPath);
    final clean = _deepCopyMap(data).map(
      (key, value) => MapEntry(key, _sanitizeForStore(value)),
    );
    if (options?.merge == true && _firestore.docs.containsKey(path)) {
      _firestore.docs[path] = {..._firestore.docs[path]!, ...clean};
    } else {
      _firestore.docs[path] = clean;
    }
    return this;
  }
}

String _trimSlashes(String path) {
  var p = path;
  while (p.startsWith('/')) {
    p = p.substring(1);
  }
  while (p.endsWith('/')) {
    p = p.substring(0, p.length - 1);
  }
  return p;
}

Map<String, dynamic> _deepCopyMap(Map<dynamic, dynamic> data) {
  final out = <String, dynamic>{};
  data.forEach((key, value) {
    out[key.toString()] = _deepCopyValue(value);
  });
  return out;
}

dynamic _deepCopyValue(dynamic value) {
  if (value is Map) return _deepCopyMap(value);
  if (value is List) return value.map(_deepCopyValue).toList();
  return value;
}

dynamic _sanitizeForStore(dynamic value) {
  if (value is fsp.FieldValuePlatform) return fsp.Timestamp.now();
  if (value is Map) return _deepCopyMap(value);
  if (value is List) return value.map(_sanitizeForStore).toList();
  return value;
}

class FakeDocumentReference extends fsp.DocumentReferencePlatform {
  FakeDocumentReference(FakeFirebaseFirestorePlatform firestore, String path)
      : super(firestore, path);

  FakeFirebaseFirestorePlatform get _fake =>
      firestore as FakeFirebaseFirestorePlatform;

  @override
  Future<fsp.DocumentSnapshotPlatform> get([
    fsp.GetOptions options = const fsp.GetOptions(),
  ]) async {
    final data = _fake.docs[path];
    return fsp.DocumentSnapshotPlatform(
      firestore,
      path,
      data == null ? null : Map<String, Object?>.from(data),
      fsp.InternalSnapshotMetadata(hasPendingWrites: false, isFromCache: false),
    );
  }

  @override
  Future<void> set(Map<String, dynamic> data, [fsp.SetOptions? options]) async {
    final clean = _deepCopyMap(data).map(
      (key, value) => MapEntry(key, _sanitizeForStore(value)),
    );
    final merge = options?.merge == true;
    if (merge && _fake.docs.containsKey(path)) {
      _fake.docs[path] = {..._fake.docs[path]!, ...clean};
    } else {
      _fake.docs[path] = clean;
    }
  }

  @override
  Future<void> update(Map<fsp.FieldPath, dynamic> data) async {
    final existing = _fake.docs[path] ?? <String, dynamic>{};
    data.forEach((fieldPath, value) {
      _setNested(existing, fieldPath.components, _sanitizeForStore(value));
    });
    _fake.docs[path] = existing;
  }

  @override
  Future<void> delete() async {
    _fake.docs.remove(path);
  }
}

void _setNested(Map<String, dynamic> map, List<String> components, dynamic value) {
  var current = map;
  for (var i = 0; i < components.length - 1; i++) {
    final key = components[i];
    final next = current[key];
    if (next is Map<String, dynamic>) {
      current = next;
    } else {
      final child = <String, dynamic>{};
      current[key] = child;
      current = child;
    }
  }
  current[components.last] = value;
}

class FakeCollectionReference extends fsp.CollectionReferencePlatform {
  FakeCollectionReference(FakeFirebaseFirestorePlatform firestore, String path)
      : super(firestore, path) {
    // CollectionReferencePlatform initializes QueryPlatform with an empty map,
    // while app-facing Query expects all modifier slots to exist.
    parameters['where'] = <List<dynamic>>[];
    parameters['orderBy'] = <List<dynamic>>[];
    parameters['startAt'] = null;
    parameters['startAfter'] = null;
    parameters['endAt'] = null;
    parameters['endBefore'] = null;
    parameters['limit'] = null;
    parameters['limitToLast'] = null;
  }

  FakeFirebaseFirestorePlatform get _fake =>
      firestore as FakeFirebaseFirestorePlatform;

  String get _path => (this as dynamic).path as String;

  @override
  fsp.DocumentReferencePlatform doc([String? path]) {
    final id = path ?? _fake.nextId();
    return FakeDocumentReference(_fake, '$_path/$id');
  }

  @override
  Future<fsp.QuerySnapshotPlatform> get([
    fsp.GetOptions options = const fsp.GetOptions(),
  ]) {
    return _runQuery(_fake, _path, parameters);
  }

  @override
  fsp.QueryPlatform where(List<List<dynamic>> conditions) {
    final params = Map<String, dynamic>.from(parameters);
    params['where'] = conditions;
    return _FakeQuery(_fake, _path, params);
  }

  @override
  fsp.QueryPlatform orderBy(Iterable<List<dynamic>> orders) {
    final params = Map<String, dynamic>.from(parameters);
    params['orderBy'] = orders.toList();
    return _FakeQuery(_fake, _path, params);
  }

  @override
  fsp.QueryPlatform limit(int limit) {
    final params = Map<String, dynamic>.from(parameters);
    params['limit'] = limit;
    return _FakeQuery(_fake, _path, params);
  }
}

class _FakeQuery extends fsp.QueryPlatform {
  _FakeQuery(
    FakeFirebaseFirestorePlatform firestore,
    this.collectionPath,
    Map<String, dynamic> params,
  ) : super(firestore, params);

  final String collectionPath;

  FakeFirebaseFirestorePlatform get _fake =>
      firestore as FakeFirebaseFirestorePlatform;

  @override
  bool get isCollectionGroupQuery => false;

  @override
  Future<fsp.QuerySnapshotPlatform> get([
    fsp.GetOptions options = const fsp.GetOptions(),
  ]) {
    return _runQuery(_fake, collectionPath, parameters);
  }

  @override
  fsp.QueryPlatform where(List<List<dynamic>> conditions) {
    final params = Map<String, dynamic>.from(parameters);
    params['where'] = conditions;
    return _FakeQuery(_fake, collectionPath, params);
  }

  @override
  fsp.QueryPlatform orderBy(Iterable<List<dynamic>> orders) {
    final params = Map<String, dynamic>.from(parameters);
    params['orderBy'] = orders.toList();
    return _FakeQuery(_fake, collectionPath, params);
  }

  @override
  fsp.QueryPlatform limit(int limit) {
    final params = Map<String, dynamic>.from(parameters);
    params['limit'] = limit;
    return _FakeQuery(_fake, collectionPath, params);
  }
}

Future<fsp.QuerySnapshotPlatform> _runQuery(
  FakeFirebaseFirestorePlatform firestore,
  String collectionPath,
  Map<String, dynamic> parameters,
) async {
  final matches = <_DocEntry>[];
  firestore.docs.forEach((docPath, data) {
    final parts = docPath.split('/');
    if (parts.length < 2) return;
    final collection = parts.sublist(0, parts.length - 1).join('/');
    if (collection != collectionPath) return;
    matches.add(_DocEntry(docPath, parts.last, data));
  });

  final where = (parameters['where'] as List?) ?? const [];
  for (final rawCondition in where) {
    final condition = rawCondition as List;
    final field = condition[0];
    final op = condition[1] as String;
    final expected = condition[2];
    matches.removeWhere((entry) {
      final actual = _fieldValue(entry, field);
      return !_matchesCondition(actual, op, expected);
    });
  }

  final orderBy = (parameters['orderBy'] as List?) ?? const [];
  if (orderBy.isNotEmpty) {
    matches.sort((a, b) {
      for (final rawOrder in orderBy) {
        final order = rawOrder as List;
        final field = order[0];
        final descending = order.length > 1 && order[1] == true;
        final av = _fieldValue(a, field);
        final bv = _fieldValue(b, field);
        final cmp = _compareValues(av, bv);
        if (cmp != 0) return descending ? -cmp : cmp;
      }
      return a.id.compareTo(b.id);
    });
  }

  final limit = parameters['limit'] as int?;
  final limited = limit != null && matches.length > limit
      ? matches.sublist(0, limit)
      : matches;

  final snapshots = limited
      .map(
        (entry) => fsp.DocumentSnapshotPlatform(
          firestore,
          entry.path,
          Map<String, Object?>.from(entry.data),
          fsp.InternalSnapshotMetadata(
            hasPendingWrites: false,
            isFromCache: false,
          ),
        ),
      )
      .toList();

  return fsp.QuerySnapshotPlatform(
    snapshots,
    const [],
    fsp.SnapshotMetadataPlatform(false, false),
  );
}

class _DocEntry {
  _DocEntry(this.path, this.id, this.data);
  final String path;
  final String id;
  final Map<String, dynamic> data;
}

dynamic _fieldValue(_DocEntry entry, dynamic field) {
  if (field == fsp.FieldPath.documentId) return entry.id;
  if (field is fsp.FieldPath) {
    dynamic current = entry.data;
    for (final component in field.components) {
      if (current is Map && current.containsKey(component)) {
        current = current[component];
      } else {
        return null;
      }
    }
    return current;
  }
  return entry.data[field.toString()];
}

bool _matchesCondition(dynamic actual, String op, dynamic expected) {
  switch (op) {
    case '==':
      return actual == expected;
    case '!=':
      return actual != expected;
    case '<':
      return actual != null && _compareValues(actual, expected) < 0;
    case '<=':
      return actual != null && _compareValues(actual, expected) <= 0;
    case '>':
      return actual != null && _compareValues(actual, expected) > 0;
    case '>=':
      return actual != null && _compareValues(actual, expected) >= 0;
    case 'array-contains':
      return actual is List && actual.contains(expected);
    case 'array-contains-any':
      return actual is List &&
          expected is Iterable &&
          expected.any(actual.contains);
    case 'in':
      return expected is Iterable && expected.contains(actual);
    case 'not-in':
      return expected is Iterable && !expected.contains(actual);
    default:
      return true;
  }
}

int _compareValues(dynamic a, dynamic b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  if (a is num && b is num) return a.compareTo(b);
  if (a is String && b is String) return a.compareTo(b);
  if (a is bool && b is bool) return (a ? 1 : 0).compareTo(b ? 1 : 0);
  if (a is Comparable && b is Comparable) {
    try {
      return a.compareTo(b);
    } catch (_) {}
  }
  return a.toString().compareTo(b.toString());
}
