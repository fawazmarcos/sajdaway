import 'package:flutter/material.dart';

const pine = Color(0xff064f45);
const gap = SizedBox(height: 16);

class SectionBar extends StatelessWidget implements PreferredSizeWidget {
  const SectionBar(this.label, {super.key, this.actions, this.locked = false});
  final String label;
  final List<Widget>? actions;
  final bool locked;
  @override
  Size get preferredSize => const Size.fromHeight(60);
  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    surfaceTintColor: Colors.transparent,
    foregroundColor: pine,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleSpacing: 6,
    toolbarHeight: 60,
    leading: Padding(
      padding: const EdgeInsets.all(6),
      child: IconButton.filledTonal(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xffe5efe8),
          foregroundColor: pine,
        ),
        icon: const BackButtonIcon(),
        onPressed: locked ? null : () => Navigator.maybePop(context),
      ),
    ),
    title: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: 'Georgia',
        fontWeight: FontWeight.bold,
        color: pine,
        fontSize: 21,
      ),
    ),
    actions: actions,
  );
}

class Journey extends StatelessWidget {
  const Journey({
    super.key,
    required this.title,
    required this.category,
    required this.intro,
    required this.fields,
    this.sending = false,
  });
  final String title, category, intro;
  final List<Widget> fields;
  final bool sending;
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !sending,
    child: Scaffold(
      appBar: SectionBar(category, locked: sending),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    alignment: Alignment.centerLeft,
                    constraints: const BoxConstraints(minHeight: 154),
                    decoration: BoxDecoration(
                      color: pine,
                      borderRadius: BorderRadius.circular(24),
                      image: const DecorationImage(
                        image: AssetImage('assets/places/cotonou.webp'),
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Georgia',
                            fontSize: 26,
                            height: 1.08,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(color: Colors.black87, blurRadius: 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      intro,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        letterSpacing: 0,
                        color: Color(0xff405d54),
                      ),
                    ),
                  ),
                  ...fields,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class SendAction extends StatelessWidget {
  const SendAction(this.label, this.busy, this.action, {super.key});
  final String label;
  final bool busy;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: busy ? null : action,
    style: FilledButton.styleFrom(
      disabledBackgroundColor: busy ? pine : null,
      disabledForegroundColor: busy ? Colors.white : null,
    ),
    icon: busy
        ? const SizedBox.square(
            dimension: 19,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
              semanticsLabel: 'Traitement en cours',
            ),
          )
        : const Icon(Icons.arrow_forward_rounded, size: 20),
    label: Text(label, textAlign: TextAlign.center),
  );
}

class FormNotice extends StatelessWidget {
  const FormNotice(this.message, {super.key});
  final String? message;
  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 180),
    child: message == null
        ? const SizedBox.shrink()
        : Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                message!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
  );
}
