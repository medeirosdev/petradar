import 'package:flutter/material.dart';
import '../services/local_store.dart';
import '../theme/app_theme.dart';
import 'account_screen.dart';
import 'devices_screen.dart';
import 'edit_pet_screen.dart';
import 'welcome_screen.dart';

const _kTeamMembers = [
  'Grazielle Oliveira',
  'Yudi Mathias',
  'Enzo Candido',
  'Geovanna Rodrigues',
];

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  double _radius = 200;
  String _unit = 'km';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final n = await LocalStore.instance.getNotificationsEnabled();
    final r = await LocalStore.instance.getSafeAreaRadius();
    final u = await LocalStore.instance.getUnit();
    if (!mounted) return;
    setState(() {
      _notifications = n;
      _radius = r;
      _unit = u;
    });
  }

  Future<void> _logout() async {
    await LocalStore.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const _SectionLabel('CONTA'),
          ListTile(
            leading: const Icon(Icons.person_outline, color: AppColors.primary),
            title: const Text('Meu perfil'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AccountScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.pets_outlined, color: AppColors.primary),
            title: const Text('Informações do pet'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const EditPetScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.watch_outlined, color: AppColors.primary),
            title: const Text('Dispositivos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const DevicesScreen())),
          ),
          const Divider(),
          const _SectionLabel('PREFERÊNCIAS'),
          SwitchListTile(
            secondary: const Icon(
              Icons.shield_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Áreas seguras'),
            subtitle: Text('Raio de ${_radius.toInt()} m'),
            value: _radius > 0,
            onChanged: (v) async {
              final newRadius = v ? 200.0 : 0.0;
              setState(() => _radius = newRadius);
              await LocalStore.instance.setSafeAreaRadius(newRadius);
            },
          ),
          if (_radius > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Slider(
                value: _radius,
                min: 50,
                max: 1000,
                divisions: 19,
                label: '${_radius.toInt()} m',
                onChanged: (v) => setState(() => _radius = v),
                onChangeEnd: (v) => LocalStore.instance.setSafeAreaRadius(v),
              ),
            ),
          SwitchListTile(
            secondary: const Icon(
              Icons.notifications_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Notificações'),
            value: _notifications,
            onChanged: (v) async {
              setState(() => _notifications = v);
              await LocalStore.instance.setNotificationsEnabled(v);
            },
          ),
          ListTile(
            leading: const Icon(Icons.straighten, color: AppColors.primary),
            title: const Text('Unidades de medida'),
            trailing: DropdownButton<String>(
              value: _unit,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'km', child: Text('Quilômetros')),
                DropdownMenuItem(value: 'mi', child: Text('Milhas')),
              ],
              onChanged: (v) async {
                if (v == null) return;
                setState(() => _unit = v);
                await LocalStore.instance.setUnit(v);
              },
            ),
          ),
          const Divider(),
          const _SectionLabel('SUPORTE'),
          ListTile(
            leading: const Icon(Icons.help_outline, color: AppColors.primary),
            title: const Text('Central de ajuda'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline, color: AppColors.primary),
            title: const Text('Fale conosco'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: const Text('Sobre o app'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'PetSafe Collar',
              applicationVersion: '1.0.0',
              applicationIcon: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/logo.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
              children: [
                const Text(
                  'Aplicativo de TCC para localização e segurança de pets. Todos os dados ficam armazenados localmente no dispositivo.',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Desenvolvido por',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                ..._kTeamMembers.map(
                  (name) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.circle,
                          size: 5,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(name),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: const Text(
              'Sair da conta',
              style: TextStyle(color: AppColors.danger),
            ),
            onTap: _logout,
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
