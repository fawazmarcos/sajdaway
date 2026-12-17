part of 'main.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({
    this.expired = false,
    this.client,
    this.standalone = false,
    this.owner,
    this.placeName,
    super.key,
  });

  final bool standalone;
  final http.Client? client;
  final bool expired;
  final int? owner;
  final String? placeName;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _confirmation = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _verifying = false;
  bool _register = false;
  bool _loading = false;

  @override
  void dispose() {
    if (widget.client == null) {
      _client.close();
    }
    _code.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  late final _client = widget.client ?? http.Client();
  final _form = GlobalKey<FormState>();
  bool _hidden = true;
  String? _error;

  Future<void> _submit({bool resend = false}) async {
    if (_loading || (!resend && !_form.currentState!.validate())) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await MosqueApi(client: _client).authenticate(
        email: _email.text.trim(),
        password: _password.text,
        confirmation: _register ? _confirmation.text : null,
        name: _register && !_verifying ? _name.text.trim() : null,
        verificationCode: _verifying && !resend ? _code.text.trim() : null,
        resend: resend,
      );
      try {
        if (widget.owner != null && widget.owner != session.userId) {
          await mobileSession.discard(
            session.token,
            MosqueApi(client: _client).revoke,
          );
          throw const FormFailure(
            'Reconnectez-vous au compte utilisé pour ce brouillon.',
          );
        }
        await mobileSession.save(
          session.token,
          userId: session.userId,
          expiresAt: session.expiresAt,
        );
        unawaited(mobileSession.retryRevocations());
      } on PlatformException {
        await mobileSession.discard(
          session.token,
          MosqueApi(client: _client).revoke,
        );
        throw const FormFailure(
          'Impossible de sécuriser votre session. Déverrouillez l’appareil et réessayez.',
        );
      }
      if (!mounted) return;
      _password.clear();
      Navigator.pop(context, true);
    } on EmailVerificationRequired {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _verifying = true;
        _code.clear();
      });
      if (resend) _feedback(context, 'Un nouveau code a été demandé.');
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e is FormFailure
              ? e.message
              : 'Connexion indisponible. Vérifiez votre réseau et réessayez.';
        });
      }
    }
  }

  void _toggle() {
    FocusScope.of(context).unfocus();
    _form.currentState?.clearError();
    _confirmation.clear();
    setState(() {
      _register = !_register;
      _hidden = true;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_verifying) {
      return Journey(
        category: 'MON COMPTE',
        title: 'Vérifiez votre e-mail',
        intro:
            'Saisissez le code à six chiffres envoyé à ${_email.text.trim()}. Il est valable 10 minutes.',
        sending: _loading,
        fields: [
          Form(
            key: _form,
            child: TextFormField(
              controller: _code,
              enabled: !_loading,
              autofocus: true,
              autofillHints: const [AutofillHints.oneTimeCode],
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(
                labelText: 'Code de confirmation',
                prefixIcon: Icon(Icons.mark_email_read_outlined),
              ),
              validator: (v) =>
                  v?.length == 6 ? null : 'Saisissez les six chiffres du code.',
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          gap,
          FormNotice(_error),
          SendAction('Confirmer mon adresse', _loading, _submit),
          TextButton(
            onPressed: _loading ? null : () => _submit(resend: true),
            child: const Text('Renvoyer un code'),
          ),
          TextButton(
            onPressed: _loading
                ? null
                : () => setState(() {
                    _register = false;
                    _verifying = false;
                    _error = null;
                    _code.clear();
                  }),
            child: const Text('Retour à la connexion'),
          ),
        ],
      );
    }
    return Journey(
      sending: _loading,
      category: widget.standalone
          ? 'MON COMPTE'
          : widget.expired
          ? 'SESSION EXPIRÉE'
          : widget.placeName == null
          ? 'CONTRIBUTION'
          : 'SIGNALEMENT',
      title: _register ? 'Créer un\ncompte' : 'Se connecter',
      intro: widget.expired
          ? 'Votre saisie est conservée. Reconnectez-vous pour poursuivre.'
          : _register
          ? 'Votre nom reste privé. Vos contributions sont anonymes par défaut.'
          : widget.standalone
          ? 'Retrouvez votre compte pour proposer une mosquée ou signaler une erreur.'
          : widget.placeName == null
          ? 'Connectez-vous pour proposer une mosquée. Chaque fiche est vérifiée avant publication.'
          : 'Connectez-vous pour signaler un problème sur la fiche « ${widget.placeName ?? 'Mosquée'} ».',
      fields: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: _register
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: TextFormField(
                            controller: _name,
                            enabled: !_loading,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            decoration: const InputDecoration(
                              labelText: 'Nom',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (v) => v!.trim().isEmpty
                                ? 'Indiquez votre nom.'
                                : v.trim().length > 100
                                ? '100 caractères maximum.'
                                : null,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                TextFormField(
                  controller: _email,
                  enabled: !_loading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Adresse e-mail',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  validator: (v) =>
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim())
                      ? null
                      : 'Saisissez une adresse e-mail valide.',
                ),
                gap,
                TextFormField(
                  controller: _password,
                  enabled: !_loading,
                  obscureText: _hidden,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: [
                    _register
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  textInputAction: _register
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onFieldSubmitted: _register ? null : (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Mot de passe',
                    helperText: _register ? '8 caractères minimum' : null,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _hidden
                          ? 'Afficher le mot de passe'
                          : 'Masquer le mot de passe',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => v!.isEmpty
                      ? 'Indiquez votre mot de passe.'
                      : _register && v.length < 8
                      ? 'Utilisez au moins 8 caractères.'
                      : null,
                ),
                if (_register) ...[
                  gap,
                  TextFormField(
                    controller: _confirmation,
                    enabled: !_loading,
                    obscureText: _hidden,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: const InputDecoration(
                      labelText: 'Confirmer le mot de passe',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) => v != _password.text
                        ? 'Les mots de passe ne correspondent pas.'
                        : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        FormNotice(_error),
        SendAction(
          _register ? 'Créer mon compte' : 'Me connecter',
          _loading,
          _submit,
        ),
        if (!_register)
          TextButton(
            onPressed: _loading
                ? null
                : () async {
                    final email = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            PasswordPage(client: _client, email: _email.text),
                      ),
                    );
                    if (!context.mounted || email == null) return;
                    _email.text = email;
                    _password.clear();
                    setState(() => _error = null);
                    _feedback(context, 'Mot de passe modifié. Connectez-vous.');
                  },
            child: const Text('Mot de passe oublié ?'),
          ),
        const _InformationLink(),
        const Center(
          child: Text(
            '© 2026 MacoTech',
            style: TextStyle(color: Color(0xff526961), fontSize: 13),
          ),
        ),
        if (!widget.expired) ...[
          gap,
          TextButton(
            onPressed: _loading ? null : _toggle,
            child: Text(_register ? 'J’ai déjà un compte' : 'Créer un compte'),
          ),
        ],
      ],
    );
  }
}

class _InformationLink extends StatelessWidget {
  const _InformationLink();

  @override
  Widget build(BuildContext context) {
    return TextButton(
      child: const Text('Confidentialité et conditions d’utilisation'),
      onPressed: () async {
        final uri = Uri.parse(MosqueApi.baseUrl).replace(path: '/informations');
        try {
          if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            return;
          }
        } on PlatformException {
          // The platform may have no browser available.
        }
        if (context.mounted) {
          _feedback(
            context,
            'Impossible d’ouvrir la page. Réessayez depuis votre navigateur.',
            attention: true,
          );
        }
      },
    );
  }
}
