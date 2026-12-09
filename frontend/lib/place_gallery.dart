part of 'main.dart';

class _PlaceGallery extends StatefulWidget {
  const _PlaceGallery({
    required this.mosque,
    required this.photos,
    required this.api,
  });
  final Mosque mosque;
  final List<int> photos;
  final MosqueApi api;
  @override
  State<_PlaceGallery> createState() => _PlaceGalleryState();
}

class _PlaceGalleryState extends State<_PlaceGallery> {
  int _index = 0;
  final _loads = <int, Future<Uint8List>>{};
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _report(BuildContext route, Uint8List bytes, int index) {
    _openForm(
      route,
      mosque: widget.mosque,
      api: widget.api,
      photo: (
        id: widget.photos[index],
        number: index + 1,
        total: widget.photos.length,
        bytes: bytes,
      ),
    );
  }

  Future<void> _zoom(Uint8List bytes, int index) async {
    final report = await showDialog<bool>(
      context: context,
      useSafeArea: false,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              maxScale: 5,
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                semanticLabel: 'Photo ${index + 1}',
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: const Color(0xd016342e),
                    ),
                    icon: const Icon(Icons.flag_outlined),
                    label: const Text('Signaler cette photo'),
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: CloseButton(
                  color: Colors.white,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted && report == true) _report(context, bytes, index);
  }

  Widget _retry(int id) => Center(
    child: TextButton.icon(
      onPressed: () => setState(() {
        _loads.remove(id);
      }),
      icon: const Icon(Icons.refresh),
      label: const Text('Recharger la photo'),
    ),
  );

  Widget _page(BuildContext context, int index) {
    final id = widget.photos[index];
    return FutureBuilder<Uint8List>(
      future: _loads.putIfAbsent(
        id,
        () => widget.api.photo(widget.mosque.id, id),
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Chargement de la photo',
            ),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null) return _retry(id);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => _retry(id),
          frameBuilder: (context, child, frame, _) => frame == null
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Agrandir la photo ${index + 1}',
                      child: GestureDetector(
                        onTap: () => _zoom(bytes, index),
                        child: child,
                      ),
                    ),
                    Positioned(
                      bottom: 36,
                      left: 16,
                      child: IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xd016342e),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.square(48),
                        ),
                        tooltip: 'Signaler cette photo',
                        icon: const Icon(Icons.flag_outlined),
                        onPressed: () => _report(context, bytes, index),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photos.length;
    return ColoredBox(
      color: const Color(0xffedf3ec),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (count == 0)
            Hero(
              tag: 'place-${widget.mosque.id}',
              child: Image.asset(
                _art(widget.mosque),
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.45),
                excludeFromSemantics: true,
              ),
            )
          else
            PageView.builder(
              controller: _controller,
              itemCount: count,
              itemBuilder: _page,
              onPageChanged: (value) => setState(() => _index = value),
            ),
          Positioned(
            bottom: 36,
            right: 16,
            left: count == 0 ? 16 : 72,
            child: Align(
              alignment: Alignment.centerRight,
              child: Material(
                color: const Color(0xd016342e),
                borderRadius: BorderRadius.circular(24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (count > 1)
                      IconButton(
                        tooltip: 'Photo précédente',
                        color: Colors.white,
                        disabledColor: Colors.white38,
                        onPressed: _index == 0
                            ? null
                            : () => _controller.previousPage(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 7,
                          horizontal: 10,
                        ),
                        child: Text(
                          count == 0
                              ? 'Illustration'
                              : '${_index + 1} / $count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    if (count > 1)
                      IconButton(
                        tooltip: 'Photo suivante',
                        color: Colors.white,
                        disabledColor: Colors.white38,
                        onPressed: _index == count - 1
                            ? null
                            : () => _controller.nextPage(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_right),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
