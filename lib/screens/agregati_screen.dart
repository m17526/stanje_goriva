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
  late Future<List<StanjeGoriva>> _stanja;

  @override
  void initState() {
    super.initState();
    _stanja = DatabaseHelper.instance.readAll();
  }

  void _refreshData() {
    setState(() {
      _stanja = DatabaseHelper.instance.readAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stanje goriva'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PostavkeScreen()),
              ).then((_) => _refreshData());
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
        ],
      ),
      body: FutureBuilder<List<StanjeGoriva>>(
        future: _stanja,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final podaci = snapshot.data!;
          if (podaci.isEmpty) {
            return const Center(child: Text('Nema podataka u bazi.'));
          }
          return ListView.builder(
            itemCount: podaci.length,
            itemBuilder: (context, index) {
              final stanje = podaci[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                    // 'Blagajna: ${stanje.stanjeBlagajne.toStringAsFixed(2)} L\n'
                    // 'Razlika: ${stanje.razlikaULitrima.toStringAsFixed(2)} L\n',
                    'Cijena: ${stanje.cijena.toStringAsFixed(2)} €/L   /   ${(stanje.prodano * stanje.cijena).toStringAsFixed(2)} €',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  trailing: const Icon(Icons.edit),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UnosNovogStanjaScreen(stanje: stanje),
                      ),
                    ).then((_) => _refreshData());
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
