import 'package:flutter/material.dart';

import '../config.dart';
import '../theme.dart';

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  late final TextEditingController _ctl =
      TextEditingController(text: AppConfig.base.value);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Configuração',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Painel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Endereço base da plataforma',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text(
                'O padrão é a produção pública. O sandbox é protegido por chave '
                'de acesso e responde 403 para o app.',
                style: TextStyle(color: FotonsCores.textoMudo, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: AppConfig.basepadrao,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton(
                    onPressed: () async {
                      await AppConfig.salvar(_ctl.text);
                      _ctl.text = AppConfig.base.value;
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Endereço salvo')),
                      );
                    },
                    child: const Text('Salvar'),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      await AppConfig.salvar(AppConfig.basepadrao);
                      _ctl.text = AppConfig.base.value;
                    },
                    child: const Text('Restaurar padrão'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Painel(
          child: Text(
            'Fótons App · base 0.1.0\n'
            'Um código só para Android, iOS, iPad, tablets, Windows e Mac.',
            style: TextStyle(color: FotonsCores.textoMudo, height: 1.5),
          ),
        ),
      ],
    );
  }
}
