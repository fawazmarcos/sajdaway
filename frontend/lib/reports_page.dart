part of 'main.dart';

class _ReportFailure extends FormFailure {
  const _ReportFailure(this.status, super.message);
  final int status;
}

enum ReportReason {
  closed(
    'Lieu fermé',
    Icons.lock_clock_outlined,
    'Depuis quand le lieu est-il fermé ?',
  ),
  duplicate(
    'Doublon',
    Icons.copy_rounded,
    'Quelle autre fiche correspond au même lieu ?',
  ),
  wrongLocation(
    'Position incorrecte',
    Icons.wrong_location_outlined,
    'Où se trouve la bonne entrée ?',
  ),
  incorrectInformation(
    'Information incorrecte',
    Icons.edit_note_rounded,
    'Quelle information faut-il corriger ?',
  ),
  inappropriateContent(
    'Contenu inapproprié',
    Icons.hide_image_outlined,
    'Quel contenu pose problème ?',
  ),
  other(
    'Autre motif',
    Icons.more_horiz_rounded,
    'Que souhaitez-vous nous indiquer ?',
  );

  const ReportReason(this.label, this.icon, this.hint);
  final String label, hint;
  final IconData icon;
  static const photoReasons = [
    inappropriateContent,
    incorrectInformation,
    duplicate,
    other,
  ];

  String title(bool photo) => !photo
      ? label
      : switch (this) {
          incorrectInformation => 'Mauvais lieu',
          duplicate => 'Photo en double',
          _ => label,
        };
  String prompt(bool photo) => !photo
      ? hint
      : switch (this) {
          incorrectInformation => 'Quel lieu cette photo montre-t-elle ?',
          duplicate => 'Quelle autre photo est identique ?',
          inappropriateContent =>
            'Que doit vérifier notre équipe sur cette photo ?',
          _ => hint,
        };

  String get code => switch (this) {
    wrongLocation => 'wrong_location',
    incorrectInformation => 'incorrect_information',
    inappropriateContent => 'inappropriate_content',
    _ => name,
  };
}

typedef ReportPhoto = ({int id, int number, int total, Uint8List bytes});

class ReportsPage extends StatefulWidget {
  const ReportsPage({required this.mosque, this.photo, this.api, super.key});
  final Mosque mosque;
  final ReportPhoto? photo;
  final MosqueApi? api;
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _details = TextEditingController();
  late final _api = widget.api ?? MosqueApi();
  final _owner = mobileSession.userId;
  ReportReason? _reason;
  bool _busy = false;
  bool _unavailable = false;
  final _pending = <ReportReason>{};
  bool get _canSend =>
      !_busy && !_unavailable && _reason != null && !_pending.contains(_reason);
  String? _error;
  @override
  void dispose() {
    _details.dispose();
    if (widget.api == null) _api._client.close();
    super.dispose();
  }

