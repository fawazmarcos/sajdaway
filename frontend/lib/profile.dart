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
  late final _client = widget.client ?? http.Client();
  Profile? _profile;
  String? _error;
  late final _sessionBound = mobileSession.token == widget.token;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (_sessionBound) {
      _profile = mobileSession.profileFor(widget.token);
      mobileSession.addListener(_sessionChanged);
    }
    if (_profile == null) _load();
  }

  void _sessionChanged() {
    if (!mounted || mobileSession.token == widget.token) return;
    setState(() => _profile = null);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Future<Profile> _read() async {
    final injected = widget.client;
    final client = injected ?? http.Client();
    try {
      return await MosqueApi(client: client).profile(widget.token);
    } finally {
      if (injected == null) client.close();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    setState(() => _error = null);
    try {
      final result = _sessionBound
          ? await mobileSession.loadProfile(widget.token, _read)
          : await _read();
      if (mounted) setState(() => _profile = result);
    } on SessionExpired {
      if (mounted && (!_sessionBound || mobileSession.token == widget.token)) {
        mobileSession.removeListener(_sessionChanged);
        await _endAccount(
          context,
          widget.token,
          'Session expirée. Reconnectez-vous.',
        );
      }
    } on Exception catch (e) {
      if (mounted) {
        if (_profile == null) {
          setState(() => _error = _accountError(e));
        } else {
          _feedback(
            context,
            'Actualisation impossible. Votre profil reste disponible.',
            attention: true,
          );
        }
      }
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    mobileSession.removeListener(_sessionChanged);
    if (widget.client == null) _client.close();
    super.dispose();
  }

  Future<void> _edit(Profile profile) async {
    final result = await Navigator.push<Profile>(
      context,
      MaterialPageRoute(
        builder: (_) => _ProfileEditor(
          profile: profile,
          token: widget.token,
          client: _client,
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (_sessionBound) mobileSession.rememberProfile(widget.token, result);
    setState(() => _profile = result);
    widget.onSaved?.call();
    _feedback(context, 'Profil enregistré.');
  }

  Widget _link(String title, IconData icon, VoidCallback action) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: Icon(icon, color: pine),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    trailing: const Icon(Icons.chevron_right_rounded, color: pine),
    onTap: action,
  );

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      appBar: SectionBar(
        'Mon compte',
        actions: [
          if (profile != null)
            IconButton(
              tooltip: 'Actualiser le profil',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (profile == null && _error == null)
                    const _ProfileSkeleton()
                  else if (profile == null) ...[
                    FormNotice(_error),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: pine,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: const Color(0xffffe7ad),
                            foregroundColor: pine,
                            child: Text(
                              profile.name
                                  .trim()
                                  .split(RegExp(r'\s+'))
                                  .where((part) => part.isNotEmpty)
                                  .take(2)
                                  .map(
                                    (part) =>
                                        part.characters.first.toUpperCase(),
                                  )
                                  .join(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontFamily: 'Georgia',
                                    fontSize: 23,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  profile.email,
                                  style: const TextStyle(
                                    color: Color(0xffdcebe3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _Section('Mon activité'),
                    _link(
                      'Mes contributions',
                      Icons.volunteer_activism_outlined,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ContributionHistory(
                            token: widget.token,
                            client: _client,
                          ),
                        ),
                      ),
                    ),
                    _link(
                      'Mes signalements',
                      Icons.outlined_flag_rounded,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ReportHistory(
                            token: widget.token,
                            client: _client,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 20),
                    const _Section('Réglages'),
                    _link(
                      'Identité et signature',
                      Icons.edit_outlined,
                      () => _edit(profile),
                    ),
                    _link(
                      'Modifier le mot de passe',
                      Icons.lock_outline,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PasswordPage(
                            token: widget.token,
                            client: _client,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (profile != null || _error != null) ...[
                    gap,
                    TextButton.icon(
                      onPressed: () async {
                        await _AccountButton._logout(context, widget.token);
                        if (context.mounted &&
                            ModalRoute.of(context)?.isCurrent == true &&
                            mobileSession.token == null) {
                          Navigator.pop(context);
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Se déconnecter'),
                    ),
                    const _InformationLink(),
                    const Center(
                      child: Text(
                        '© 2026 MacoTech',
                        style: TextStyle(
                          color: Color(0xff526961),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Chargement du profil',
    liveRegion: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xffeef2ed),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              _PlaceholderBlock(50, width: 50, radius: 25),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: .58,
                      child: _PlaceholderBlock(18),
                    ),
                    SizedBox(height: 8),
                    FractionallySizedBox(
                      widthFactor: .86,
                      child: _PlaceholderBlock(12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (var group = 0; group < 2; group++) ...[
          const SizedBox(height: 26),
          const _PlaceholderBlock(18, width: 104),
          const SizedBox(height: 8),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  const _PlaceholderBlock(24, width: 24),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: row == 0 ? 0.62 : 0.46,
                        child: const _PlaceholderBlock(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    ),
  );
}
