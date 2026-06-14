abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}

class FakeClock implements Clock {
  DateTime _current;
  FakeClock(this._current);

  @override
  DateTime now() => _current;

  void advance(Duration d) => _current = _current.add(d);
  void set(DateTime t) => _current = t;
}
