
class Patient {
  const Patient({
    this.id,
    required this.name,
    required this.age,
    required this.phone,
    this.address,
  });

  final int? id;
  final String name;
  final int age;
  final String phone;
  final String? address;

  factory Patient.fromMap(Map<String, Object?> map) {
    return Patient(
      id: map['id'] as int,
      name: map['name'] as String,
      age: map['age'] as int,
      phone: map['phone'] as String,
      address: map['address'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'age': age,
      'phone': phone,
      'address': address,
    };
  }
}
