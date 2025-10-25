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

  List<double> _otpremnice = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _novoStanjeController = TextEditingController(
      text: widget.stanje.novoStanje.toString(),
    );
    _stanjeBlagajneController = TextEditingController(
      text: widget.stanje.stanjeBlagajne.toString(),
    );
    _cijenaController = TextEditingController(
      text: widget.stanje.cijena.toString(),
    );
    _otpremnicaController = TextEditingController();

    _ucitajOtpremnice();
  }

  Future<void> _ucitajOtpremnice() async {
    setState(() => _isLoading = true);
    _otpremnice = await DatabaseHelper.instance.getOtpremniceByGorivo(
      widget.stanje.gorivo,
    );
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _novoStanjeController.dispose();
    _stanjeBlagajneController.dispose();
    _cijenaController.dispose();
    _otpremnicaController.dispose();
    super.dispose();
  }

  Future<void> _dodajOtpremnicu() async {
    final nova = double.tryParse(_otpremnicaController.text.trim());
    if (nova == null || nova <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite ispravnu količinu')),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Dodaj otpremnicu u bazu (automatski ažurira sve agregate istog goriva)
    await DatabaseHelper.instance.addOtpremnica(widget.stanje.gorivo, nova);

    // Učitaj ažurirane otpremnice
    await _ucitajOtpremnice();

    _otpremnicaController.clear();
    FocusScope.of(context).unfocus();

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Otpremnica dodana')));
    }
  }

  Future<void> _spremi() async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final novo =
        double.tryParse(_novoStanjeController.text.trim()) ??
        widget.stanje.novoStanje;
    final blagajna =
        double.tryParse(_stanjeBlagajneController.text.trim()) ?? 0.0;
    final cijena =
        double.tryParse(_cijenaController.text.trim()) ?? widget.stanje.cijena;

    // Ažuriraj trenutni agregat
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

    // Sinkroniziraj cijenu za sve agregate istog goriva
    // (otpremnice su već sinkronizirane preko saveOtpremniceByGorivo)
    final svi = await DatabaseHelper.instance.readAll();
    for (var drugi in svi) {
      if (drugi.gorivo == widget.stanje.gorivo &&
          drugi.id != widget.stanje.id) {
        await DatabaseHelper.instance.update(
          StanjeGoriva(
            id: drugi.id,
            agregat: drugi.agregat,
            gorivo: drugi.gorivo,
            staroStanje: drugi.staroStanje,
            novoStanje: drugi.novoStanje,
            cijena: cijena, // sinkroniziraj cijenu
            stanjeBlagajne: drugi.stanjeBlagajne,
            otpremnice: drugi.otpremnice, // ostavi postojeće
          ),
        );
      }
    }

    setState(() => _isLoading = false);

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Spremljeno uspješno')));
      Navigator.pop(context, true); // vrati true da parent osvježi listu
    }
  }

  Future<void> _obrisiOtpremnicu(int index) async {
    setState(() => _isLoading = true);

    await DatabaseHelper.instance.deleteOtpremnica(widget.stanje.gorivo, index);

    // Učitaj ažurirane otpremnice
    await _ucitajOtpremnice();

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Otpremnica obrisana')));
    }
  }

  Future<void> _obrisiSveOtpremnice() async {
    final potvrda = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Potvrda'),
        content: const Text('Obrisati sve otpremnice?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Odustani'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Obriši'),
          ),
        ],
      ),
    );

    if (potvrda == true) {
      setState(() => _isLoading = true);
      await DatabaseHelper.instance.clearOtpremnice(widget.stanje.gorivo);
      await _ucitajOtpremnice();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sve otpremnice obrisane')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ukupnoOtpremnice = _otpremnice.fold(0.0, (a, b) => a + b);

    return Scaffold(
      appBar: AppBar(
        title: Text('Unos novog stanja'),
        actions: [
          if (_otpremnice.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Obriši sve otpremnice',
              onPressed: _isLoading ? null : _obrisiSveOtpremnice,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                children: [
                  // Informacije o agregatu
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors
                                    .black, // važno jer TextSpan ne nasljeđuje automatski boju
                              ),
                              children: [
                                const TextSpan(text: 'Agregat: '),
                                TextSpan(
                                  text: widget.stanje.agregat.toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors
                                    .black, // važno jer TextSpan ne nasljeđuje automatski boju
                              ),
                              children: [
                                const TextSpan(text: 'Gorivo: '),
                                TextSpan(
                                  text: widget.stanje.gorivo.toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors
                                    .black, // ili koristi Theme.of(context).textTheme.bodyMedium
                              ),
                              children: [
                                const TextSpan(text: 'Staro stanje: '),
                                TextSpan(
                                  text:
                                      '${widget.stanje.staroStanje.toStringAsFixed(2)} L',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Unos podataka
                  TextField(
                    controller: _novoStanjeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Novo stanje agregata (L)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _stanjeBlagajneController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Stanje u  blagajni (L)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  // const SizedBox(height: 12),
                  // TextField(
                  //   controller: _cijenaController,
                  //   keyboardType: const TextInputType.numberWithOptions(
                  //     decimal: true,
                  //   ),
                  //   decoration: const InputDecoration(
                  //     labelText: 'Cijena (€ / L)',
                  //     border: OutlineInputBorder(),
                  //     helperText: 'Mijenja se za sve agregate istog goriva',
                  //   ),
                  // ),
                  const SizedBox(height: 24),

                  // Otpremnice sekcija
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Otpremnice',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ukupno: ${ukupnoOtpremnice.toStringAsFixed(2)} L',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _otpremnicaController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Dodaj otpremnicu (L)',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _dodajOtpremnicu(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        icon: const Icon(Icons.add),
                        onPressed: _dodajOtpremnicu,
                        tooltip: 'Dodaj otpremnicu',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Lista otpremnica
                  if (_otpremnice.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Text(
                          'Nema unesenih otpremnica',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ..._otpremnice.asMap().entries.map((entry) {
                      final index = entry.key;
                      final val = entry.value;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${index + 1}')),
                          title: Text(
                            '${val.toStringAsFixed(2)} L',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _obrisiOtpremnicu(index),
                            tooltip: 'Obriši otpremnicu',
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 24),

                  // Gumb za spremanje
                  ElevatedButton.icon(
                    onPressed: _spremi,
                    icon: const Icon(Icons.save),
                    label: const Text('Spremi sve'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