  Future<void> _chooseReason() async {
    FocusScope.of(context).unfocus();
    final choice = await showModalBottomSheet<ReportReason>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xfffcfaf5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) =>
          _ReasonSheet(selected: _reason, photo: widget.photo != null),
    );
    if (!mounted || choice == null || choice == _reason) return;
    setState(() {
      _reason = choice;
      _error = _pending.contains(choice)
          ? 'Ce problème est déjà en cours de vérification.'
          : null;
    });
  }

  Future<void> _send() async {
    if (!_canSend) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final token = mobileSession.token;
    try {
      if (token == null) throw SessionExpired();
      if (_owner == null || mobileSession.userId != _owner) {
        throw const FormFailure(
          'Compte modifié. Rouvrez le signalement depuis la fiche.',
        );
      }
      if (_details.text.trim().runes.length > 2000) {
        throw const FormFailure('Limitez vos précisions à 2 000 caractères.');
      }
      await _api.report(
        token,
        widget.mosque.id,
        _reason!,
        _details.text.trim(),
        photoId: widget.photo?.id,
      );
      if (!mounted) return;
      _finish(
        context,
        widget.photo == null
            ? 'Signalement reçu. Merci de nous aider à vérifier cette fiche.'
            : 'Photo signalée. Merci pour votre aide.',
      );
    } on SessionExpired {
      if (mounted) _error = await _recover(context, token, _owner);
    } on _ReportFailure catch (e) {
      if (e.status == 409) _pending.add(_reason!);
      if (e.status == 404) _unavailable = true;
      _error = e.message;
    } on Exception catch (e) {
      _error = e is FormFailure
          ? e.message
          : 'Envoi non confirmé. Vérifiez votre connexion.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.mosque;
    final photo = widget.photo;
    return _Editor(
      title: photo == null ? 'Signaler une fiche' : 'Signaler une photo',
      busy: _busy,
      error: _error,
      action: _unavailable
          ? FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            )
          : SendAction(
              'Envoyer le signalement',
              _busy,
              _canSend ? _send : null,
            ),
      children: [
        _ReportTarget(place: place, photo: photo),
        const _Section('Quel est le problème ?'),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: _reason == null ? const Color(0xffdedfd7) : pine,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            enabled: !_busy && !_unavailable,
            leading: Icon(_reason?.icon ?? Icons.flag_outlined, color: pine),
            title: Text(
              _reason?.title(photo != null) ?? 'Choisir un motif',
              style: TextStyle(
                color: _reason == null ? const Color(0xff526a63) : pine,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: pine,
            ),
            onTap: _chooseReason,
          ),
        ),
        const _Section('Précisions', optional: true),
        TextField(
          controller: _details,
          enabled: !_busy && !_unavailable,
          maxLength: 2000,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            hintText:
                _reason?.prompt(photo != null) ??
                'Ajoutez un détail utile à la vérification.',
          ),
        ),
        const Text(
          'Notre équipe examinera votre signalement avant toute modification.',
          style: TextStyle(color: Color(0xff506860)),
        ),
      ],
    );
  }
}

class _ReportTarget extends StatelessWidget {
  const _ReportTarget({required this.place, required this.photo});
  final Mosque place;
  final ReportPhoto? photo;

  @override
  Widget build(BuildContext context) {
    final target = photo;
    return Material(
      color: pine,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (target != null)
            ColoredBox(
              color: const Color(0xff123631),
              child: Image.memory(
                target.bytes,
                height: 176,
                fit: BoxFit.contain,
                semanticLabel: 'Photo à signaler',
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (target == null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      _art(place),
                      width: 66,
                      height: 72,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        target == null
                            ? 'FICHE CONCERNÉE'
                            : 'PHOTO ${target.number} SUR ${target.total}',
                        style: const TextStyle(
                          color: Color(0xffffda96),
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _placeTitle(place),
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Georgia',
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        place.address ?? place.city,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReasonSheet extends StatelessWidget {
  const _ReasonSheet({required this.selected, required this.photo});
  final bool photo;
  final ReportReason? selected;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 14),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Quel est le problème ?',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      color: pine,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: pine),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, reason)
                    in (photo ? ReportReason.photoReasons : ReportReason.values)
                        .indexed) ...[
                  if (index != 0)
                    const Divider(
                      height: 1,
                      indent: 66,
                      color: Color(0xffefeee8),
                    ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    selected: reason == selected,
                    selectedTileColor: const Color(0xffe4f0e9),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: reason == selected
                            ? pine
                            : const Color(0xffedf4ee),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        reason.icon,
                        color: reason == selected ? Colors.white : pine,
                        size: 21,
                      ),
                    ),
                    title: Text(
                      reason.title(photo),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: reason == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        letterSpacing: 0,
                        color: const Color(0xff163d36),
                      ),
                    ),
                    trailing: Icon(
                      reason == selected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: reason == selected
                          ? pine
                          : const Color(0xffb0c2bc),
                      size: 21,
                    ),
                    onTap: () => Navigator.pop(context, reason),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
