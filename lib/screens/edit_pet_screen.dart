import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/pet.dart';
import '../services/app_state.dart';

class EditPetScreen extends StatefulWidget {
  const EditPetScreen({super.key});

  @override
  State<EditPetScreen> createState() => _EditPetScreenState();
}

class _EditPetScreenState extends State<EditPetScreen> {
  late final TextEditingController _name;
  late final TextEditingController _breed;
  late final TextEditingController _age;
  late final TextEditingController _weight;
  late final TextEditingController _ownerName;
  late final TextEditingController _ownerPhone;
  late bool _hasMicrochip;

  @override
  void initState() {
    super.initState();
    final pet = context.read<AppState>().pet;
    _name = TextEditingController(text: pet.name);
    _breed = TextEditingController(text: pet.breed);
    _age = TextEditingController(text: pet.age);
    _weight = TextEditingController(text: pet.weight);
    _ownerName = TextEditingController(text: pet.ownerName);
    _ownerPhone = TextEditingController(text: pet.ownerPhone);
    _hasMicrochip = pet.hasMicrochip;
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final updated = Pet(
      id: state.pet.id,
      name: _name.text.trim(),
      breed: _breed.text.trim(),
      age: _age.text.trim(),
      weight: _weight.text.trim(),
      hasMicrochip: _hasMicrochip,
      ownerName: _ownerName.text.trim(),
      ownerPhone: _ownerPhone.text.trim(),
      collarBattery: state.pet.collarBattery,
    );
    await state.updatePet(updated);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar pet'),
        actions: [TextButton(onPressed: _save, child: const Text('Salvar'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nome'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _breed,
            decoration: const InputDecoration(labelText: 'Raça'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _age,
            decoration: const InputDecoration(labelText: 'Idade'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _weight,
            decoration: const InputDecoration(labelText: 'Peso'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ownerName,
            decoration: const InputDecoration(labelText: 'Nome do tutor'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ownerPhone,
            decoration: const InputDecoration(labelText: 'Contato do tutor'),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Possui microchip'),
            value: _hasMicrochip,
            onChanged: (v) => setState(() => _hasMicrochip = v),
          ),
        ],
      ),
    );
  }
}
