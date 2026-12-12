part of 'main.dart';

Future<City?> _cityAtEntrance(LatLng point) async {
  if (geo.GeocodingPlatformFactory.instance == null) return null;
  final places = await geo.Geocoding(
    locale: const Locale('fr'),
  ).placemarkFromCoordinates(point.latitude, point.longitude);
  for (final place in places) {
    final city = place.locality?.trim() ?? '';
    final country = place.country?.trim() ?? '';
    if (city.isNotEmpty || country.isNotEmpty) {
      return (name: city, country: country);
    }
  }
  return null;
}

enum _Task { photo, send }

class ContributionPage extends StatefulWidget {
  const ContributionPage({
    super.key,
    this.client,
    this.selection,
    this.correction,
    this.locate = _currentFix,
    this.initialCenter,
    this.resolveCity = _cityAtEntrance,
  });
  final http.Client? client;
  final PhotoSelection? selection;
  final Proposal? correction;
  final Future<LocationFix> Function() locate;
  final LatLng? initialCenter;
  final Future<City?> Function(LatLng) resolveCity;
  @override
  State<ContributionPage> createState() => _ContributionPageState();
}

class _ContributionPageState extends State<ContributionPage> {
  final _name = TextEditingController(), _address = TextEditingController();
  late final _client = widget.client ?? http.Client();
  final _owner = mobileSession.userId;
  final _description = TextEditingController();
  final _city = TextEditingController(), _country = TextEditingController();
  LatLng? _labelPoint;
  int _lookup = 0;
  bool _resolving = false;
  void _entranceChanged(LatLng? point) {
    final generation = ++_lookup;
    setState(() {
      _confirmed = point;
      _error = null;
      _settings = null;
      _resolving = false;
      if (point != null && point != _labelPoint) {
        _city.clear();
        _country.clear();
      }
    });
    if (point == null) return;
    _labelPoint = point;
    if (_city.text.isNotEmpty && _country.text.isNotEmpty) return;
    setState(() => _resolving = true);
    unawaited(_suggestCity(point, generation));
  }

  Future<void> _suggestCity(LatLng point, int generation) async {
    try {
      final city = await widget
          .resolveCity(point)
          .timeout(const Duration(seconds: 6));
      if (!mounted || generation != _lookup || city == null) return;
      if (_city.text.isEmpty) _city.text = city.name;
      if (_country.text.isEmpty) _country.text = city.country;
    } on Exception {
      // The contributor can always identify the locality manually.
    } finally {
      if (mounted && generation == _lookup) setState(() => _resolving = false);
    }
  }

