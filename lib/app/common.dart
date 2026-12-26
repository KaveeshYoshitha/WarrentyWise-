import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../features/warranties/record.dart';
import '../features/warranties/store.dart';

const categories = [
  'Electronics',
  'Home appliance',
  'Furniture',
  'Vehicle',
  'Other',
];
const labels = ['Active', 'Expiring soon', 'Expired'];
const colors = [Color(0xff14753a), Color(0xff9a5400), Color(0xffbe123c)];
const symbols = [
  Icons.verified_outlined,
  Icons.schedule,
  Icons.event_busy_outlined,
];

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String detail,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(
              action,
              style: TextStyle(color: Theme.of(dialog).colorScheme.error),
            ),
          ),
        ],
      ),
    ) ??
    false;

class Preview extends StatelessWidget {
  const Preview(
    this.file, {
    super.key,
    this.size = 58,
    this.icon = Icons.inventory_2_outlined,
  });
  final File? file;
  final double size;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox.square(
      dimension: size,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: file == null
            ? Icon(icon, color: Theme.of(context).colorScheme.primary)
            : Image.file(
                file!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined),
              ),
      ),
    ),
  );
}

class WarrantyTile extends StatelessWidget {
  const WarrantyTile(this.item, this.open, {super.key});
  final Warranty item;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    final index = store.status(item).index;
    final days = item.daysLeft(store.today);
    return Card(
      child: ListTile(
        onTap: open,
        contentPadding: const EdgeInsets.all(12),
        leading: Preview(item.photo == null ? null : store.file(item.photo!)),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${item.brand} · ${Warranty.date(item.expiry)}'),
            Text(
              '${labels[index]} · ${days < 0
                  ? '${-days} days ago'
                  : days == 0
                  ? 'Today'
                  : '$days days'}',
              style: TextStyle(
                color: colors[index],
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
