part of 'main.dart';

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({
    required this.profile,
    required this.token,
    required this.client,
  });
  final Profile profile;
  final String token;
  final http.Client client;
  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _alias = TextEditingController(text: widget.profile.alias);
  late Signature _mode = widget.profile.signature;
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _alias.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final profile = (
      name: _name.text.trim(),
      email: widget.profile.email,
      alias: _alias.text.trim().isEmpty ? null : _alias.text.trim(),
      signature: _mode,
    );
    try {
      await MosqueApi(client: widget.client).saveProfile(widget.token, profile);
      if (mounted) Navigator.pop(context, profile);
    } on SessionExpired {
      if (mounted) {
        await _endAccount(
          context,
          widget.token,
          'Session expirée. Reconnectez-vous.',
        );
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = _accountError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: SectionBar('Identité et signature', locked: _busy),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Form(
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
                      validator: (v) =>
                          v!.trim().isEmpty || v.trim().length > 100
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
                        if (!_busy && value != null) {
                          setState(() => _mode = value);
                        }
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
                      widget.profile.signature != Signature.anonymous &&
                              widget.profile.signature != _mode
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
            ),
          ),
        ),
      ),
    ),
  );
}
