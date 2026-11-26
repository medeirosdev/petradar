class Pet {
  final String id;
  String name;
  String breed;
  String age;
  String weight;
  bool hasMicrochip;
  String ownerName;
  String ownerPhone;
  int collarBattery;
  String photoPath;

  Pet({
    required this.id,
    required this.name,
    required this.breed,
    required this.age,
    required this.weight,
    required this.hasMicrochip,
    required this.ownerName,
    required this.ownerPhone,
    this.collarBattery = 85,
    this.photoPath = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'breed': breed,
    'age': age,
    'weight': weight,
    'hasMicrochip': hasMicrochip,
    'ownerName': ownerName,
    'ownerPhone': ownerPhone,
    'collarBattery': collarBattery,
    'photoPath': photoPath,
  };

  factory Pet.fromJson(Map<String, dynamic> json) => Pet(
    id: json['id'],
    name: json['name'],
    breed: json['breed'],
    age: json['age'],
    weight: json['weight'],
    hasMicrochip: json['hasMicrochip'] ?? true,
    ownerName: json['ownerName'],
    ownerPhone: json['ownerPhone'],
    collarBattery: json['collarBattery'] ?? 85,
    photoPath: json['photoPath'] ?? '',
  );

  factory Pet.empty() => Pet(
    id: 'pet-1',
    name: 'Thor',
    breed: 'Golden Retriever',
    age: '3 anos',
    weight: '28 kg',
    hasMicrochip: true,
    ownerName: 'Tutor',
    ownerPhone: '(11) 98765-4321',
  );
}
