part of 'main.dart';

enum _Task { gps, photo, send }

class ContributionPage extends StatefulWidget {
  const ContributionPage({super.key});
  @override
  State<ContributionPage> createState() => _ContributionPageState();
}

class _ContributionPageState extends State<ContributionPage> {
  final _name = TextEditingController(), _address = TextEditingController();
  final _client = http.Client();
  final _owner = mobileSession.userId;
  Signature _signature = Signature.anonymous;
  String? _credit;
  bool _sign = false;
  bool _signatureFailed = false;
  @override
  void initState() {
    super.initState();
    final token = mobileSession.token;
    if (token != null) unawaited(_loadSignature(token));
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

  final _map = MapController();
  final _form = GlobalKey<FormState>();
  final _photos = <XFile>[];
  LatLng? _point;
  int? _accuracy;
  _Task? _task;
  String? _error;
  Future<bool> Function()? _settings;
  bool get _busy => _task != null;
  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _client.close();
    _map.dispose();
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
      await work();
    } on SessionExpired {
      if (mounted) _error = await _recover(context, token, _owner);
    } on FormFailure catch (e) {
      _error = e.message;
    } on TimeoutException {
      _error = task == _Task.gps
          ? 'Aucun signal GPS. Réessayez dehors ou touchez la carte.'
          : 'Envoi non confirmé. Vérifiez votre connexion avant de réessayer.';
    } on PlatformException catch (e) {
      if (e.code.contains('denied') || e.code.contains('restricted')) {
        _settings = Geolocator.openAppSettings;
        _error = 'Accès refusé. Vérifiez les autorisations de SajdaWay.';
      } else {
        _error = task == _Task.gps
            ? 'Position indisponible. Placez le repère sur la carte.'
            : 'Source indisponible. Essayez une autre photo.';
      }
    } on Exception {
      _error = switch (task) {
        _Task.gps =>
          'Position indisponible. Touchez la carte pour placer le repère.',
        _Task.photo => 'Impossible de lire la photo. Essayez une autre image.',
        _Task.send => 'Envoi non confirmé. Vérifiez votre connexion.',
      };
    } finally {
      if (mounted) setState(() => _task = null);
    }
  }

  Future<void> _locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _settings = Geolocator.openLocationSettings;
      throw const FormFailure(
        'Localisation désactivée. Activez-la ou touchez la carte.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && mounted) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      _settings = Geolocator.openAppSettings;
      throw const FormFailure(
        'Position refusée. Autorisez la localisation pendant l’utilisation ou touchez la carte.',
      );
    }
    if (!mounted) return;
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (!mounted) return;
    _point = LatLng(position.latitude, position.longitude);
    _accuracy = position.accuracy.round();
    _map.move(_point!, 17);
  }

  Future<void> _choose() async {
    FocusScope.of(context).unfocus();
    final source = await _photoSource(context);
    if (!mounted || source == null) return;
    await _run(_Task.photo, () async {
      final photo = await _pickPhoto(source);
      if (photo != null && mounted) _photos.add(photo);
    });
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) {
      throw const FormFailure('Vérifiez les informations de la mosquée.');
    }
    final point = _point;
    if (point == null) {
      throw const FormFailure(
        'Choisissez l’emplacement de la mosquée sur la carte.',
      );
    }
    final token = mobileSession.token;
    if (token == null) throw SessionExpired();
    await MosqueApi(client: _client)
        .submitContribution(
          token: token,
          name: _name.text.trim(),
          address: _address.text.trim(),
          latitude: point.latitude,
          longitude: point.longitude,
          photos: _photos,
          signature: _sign ? _signature : Signature.anonymous,
        )
        .timeout(const Duration(seconds: 45));
    if (mounted) {
      _finish(
        context,
        'Proposition reçue. Elle sera vérifiée avant publication.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => _Editor(
    title: 'Proposer une mosquée',
    busy: _task == _Task.send,
    error: _error,
    action: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_settings != null)
          TextButton(
            onPressed: _settings,
            child: const Text('Ouvrir les réglages'),
          ),
        SendAction(
          'Soumettre à la modération',
          _task == _Task.send,
          _busy ? null : () => _run(_Task.send, _send),
        ),
      ],
    ),
    children: [
      const Text(
        'COTONOU  •  BÉNIN',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: pine,
          fontSize: 11,
          letterSpacing: 1.5,
        ),
      ),
      const _Section('Où se trouve l’entrée ?'),
      _locationMap(),
      const SizedBox(height: 9),
      Semantics(
        liveRegion: true,
        child: Text(
          _point == null
              ? 'Sur place ? Utilisez le GPS ou touchez la carte pour indiquer l’entrée.'
              : _accuracy == null
              ? 'Repère placé à la main. Touchez la carte pour le déplacer.'
              : 'Précision GPS ± $_accuracy m. Ajustez le repère si nécessaire.',
          style: const TextStyle(color: Color(0xff456158), height: 1.4),
        ),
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
          ],
        ),
      ),
      const _Section('Photos', optional: true),
      _Photos(
        files: _photos,
        loading: _task == _Task.photo,
        enabled: !_busy,
        add: _choose,
        remove: (index) => setState(() => _photos.removeAt(index)),
      ),
      gap,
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

  Widget _locationMap() => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: SizedBox(
      height: 220,
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: const LatLng(6.3703, 2.3912),
                initialZoom: 14,
                onTap: (_, point) {
                  if (_busy) return;
                  setState(() {
                    _point = point;
                    _accuracy = null;
                    _error = null;
                    _settings = null;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sajdaway.app',
                ),
                if (_point case final point?)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 44,
                        height: 44,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_on,
                          size: 44,
                          color: pine,
                          shadows: [Shadow(color: Colors.white, blurRadius: 5)],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Positioned(
            left: 10,
            top: 10,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: Colors.white,
                foregroundColor: pine,
                disabledBackgroundColor: Colors.white,
                disabledForegroundColor: pine,
                elevation: 2,
              ),
              onPressed: _busy ? null : () => _run(_Task.gps, _locate),
              icon: _task == _Task.gps
                  ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location, size: 18),
              label: Text(_task == _Task.gps ? 'Localisation…' : 'Ma position'),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: Material(
              color: Colors.white,
              child: InkWell(
                onTap: () =>
                    launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
                child: const Padding(
                  padding: EdgeInsets.all(5),
                  child: Text(
                    '© OpenStreetMap',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