  bool _removePhotos = false;
  final _prayer = <String, String>{};
  Signature _signature = Signature.anonymous;
  String? _credit;
  bool _sign = false;
  bool _signatureFailed = false;
  @override
  void initState() {
    super.initState();
    if (widget.correction case final item?) {
      _prayer.addAll(item.prayer);
      _labelPoint = item.point;
      _city.text = item.city;
      _country.text = item.country;
      _name.text = item.name;
      _address.text = item.address;
      _description.text = item.description;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _entranceKey.currentState?.restoreDraft(item.point);
      });
    }
    final token = mobileSession.token;
    if (token != null) unawaited(_loadSignature(token));
    if (_owner != null && token != null) {
      _task = _Task.photo;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_restorePicker());
      });
    }
  }

  Future<void> _loadSignature(String token) async {
    try {
      final profile = await MosqueApi(client: _client).profile(token);
      if (!mounted || mobileSession.token != token) return;
      setState(() {
        _signature = profile.signature;
        _credit = switch (_signature) {
          Signature.public => profile.name,
          Signature.pseudonym => profile.alias,
          Signature.anonymous => null,
        };
      });
    } on Exception {
      if (mounted) setState(() => _signatureFailed = true);
    }
  }

  final _entranceKey = GlobalKey<_EntrancePickerState>();
  final _form = GlobalKey<FormState>();
  late final _selection = widget.selection ?? PhotoSelection();
  late final _checkpoint = PhotoCheckpoint(
    MosqueApi.baseUrl,
    scope: widget.correction == null
        ? 'new'
        : '${widget.correction!.id}-${widget.correction!.revision}',
  );
  String? _photoNotice;
  List<Uint8List> get _photos => _selection.files;
  LatLng? _confirmed;
  _Task? _task;
  String? _error;
  Future<bool> Function()? _settings;
  bool get _busy => _task != null;
  @override
  void dispose() {
    _city.dispose();
    _country.dispose();
    _name.dispose();
    _description.dispose();
    _address.dispose();
    if (widget.client == null) _client.close();
    super.dispose();
  }

  Future<void> _run(_Task task, Future<void> Function() work) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _task = task;
      _error = null;
      _settings = null;
    });
    final token = mobileSession.token;
    try {
      if (token != null && mobileSession.userId != _owner) {
        throw const FormFailure('Compte modifié. Rouvrez le formulaire.');
      }
      await work();
    } on SessionExpired {
      if (mounted) _error = await _recover(context, token, _owner);
    } on FormFailure catch (e) {
      _error = e.message;
    } on TimeoutException {
      _error =
          'Envoi non confirmé. Vérifiez votre connexion avant de réessayer.';
    } on PlatformException catch (e) {
      if (e.code.contains('denied') || e.code.contains('restricted')) {
        _settings = Geolocator.openAppSettings;
        _error = 'Accès refusé. Vérifiez les autorisations de SajdaWay.';
      } else {
        _error = 'Source indisponible. Essayez une autre photo.';
      }
    } on Exception {
      _error = switch (task) {
        _Task.photo => 'Impossible de lire la photo. Essayez une autre image.',
        _Task.send => 'Envoi non confirmé. Vérifiez votre connexion.',
      };
    } finally {
      if (mounted) setState(() => _task = null);
    }
  }

  Future<void> _restorePicker() async {
    try {
      final draft = await _checkpoint.take(_owner);
      // Drain Android's pending result even if it belongs to a different account.
      if (mounted && draft != null && mobileSession.userId == _owner) {
        _labelPoint = draft.point;
        _city.text = draft.city;
        _country.text = draft.country;
        _name.text = draft.name;
        _address.text = draft.address;
        _description.text = draft.description;
        _prayer
          ..clear()
          ..addAll(draft.prayer);
        _photos.addAll(draft.photos);
        if (draft.point case final point?) {
          _entranceKey.currentState?.restoreDraft(point);
        }
        _photoNotice = draft.missing
            ? 'Brouillon repris. Une photo manque, vérifiez la sélection.'
            : 'Brouillon repris. Vérifiez les photos et confirmez à nouveau l’entrée.';
      }
      final lost = await _selection.recover();
      if (!mounted || draft == null || mobileSession.userId != _owner) return;
      if (lost.isNotEmpty) {
        final message = await _selection.append(lost);
        if (message != null) _photoNotice = '$_photoNotice $message';
      }
    } on Exception {
      _photoNotice =
          'Récupération incomplète. Vérifiez les photos avant l’envoi.';
    } finally {
      if (mounted) setState(() => _task = null);
    }
  }

  Future<void> _choose() async {
    if (_busy || _photos.length >= maxPhotos) return;
    FocusScope.of(context).unfocus();
    final source = await _photoSource(context, maxPhotos - _photos.length);
    if (!mounted || source == null) return;
    await _run(_Task.photo, () async {
      _photoNotice = null;
      final owner = _owner;
      if (owner == null ||
          owner != mobileSession.userId ||
          mobileSession.token == null) {
        throw SessionExpired();
      }
      await _checkpoint.save(owner, (
        name: _name.text,
        address: _address.text,
        point: _entranceKey.currentState?.draft,
        photos: _photos,
        missing: false,
        prayer: _prayer,
        city: _labelPoint == _entranceKey.currentState?.draft ? _city.text : '',
        country: _labelPoint == _entranceKey.currentState?.draft
            ? _country.text
            : '',
        description: _description.text,
      ));
      try {
        if (!mounted) return;
        final picked = await _selection.pick(source);
        if (!mounted || mobileSession.userId != owner) return;
        _photoNotice = await _selection.append(picked);
      } on InvalidPhoto catch (e) {
        _photoNotice = e.message;
      } finally {
        await _checkpoint.take(null);
      }
    });
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) {
      throw const FormFailure('Vérifiez les informations de la mosquée.');
    }
    final point = _confirmed;
    if (point == null) {
      await Scrollable.ensureVisible(
        _entranceKey.currentContext!,
        duration: const Duration(milliseconds: 250),
      );
      throw const FormFailure(
        'Choisissez l’emplacement puis confirmez l’entrée.',
      );
    }
    final token = mobileSession.token;
    if (token == null || _owner == null || mobileSession.userId != _owner) {
      throw SessionExpired();
    }
    await MosqueApi(client: _client)
        .submitContribution(
          token: token,
          name: _name.text.trim(),
          address: _address.text.trim(),
          locality: (name: _city.text, country: _country.text),
          latitude: point.latitude,
          longitude: point.longitude,
          correction: widget.correction,
          prayer: _prayer,
          description: _description.text.trim(),
          removePhotos: _removePhotos,
          photos: _photos,
          signature: _sign ? _signature : Signature.anonymous,
        )
        .timeout(const Duration(seconds: 45));
    if (mounted) {
      _finish(
        context,
        widget.correction == null
            ? 'Proposition reçue. Elle sera vérifiée avant publication.'
            : 'Correction reçue.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => _Editor(
    title: widget.correction == null
        ? 'Proposer une mosquée'
        : 'Corriger la proposition',
    busy: _busy,
    error: _error,
    action: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_settings != null)
          TextButton(
            onPressed: () async {
              try {
                if (await _settings!()) return;
              } on PlatformException {
                // Manual instructions remain available if settings cannot be opened.
              }
              if (mounted) {
                setState(
                  () => _error =
                      'Ouvrez les réglages de SajdaWay sur le téléphone.',
                );
              }
            },
            child: const Text('Ouvrir les réglages'),
          ),
        SendAction(
          widget.correction == null
              ? 'Soumettre à la modération'
              : 'Renvoyer pour vérification',
          _task == _Task.send,
          _busy ? null : () => _run(_Task.send, _send),
        ),
      ],
    ),
    children: [
      if (widget.correction?.note case final note?) ...[
        const _Section('À corriger'),
        Text(note),
        gap,
      ],
      const _Section('Où se trouve l’entrée ?'),
      _EntrancePicker(
        key: _entranceKey,
        api: MosqueApi(client: _client),
        locate: widget.locate,
        enabled: !_busy,
        confirmed: _confirmed,
        initialCenter: widget.initialCenter,
        onChange: _entranceChanged,
      ),
      const _Section('Le lieu de prière'),
      Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nom de la mosquée',
                prefixIcon: Icon(Icons.mosque_outlined),
              ),
              validator: (v) => v!.trim().isEmpty
                  ? 'Indiquez le nom de la mosquée.'
                  : v.trim().length > 160
                  ? '160 caractères maximum.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'Quartier ou repère (facultatif)',
                prefixIcon: Icon(Icons.signpost_outlined),
              ),
              validator: (v) =>
                  v!.trim().length > 255 ? '255 caractères maximum.' : null,
            ),
            if (_confirmed != null) ...[
              gap,
              if (_resolving) const Text('Recherche de la ville et du pays…'),
              const Text('Vérifiez la ville et le pays de cette entrée.'),
              for (final field in [
                (controller: _city, label: 'Ville'),
                (controller: _country, label: 'Pays'),
              ]) ...[
                gap,
                TextFormField(
                  controller: field.controller,
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: field.label),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty || value!.trim().length > 100
                      ? 'Indiquez un libellé de 1 à 100 caractères.'
                      : null,
                ),
              ],
            ],
            if (widget.correction != null) ...[
              gap,
              TextFormField(
                controller: _description,
                enabled: !_busy,
                maxLines: 3,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Description (facultatif)',
                ),
              ),
            ],
          ],
        ),
      ),
      const _Section('Photos', optional: true),
      if ((widget.correction?.photoCount ?? 0) > 0) ...[
        if (_photos.isEmpty)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Conserver les photos existantes (${widget.correction!.photoCount})',
            ),
            value: !_removePhotos,
            onChanged: _busy ? null : (v) => setState(() => _removePhotos = !v),
          ),
        Text(
          _photos.isNotEmpty
              ? 'Les nouvelles photos remplaceront toutes les précédentes.'
              : _removePhotos
              ? 'Les photos précédentes seront retirées à l’envoi.'
              : 'Ajouter des photos remplacera la sélection précédente.',
        ),
        gap,
      ],
      _Photos(
        files: _photos,
        loading: _task == _Task.photo,
        enabled: !_busy,
        add: _choose,
        notice: _photoNotice,
        move: (from, to) => setState(() => _selection.move(from, to)),
        remove: (index) => setState(() {
          _photos.removeAt(index);
          _photoNotice = null;
        }),
      ),
      gap,
      ExpansionTile(
        title: const Text('Prier sur place'),
        subtitle: const Text('Renseignements facultatifs'),
        children: [
          _PrayerFields(_prayer, () => setState(() {}), enabled: !_busy),
        ],
      ),
      const _Section('Signature publique'),
      if (_credit == null && !_signatureFailed)
        const Text(
          'Pour signer avec votre nom ou un pseudonyme, choisissez une signature dans Mon compte avant de proposer une mosquée.',
        ),
      if (_signatureFailed)
        TextButton.icon(
          onPressed: _busy
              ? null
              : () {
                  final token = mobileSession.token;
                  if (token != null) {
                    setState(() => _signatureFailed = false);
                    unawaited(_loadSignature(token));
                  }
                },
          icon: const Icon(Icons.refresh),
          label: const Text('Signature indisponible. Réessayer'),
        ),
      if (_credit != null)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Signer avec « $_credit »'),
          value: _sign,
          onChanged: _busy ? null : (v) => setState(() => _sign = v),
        ),
      Text(
        _sign
            ? 'Votre signature apparaîtra après publication.'
            : 'Proposition anonyme. La fiche sera vérifiée avant publication.',
        style: const TextStyle(color: pine, height: 1.4),
      ),
    ],
  );
}
