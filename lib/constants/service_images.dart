/// Service image mapping for CarWash App
/// Maps vehicle types to local asset images
class ServiceImages {
  static const Map<String, String> imageMap = {
    'moto': 'assets/images/moto.png',
    'trike': 'assets/images/trike.png',
    'car': 'assets/images/car.png',
    'van': 'assets/images/van.png',
    'truck': 'assets/images/truck.png',
  };

  static const List<String> types = ['moto', 'trike', 'car', 'van', 'truck'];

  static const Map<String, String> typeLabels = {
    'moto': 'Motorcycle',
    'trike': 'Tricycle',
    'car': 'Sedan/Vehicle',
    'van': 'Van',
    'truck': 'Truck',
  };

  static String getImage(String? type) {
    return imageMap[type] ?? imageMap['car']!;
  }

  static String getLabel(String? type) {
    return typeLabels[type] ?? 'Sedan/Vehicle';
  }
}
