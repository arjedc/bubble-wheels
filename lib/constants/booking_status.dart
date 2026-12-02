/// Booking status values shared by every screen.
///
/// Owners accept jobs through two different screens, one writing `accepted`
/// and the other `assigned`, so both count as active.
class BookingStatus {
  BookingStatus._();

  /// Booked and not finished yet; a customer may only hold one of these.
  static const List<String> active = [
    'pending', 'accepted', 'assigned', 'on_way', 'arrived', 'in_progress',
  ];

  /// Taken by an owner and still running; an owner may only hold one of these.
  static const List<String> ownerActive = [
    'accepted', 'assigned', 'on_way', 'arrived', 'in_progress',
  ];

  /// Finished one way or another; shown in history.
  static const List<String> closed = ['completed', 'cancelled', 'declined'];
}
