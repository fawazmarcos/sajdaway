part of 'main.dart';

class PasswordPage extends StatefulWidget {
  const PasswordPage({
    super.key,
    this.token,
    this.email = '',
    required this.client,
  });
  final String? token;
  final String email;
  final http.Client client;
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _proof = TextEditingController(),
      _password = TextEditingController(),
      _confirmation = TextEditingController();
  bool _sent = false, _busy = false, _hidden = true;
  bool get _recovery => widget.token == null;
  String? _error;
  @override
  void dispose() {
    for (final c in [_email, _proof, _password, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = MosqueApi(client: widget.client);
    final token = widget.token;
    try {
      if (_recovery && !_sent) {
        await api.sendCode(_email.text.trim());
        _sent = true;
        return;
      }
      await api.updatePassword(
        token: token,
        proof: _proof.text,
        email: _email.text.trim(),
        password: _password.text,
        confirmation: _confirmation.text,
      );
      if (!mounted) return;
      if (token != null) {
        await _endAccount(
          context,
          token,
          'Mot de passe modifié. Reconnectez-vous.',
          attention: false,
        );
      } else {
        Navigator.pop(context, _email.text.trim());
      }
    } on SessionExpired {
      if (mounted && token != null) {
        await _endAccount(context, token, 'Session expirée. Reconnectez-vous.');
      }
    } on Exception catch (e) {
      _error = _accountError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _secret(
    TextEditingController controller,
    String label,
    String? Function(String) validate,
  ) {
    final code = _recovery && controller == _proof;
    return TextFormField(
      key: ObjectKey(controller),
      controller: controller,
      enabled: !_busy,
      obscureText: controller == _proof || _hidden,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: [
        code
            ? AutofillHints.oneTimeCode
            : controller == _proof
            ? AutofillHints.password
            : AutofillHints.newPassword,
      ],
      textInputAction: controller == _confirmation
          ? TextInputAction.done
          : TextInputAction.next,
      onFieldSubmitted: controller == _confirmation ? (_) => _submit() : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(code ? Icons.key_outlined : Icons.lock_outline),
        helperText: controller == _password ? '8 caractères minimum' : null,
        suffixIcon: controller != _password
            ? null
            : IconButton(
                tooltip: _hidden
                    ? 'Afficher le nouveau mot de passe et sa confirmation'
                    : 'Masquer le nouveau mot de passe et sa confirmation',
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
      ),
      validator: (value) => validate(value!),
    );
  }

  @override
  Widget build(BuildContext context) => Journey(
    sending: _busy,
    category: 'SÉCURITÉ',
    title: _recovery && !_sent
        ? 'Retrouver\nmon compte'
        : 'Nouveau mot\nde passe',
    intro: !_recovery
        ? 'Après la modification, vous devrez vous reconnecter sur tous vos appareils.'
        : _sent
        ? 'Si un compte existe pour ${_email.text.trim()}, copiez le code reçu par e-mail. Les sessions seront fermées sur tous vos appareils.'
        : 'Indiquez votre adresse pour recevoir un code à usage unique.',
    fields: [
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_recovery && !_sent)
              TextFormField(
                key: ObjectKey(_email),
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Adresse e-mail',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: (v) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim())
                    ? null
                    : 'Adresse e-mail invalide.',
                onFieldSubmitted: (_) => _submit(),
              )
            else ...[
              _secret(
                _proof,
                _recovery ? 'Code reçu par e-mail' : 'Mot de passe actuel',
                (v) => _recovery
                    ? v.trim().length == 64
                          ? null
                          : 'Copiez le code complet.'
                    : v.isEmpty
                    ? 'Indiquez votre mot de passe actuel.'
                    : null,
              ),
              gap,
              _secret(
                _password,
                'Nouveau mot de passe',
                (v) => v.runes.length < 8 || utf8.encode(v).length > 72
                    ? 'Utilisez 8 caractères minimum et 72 octets maximum.'
                    : null,
              ),
              gap,
              _secret(
                _confirmation,
                'Confirmer le mot de passe',
                (v) => v == _password.text
                    ? null
                    : 'Les mots de passe ne correspondent pas.',
              ),
            ],
            gap,
            FormNotice(_error),
            SendAction(
              _recovery && !_sent
                  ? 'Recevoir le code'
                  : 'Modifier le mot de passe',
              _busy,
              _submit,
            ),
            if (_sent)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _sent = false;
                        _hidden = true;
                        _error = null;
                        _proof.clear();
                        _password.clear();
                        _confirmation.clear();
                      }),
                child: const Text(
                  'Modifier l’adresse ou demander un autre code',
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
