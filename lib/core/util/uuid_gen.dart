import 'package:uuid/uuid.dart';

abstract class UuidGen {
  String newId();
}

class UuidV4Gen implements UuidGen {
  const UuidV4Gen();
  @override
  String newId() => const Uuid().v4();
}

class FakeUuid implements UuidGen {
  final List<String> _queue;
  int _i = 0;
  FakeUuid(this._queue) : assert(_queue.isNotEmpty);

  @override
  String newId() {
    final v = _queue[_i];
    if (_i < _queue.length - 1) _i++;
    return v;
  }
}
