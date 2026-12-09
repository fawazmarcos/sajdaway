part of 'main.dart';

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
  String get code => switch (this) {
    wrongLocation => 'wrong_location',
    incorrectInformation => 'incorrect_information',
    inappropriateContent => 'inappropriate_content',
    _ => name,
  };
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({required this.mosque, super.key});
  final Mosque mosque;
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _details = TextEditingController();
  final _client = http.Client();
  final _owner = mobileSession.userId;
  ReportReason? _reason;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _details.dispose();
    _client.close();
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
      builder: (_) => _ReasonSheet(selected: _reason),
    );
    if (!mounted || choice == null || choice == _reason) return;
    setState(() {
      _reason = choice;
      _error = null;
    });
  }

  Future<void> _send() async {
    if (_busy || _reason == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final token = mobileSession.token;
    try {
      if (token == null) throw SessionExpired();
      await MosqueApi(
        client: _client,
      ).report(token, widget.mosque.id, _reason!, _details.text.trim());
      if (!mounted) return;
      _finish(
        context,
        'Signalement reçu. Merci de nous aider à vérifier cette fiche.',
      );
    } on SessionExpired {
      if (mounted) _error = await _recover(context, token, _owner);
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
    return _Editor(
      title: 'Signaler une fiche',
      busy: _busy,
      error: _error,
      action: SendAction(
        'Envoyer le signalement',
        _busy,
        _reason == null ? null : _send,
      ),
      children: [
        Container(
          decoration: BoxDecoration(
            color: pine,
            borderRadius: BorderRadius.circular(21),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Image.asset(
                  _art(place),
                  width: 76,
                  height: 76,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FICHE CONCERNÉE',
                      style: TextStyle(
                        color: Color(0xffffda96),
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _placeTitle(place),
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Georgia',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
            enabled: !_busy,
            leading: Icon(_reason?.icon ?? Icons.flag_outlined, color: pine),
            title: Text(
              _reason?.label ?? 'Choisir un motif',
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
          enabled: !_busy,
          maxLength: 2000,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            hintText:
                _reason?.hint ?? 'Ajoutez un détail utile à la vérification.',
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

class _ReasonSheet extends StatelessWidget {
  const _ReasonSheet({required this.selected});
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
                for (final reason in ReportReason.values) ...[
                  if (reason.index != 0)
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
                      reason.label,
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
