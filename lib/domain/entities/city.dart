/// A city as shown in the destination carousel.
///
/// Cities have no coordinates here: the API supplies those per connection.
class City {
  const City({required this.name, this.imageUrl});

  /// Identifies the city, because the API provides no IDs.
  final String name;

  /// Absolute address of the city's picture. Null when none was supplied, so
  /// a missing picture never makes a city unusable.
  final Uri? imageUrl;

  @override
  bool operator ==(Object other) =>
      other is City && other.name == name && other.imageUrl == imageUrl;

  @override
  int get hashCode => Object.hash(name, imageUrl);

  @override
  String toString() => 'City($name)';
}
