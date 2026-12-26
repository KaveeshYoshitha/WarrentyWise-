import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app/common.dart';
import '../warranties/record.dart';
import '../warranties/store.dart';
import '../warranties/screens.dart';

Future<String?> pick(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(sheet, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(sheet, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;
  try {
    return (await ImagePicker().pickImage(
      source: source,
      maxWidth: 2400,
      imageQuality: 92,
    ))?.path;
  } catch (_) {
    if (context.mounted) {
      message(context, 'Could not open the image. Check access and try again.');
    }
    return null;
  }
}

class Receipts extends StatelessWidget {
  const Receipts({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    String query = '';
    return Scaffold(
      appBar: AppBar(title: const Text('Receipts')),
      body: SafeArea(
        child: StatefulBuilder(
          builder: (context, update) {
            final results = store.items.where(
              (w) =>
                  w.receipt != null &&
                  '${w.name} ${w.shop}'.toLowerCase().contains(query),
            );
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search product or shop',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (text) =>
                      update(() => query = text.trim().toLowerCase()),
                ),
                const SizedBox(height: 16),
                if (results.isEmpty) const Text('No matching receipts.'),
                for (final w in results)
                  Card(
                    child: ListTile(
                      leading: Preview(store.file(w.receipt!)),
                      title: Text(w.name),
                      subtitle: Text(w.shop),
                      onTap: () => push(context, Viewer(w.id!)),
                      trailing: IconButton(
                        tooltip: 'Warranty details',
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => push(context, Details(w.id!)),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class Viewer extends StatefulWidget {
  const Viewer(this.id, {super.key});
  final int id;
  @override
  State<Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<Viewer> {
  bool busy = false;
  Future<void> change(Warranty w, bool remove) async {
    final store = context.read<WarrantyStore>();
    setState(() => busy = true);
    try {
      final path = remove ? null : await pick(context);
      if (!mounted || (!remove && path == null)) return;
      if (remove &&
          !await confirm(
            context,
            'Remove receipt?',
            'Your warranty and product photo will be kept.',
            'Remove',
          )) {
        return;
      }
      if (!mounted) return;
      await store.save(withPhotos(w, w.photo, null), receipt: path);
      if (mounted && remove) Navigator.pop(context);
    } catch (_) {
      if (mounted) message(context, 'Could not update the receipt.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    final w = store.find(widget.id);
    if (w == null || w.receipt == null) {
      return const Scaffold(body: Center(child: Text('Receipt removed')));
    }
    return Scaffold(
      backgroundColor: const Color(0xff071a1d),
      appBar: AppBar(title: const Text('Receipt')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: InteractiveViewer(
                  key: ValueKey(w.receipt),
                  maxScale: 6,
                  child: Image.file(
                    store.file(w.receipt!),
                    errorBuilder: (_, _, _) => const Text(
                      'Image unavailable',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            const Text(
              'Pinch to zoom · Drag to pan',
              style: TextStyle(color: Colors.white),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: busy ? null : () => change(w, false),
                  child: const Text(
                    'Replace',
                    style: TextStyle(color: Color(0xffccfbf1)),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => change(w, true),
                  child: const Text(
                    'Remove',
                    style: TextStyle(color: Color(0xfffda4af)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Warranty withPhotos(Warranty w, String? product, String? receipt) => Warranty(
  id: w.id,
  name: w.name,
  brand: w.brand,
  category: w.category,
  price: w.price,
  shop: w.shop,
  purchase: w.purchase,
  expiry: w.expiry,
  serial: w.serial,
  notes: w.notes,
  photo: product,
  receipt: receipt,
);

class Photos extends StatefulWidget {
  const Photos(this.item, {super.key});
  final Warranty item;
  @override
  State<Photos> createState() => _PhotosState();
}

class _PhotosState extends State<Photos> {
  late final originals = [widget.item.photo, widget.item.receipt];
  final files = <String?>[null, null];
  bool busy = false;
  Future<void> save() async {
    setState(() => busy = true);
    try {
      await context.read<WarrantyStore>().save(
        withPhotos(widget.item, originals[0], originals[1]),
        photo: files[0],
        receipt: files[1],
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        message(context, 'Could not save your photos. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<WarrantyStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Photos')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (int i = 0; i < 2; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          i == 0 ? 'Product photo' : 'Receipt',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        Preview(
                          files[i] != null
                              ? File(files[i]!)
                              : originals[i] == null
                              ? null
                              : store.file(originals[i]!),
                          size: 156,
                        ),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () async {
                                      final image = await pick(context);
                                      if (mounted && image != null) {
                                        setState(() => files[i] = image);
                                      }
                                    },
                              child: Text(
                                files[i] == null && originals[i] == null
                                    ? 'Add photo'
                                    : 'Replace',
                              ),
                            ),
                            if (files[i] != null || originals[i] != null)
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                        files[i] = null;
                                        originals[i] = null;
                                      }),
                                child: const Text('Remove'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            FilledButton(
              onPressed: busy ? null : save,
              child: const Text('Save changes'),
            ),
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
