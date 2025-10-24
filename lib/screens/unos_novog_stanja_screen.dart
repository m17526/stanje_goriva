import 'package:flutter/material.dart';
import '../models/stanje_goriva_model.dart';
import '../database/database_helper.dart';

class UnosNovogStanjaScreen extends StatefulWidget {
  final StanjeGoriva stanje;
  const UnosNovogStanjaScreen({super.key, required this.stanje});

  @override
  State<UnosNovogStanjaScreen> createState() => _UnosNovogStanjaScreenState();
}

class _UnosNovogStanjaScreenState extends State<UnosNovogStanjaScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _novoStanjeController;
  late TextEditingController _stanjeBlagajneController; // novo polje

  @override
  void initState() {
    super.initState();
    _novoStanjeController = TextEditingController(
      text: widget.stanje.novoStanje.toString(),
    );
    _stanjeBlagajneController = TextEditingController(
      text: widget.stanje.stanjeBlagajne.toString(), // default iz baze
    );
  }

  @override
  void dispose() {
    _novoStanjeController.dispose();
    _stanjeBlagajneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Agregat ${widget.stanje.agregat}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _novoStanjeController,
                decoration: const InputDecoration(
                  labelText: 'Novo stanje agregata (L)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty
                    ? 'Unesite vrijednost'
                    : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _stanjeBlagajneController,
                decoration: const InputDecoration(
                  labelText: 'Stanje blagajne (L)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) => value == null || value.isEmpty
                    ? 'Unesite stanje blagajne'
                    : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final novo = double.tryParse(_novoStanjeController.text);
                    final blagajna = double.tryParse(
                      _stanjeBlagajneController.text,
                    );
                    final updated = StanjeGoriva(
                      id: widget.stanje.id,
                      agregat: widget.stanje.agregat,
                      gorivo: widget.stanje.gorivo,
                      cijena: widget.stanje.cijena,
                      staroStanje: widget.stanje.staroStanje,
                      novoStanje: novo ?? widget.stanje.novoStanje,
                      stanjeBlagajne: blagajna ?? widget.stanje.stanjeBlagajne,
                    );
                    await DatabaseHelper.instance.update(updated);
                    Navigator.pop(context);
                  }
                },
                child: const Text('Spremi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
