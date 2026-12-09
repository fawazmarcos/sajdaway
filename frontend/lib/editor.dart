part of 'main.dart';

void _finish(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Navigator.pop(context);
}

class _Editor extends StatelessWidget {
  const _Editor({
    required this.title,
    required this.children,
    required this.action,
    required this.busy,
    required this.error,
  });
  final String title;
  final List<Widget> children;
  final Widget action;
  final bool busy;
  final String? error;
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          centerTitle: true,
          foregroundColor: pine,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: keyboard
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [FormNotice(error), action],
                ),
              ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label, {this.optional = false});
  final String label;
  final bool optional;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 11),
    child: Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: pine,
          ),
        ),
        if (optional)
          const Text(
            'Facultatif',
            style: TextStyle(fontSize: 13, color: Color(0xff526a63)),
          ),
      ],
    ),
  );
}
