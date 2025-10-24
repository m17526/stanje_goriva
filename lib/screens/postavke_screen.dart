import 'package:flutter/material.dart';
import '../agregati.dart';
import '../database/database_helper.dart';
import '../models/stanje_goriva_model.dart';

class PostavkeScreen extends StatefulWidget {
  const PostavkeScreen({super.key});

  @override
  State<PostavkeScreen> createState() => _PostavkeScreenState();
}

class _PostavkeScreenState extends State<PostavkeScreen> {
  final _formKey = GlobalKey<FormState>();
  Map<String, dynamic>? _odabraniAgregat;
  final _staroController = TextEditingController();
  final _cijenaController = TextEditingController();

  @override
  void dispose() {
    _staroController.dispose();
    _cijenaController.dispose();
    super.dispose();
  }

  Future<void> _ucitajStaroStanje(String agregatId) async {
    final zapisi = await DatabaseHelper.instance.readAll();
    final stanje = zapisi.firstWhere(
      (z) => z.agregat == agregatId,
      orElse: () => StanjeGoriva(
        id: 0,
        agregat: agregatId,
        gorivo: '',
        cijena: 0,
        staroStanje: 0,
        novoStanje: 0,
      ),
    );

    // Ako postoji u bazi, popuni staro stanje i cijenu
    setState(() {
      _staroController.text = stanje.staroStanje > 0
          ? stanje.staroStanje.toString()
          : _odabraniAgregat?["stanje"]["staro"].toString() ?? '0';
      _cijenaController.text = stanje.cijena > 0
          ? stanje.cijena.toString()
          : _odabraniAgregat?["cijena"].toString() ?? '0';
    });
  }

  Future<void> _spremiPostavke() async {
    if (_odabraniAgregat == null) return;

    final agregatId = _odabraniAgregat!["agregat"];
    final gorivo = _odabraniAgregat!["gorivo"];
    final cijena = double.tryParse(_cijenaController.text) ?? 0;
    final staroStanje = double.tryParse(_staroController.text) ?? 0;

    // Provjeri postoji li već zapis
    final zapisi = await DatabaseHelper.instance.readAll();
    final postoji = zapisi.any((z) => z.agregat == agregatId);

    final stanje = StanjeGoriva(
      id: postoji
          ? zapisi.firstWhere((z) => z.agregat == agregatId).id
          : null, // auto increment id u db
      agregat: agregatId,
      gorivo: gorivo,
      cijena: cijena,
      staroStanje: staroStanje,
      novoStanje: staroStanje, // inicijalno novo = staro
    );

    if (postoji) {
      await DatabaseHelper.instance.update(stanje);
    } else {
      await DatabaseHelper.instance.create(stanje);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Postavke su uspješno spremljene.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Postavke')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              DropdownButtonFormField<Map<String, dynamic>>(
                decoration: const InputDecoration(
                  labelText: 'Odaberi agregat',
                  border: OutlineInputBorder(),
                ),
                items: agregati.map((a) {
                  return DropdownMenuItem(
                    value: a,
                    child: Text(
                      '${a["agregat"]} - ${(a["gorivo"] as String).toUpperCase()}',
                    ),
                  );
                }).toList(),
                onChanged: (a) {
                  setState(() {
                    _odabraniAgregat = a;
                  });
                  if (a != null) _ucitajStaroStanje(a["agregat"]);
                },
                validator: (v) => v == null ? 'Odaberite agregat' : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _staroController,
                decoration: const InputDecoration(
                  labelText: 'Staro stanje agregata (L)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _cijenaController,
                decoration: const InputDecoration(
                  labelText: 'Cijena goriva (€/L)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    await _spremiPostavke();
                  }
                },
                child: const Text('Spremi postavke'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
