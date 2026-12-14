part of 'main.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.token,
    this.client,
    this.onSaved,
  });
  final VoidCallback? onSaved;
  final String token;
  final http.Client? client;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController(), _alias = TextEditingController();
  final _form = GlobalKey<FormState>();
  late final _client = widget.client ?? http.Client();
  Profile? _saved;
  Signature _mode = Signature.anonymous;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _name.dispose();
    _alias.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy) return;
    final saved = _saved;
    if (saved != null && !_form.currentState!.validate()) return;
    if (saved != null) FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = MosqueApi(client: _client);
      if (saved == null) {
        final profile = await api.profile(widget.token);
        if (!mounted) return;
        _saved = profile;
        _name.text = profile.name;
        _alias.text = profile.alias ?? '';
        _mode = profile.signature;
      } else {
        final profile = (
          name: _name.text.trim(),
          email: saved.email,
          alias: _alias.text.trim().isEmpty ? null : _alias.text.trim(),
          signature: _mode,
        );
        await api.saveProfile(widget.token, profile);
        widget.onSaved?.call();
        if (!mounted) return;
        _saved = profile;
        _feedback(context, 'Profil enregistré.');
      }
    } on SessionExpired {
      if (mounted) {
        await _endAccount(
          context,
          widget.token,
          'Session expirée. Reconnectez-vous.',
        );
      }
    } on Exception catch (e) {
      _error = _accountError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    return Journey(
      category: 'ESPACE PERSONNEL',
      title: 'Mon compte',
      sending: _busy && saved != null,
      intro: saved?.email ?? 'Gérez votre identité sur SajdaWay.',
      fields: [
        if (saved == null) ...[
          if (_busy)
            const LinearProgressIndicator(
              semanticsLabel: 'Chargement du profil',
            )
          else ...[
            FormNotice(_error),
            OutlinedButton(onPressed: _run, child: const Text('Réessayer')),
          ],
        ] else ...[
          for (final entry in [
            (
              label: 'Mes contributions',
              icon: Icons.volunteer_activism_outlined,
              page: () =>
                  ContributionHistory(token: widget.token, client: _client),
            ),
            (
              label: 'Mes signalements',
              icon: Icons.outlined_flag_rounded,
              page: () => ReportHistory(token: widget.token, client: _client),
            ),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(entry.icon, color: pine),
              title: Text(
                entry.label,
                style: const TextStyle(
                  color: pine,
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _busy
                  ? null
                  : () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(builder: (_) => entry.page()),
                    ),
            ),
          gap,
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !_busy,
                  decoration: const InputDecoration(
                    labelText: 'Nom',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => v!.trim().isEmpty || v.trim().length > 100
                      ? 'Indiquez un nom de 1 à 100 caractères.'
                      : null,
                ),
                gap,
                TextFormField(
                  controller: _alias,
                  enabled: !_busy,
                  decoration: const InputDecoration(
                    labelText: 'Pseudonyme',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: (v) {
                    final text = v!.trim();
                    if (text.isEmpty && _mode != Signature.pseudonym) {
                      return null;
                    }
                    return text.length < 2 ||
                            text.length > 40 ||
                            text.contains('@')
                        ? 'Choisissez un pseudonyme de 2 à 40 caractères.'
                        : null;
                  },
                ),
                const _Section('Signature des contributions'),
                const Text(
                  'Choisissez ce qui apparaît sur les fiches publiées. Votre e-mail reste privé.',
                ),
                gap,
                RadioGroup<Signature>(
                  groupValue: _mode,
                  onChanged: (value) {
                    if (!_busy && value != null) setState(() => _mode = value);
                  },
                  child: Column(
                    children: [
                      for (final mode in Signature.values)
                        RadioListTile<Signature>(
                          value: mode,
                          enabled: !_busy,
                          selected: _mode == mode,
                          selectedTileColor: const Color(0xffe6f1eb),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          secondary: Icon(mode.icon, color: pine),
                          title: Text(mode.label),
                        ),
                    ],
                  ),
                ),
                gap,
                Text(
                  saved.signature != Signature.anonymous &&
                          saved.signature != _mode
                      ? 'Enregistrer retirera définitivement votre signature des anciennes contributions.'
                      : _mode == Signature.anonymous
                      ? 'Aucune signature publique.'
                      : 'Les fiches déjà signées suivront vos modifications. Activez la signature à chaque ajout pour la rendre visible.',
                  style: const TextStyle(color: pine, height: 1.4),
                ),
                gap,
                FormNotice(_error),
                SendAction('Enregistrer', _busy, _run),
              ],
            ),
          ),
          const _Section('Sécurité'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline),
            trailing: const Icon(Icons.chevron_right),
            title: const Text('Modifier le mot de passe'),
            enabled: !_busy,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    PasswordPage(token: widget.token, client: _client),
              ),
            ),
          ),
        ],
        gap,
        const _InformationLink(),
        const Center(
          child: Text(
            '© 2026 MacoTech',
            style: TextStyle(color: Color(0xff526961), fontSize: 13),
          ),
        ),
        TextButton.icon(
          onPressed: _busy && saved != null
              ? null
              : () async {
                  await _AccountButton._logout(context, widget.token);
                  if (context.mounted && mobileSession.token == null) {
                    Navigator.pop(context);
                  }
                },
          icon: const Icon(Icons.logout),
          label: const Text('Se déconnecter'),
        ),
      ],
    );
  }
}
