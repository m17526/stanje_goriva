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
  late TextEditingController _novoStanjeController;
  late TextEditingController _stanjeBlagajneController;
  late TextEditingController _cijenaController;
  late TextEditingController _otpremnicaController;

  late List<double> _otpremnice;

  @override
  void initState() {
    super.initState();
    _ucitajPodatke();
  }

  // 🔹 Učitaj najnovije podatke iz baze (za sinkronizaciju)
  Future<void> _ucitajPodatke() async {
    StanjeGoriva trenutno = widget.stanje;

    // 🔹 Ako je EURODIZEL, provjeri ima li drugi agregat novije podatke
    if (widget.stanje.gorivo.toUpperCase() == 'EURODIZEL') {
      final svi = await DatabaseHelper.instance.readAll();
      for (var s in svi) {
        if (s.gorivo.toUpperCase() == 'EURODIZEL' && s.id != widget.stanje.id) {
          // Koristi podatke od agregata koji je zadnji ažuriran
          trenutno = s;
          break;
        }
      }
    }

    _novoStanjeController = TextEditingController(
      text: widget.stanje.novoStanje.toString(),
    );
    _stanjeBlagajneController = TextEditingController(
      text: widget.stanje.stanjeBlagajne.toString(),
    );
    _cijenaController = TextEditingController(
      text: trenutno.cijena.toString(), // 🔹 Koristi sinkronizirane podatke
    );
    _otpremnicaController = TextEditingController();

    _otpremnice = List<double>.from(
      trenutno.otpremnice,
    ); // 🔹 Koristi sinkronizirane otpremnice

    setState(() {});
  }

  @override
  void dispose() {
    _novoStanjeController.dispose();
    _stanjeBlagajneController.dispose();
    _cijenaController.dispose();
    _otpremnicaController.dispose();
    super.dispose();
  }

  Future<void> _spremi({double? novaOtpremnica}) async {
    final novo =
        double.tryParse(_novoStanjeController.text) ?? widget.stanje.novoStanje;
    final blagajna = double.tryParse(_stanjeBlagajneController.text) ?? 0.0;
    final cijena = double.tryParse(_cijenaController.text) ?? 0.0;

    if (novaOtpremnica != null && novaOtpremnica > 0) {
      _otpremnice.add(novaOtpremnica);
    }

    final updated = StanjeGoriva(
      id: widget.stanje.id,
      agregat: widget.stanje.agregat,
      gorivo: widget.stanje.gorivo,
      staroStanje: widget.stanje.staroStanje,
      novoStanje: novo,
      cijena: cijena,
      stanjeBlagajne: blagajna,
      otpremnice: _otpremnice,
    );

    await DatabaseHelper.instance.update(updated);

    // 🔹 Sinkronizacija između agregata 3 i 6 za EURODIZEL
    if (widget.stanje.gorivo.toUpperCase() == 'EURODIZEL') {
      final svi = await DatabaseHelper.instance.readAll();

      // pronađi drugi agregat (3 <-> 6)
      final drugi = svi.firstWhere(
        (s) =>
            s.gorivo.toUpperCase() == 'EURODIZEL' &&
            (s.agregat == 3 || s.agregat == 6) &&
            s.agregat != widget.stanje.agregat,
        orElse: () => widget.stanje,
      );

      if (drugi.id != widget.stanje.id) {
        final sinkronizirani = StanjeGoriva(
          id: drugi.id,
          agregat: drugi.agregat,
          gorivo: drugi.gorivo,
          staroStanje: drugi.staroStanje, // 🔹 ostaje njegovo stanje
          novoStanje: drugi.novoStanje, // 🔹 ostaje njegovo stanje
          cijena: cijena, // 🔹 dijele istu cijenu
          stanjeBlagajne: drugi.stanjeBlagajne,
          otpremnice: List<double>.from(_otpremnice), // 🔹 dijele otpremnice
        );
        await DatabaseHelper.instance.update(sinkronizirani);
      }
    }

    setState(() {
      _otpremnicaController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ukupnoOtpremnice = _otpremnice.fold(0.0, (a, b) => a + b);

    return Scaffold(
      appBar: AppBar(title: Text('Unos stanja - ${widget.stanje.gorivo}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            TextField(
              controller: _novoStanjeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Novo stanje (L)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _stanjeBlagajneController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Stanje blagajne (L)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _cijenaController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cijena (€ / L)'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Otpremnice (L)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _otpremnicaController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Dodaj otpremnicu',
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    final nova = double.tryParse(_otpremnicaController.text);
                    if (nova != null && nova > 0) {
                      _spremi(novaOtpremnica: nova);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            ..._otpremnice.asMap().entries.map((entry) {
              final index = entry.key;
              final val = entry.value;
              return ListTile(
                title: Text('${val.toStringAsFixed(2)} L'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () async {
                    _otpremnice.removeAt(index);
                    await _spremi();
                  },
                ),
              );
            }),
            const SizedBox(height: 15),
            Text(
              'Ukupno otpremnica: ${ukupnoOtpremnice.toStringAsFixed(2)} L',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _spremi, child: const Text('Spremi sve')),
          ],
        ),
      ),
    );
  }
}
