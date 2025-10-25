import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/stanje_goriva_model.dart';
import 'unos_novog_stanja_screen.dart';
import 'postavke_screen.dart';
import 'trenutno_stanje_screen.dart';

class AgregatiScreen extends StatefulWidget {
  const AgregatiScreen({super.key});

  @override
  State<AgregatiScreen> createState() => _AgregatiScreenState();
}

class _AgregatiScreenState extends State<AgregatiScreen> {
  List<StanjeGoriva> _stanja = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _ucitajPodatke();
  }

  Future<void> _ucitajPodatke() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final podaci = await DatabaseHelper.instance.readAll();
      setState(() {
        _stanja = podaci;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Greška pri učitavanju podataka: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Greška: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stanje goriva'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PostavkeScreen()),
              );
              _ucitajPodatke();
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TrenutnoStanjeScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _ucitajPodatke,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _stanja.isEmpty
          ? const Center(
              child: Text(
                'Nema podataka u bazi.',
                style: TextStyle(fontSize: 16),
              ),
            )
          : RefreshIndicator(
              onRefresh: _ucitajPodatke,
              child: ListView.builder(
                itemCount: _stanja.length,
                itemBuilder: (context, index) {
                  final stanje = _stanja[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: ListTile(
                      title: Text(
                        '${stanje.agregat} - ${stanje.gorivo.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Prodano: ${stanje.prodano.toStringAsFixed(2)} L\n'
                        'Cijena: ${stanje.cijena.toStringAsFixed(2)} €/L   /   ${(stanje.prodano * stanje.cijena).toStringAsFixed(2)} €',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      trailing: const Icon(Icons.edit),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                UnosNovogStanjaScreen(stanje: stanje),
                          ),
                        );
                        _ucitajPodatke();
                      },
                    ),
                  );
                },
              ),
            ),
    );
  }
}
