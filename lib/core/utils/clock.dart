/// Injectable time source (house rule 8: no `DateTime.now()` in domain code).
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A fixed clock for tests and previews.
class FixedClock implements Clock {
  FixedClock(this._value);

  DateTime _value;

  set value(DateTime next) => _value = next;

  @override
  DateTime now() => _value;
}
