/// The time source for anything that shows or judges data age.
/// Tests pass a fake; the app uses the real clock.
class AppClock {
  const AppClock();

  DateTime now() => DateTime.now();
}
