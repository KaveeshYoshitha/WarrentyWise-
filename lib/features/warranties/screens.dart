import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/common.dart';
import '../../app/theme.dart';
import 'record.dart';
import 'store.dart';
import 'form.dart';
import '../photos/photos.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(['Dashboard', 'My Warranties', 'Settings'][tab]),
    ),
    body: SafeArea(
      bottom: false,
      child: IndexedStack(
        index: tab,
        children: const [Dashboard(), Records(), Settings()],
      ),
    ),
    floatingActionButton: tab == 2
        ? null
        : FloatingActionButton(
            tooltip: 'Add warranty',
            onPressed: () => push(context, const Editor()),
            child: const Icon(Icons.add),
          ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Card(
        elevation: 4,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Warranties',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    ),
  );
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    final items = store.items;
    final upcoming = items
        .where((item) => store.status(item) != Coverage.expired)
        .take(3);
    final counts = Coverage.values
        .map((state) => items.where((w) => store.status(w) == state).length)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      children: [
        Card(
          color: primary,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => push(context, const Records(page: true)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total warranties',
                          style: TextStyle(color: mint, fontSize: 16),
                        ),
                        Text(
                          '${items.length}',
                          style: const TextStyle(
                            fontSize: 46,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${counts[0] + counts[1]} protected today',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    radius: 42,
                    backgroundColor: Color(0xff20788a),
                    child: Icon(
                      Icons.verified_user_outlined,
                      color: mint,
                      size: 38,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final state in Coverage.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: state == Coverage.expired ? 0 : 8,
                    ),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => push(
                          context,
                          state == Coverage.active
                              ? const Records(
                                  page: true,
                                  initial: Coverage.active,
                                )
                              : Expiries(focus: state),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                symbols[state.index],
                                color: colors[state.index],
                              ),
                              Text(
                                '${counts[state.index]}',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: colors[state.index],
                                ),
                              ),
                              Text(
                                labels[state.index],
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.add_box_outlined, size: 44, color: primary),
                  const SizedBox(height: 12),
                  Text(
                    'No warranties yet',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => push(context, const Editor()),
                    child: const Text('Add first warranty'),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Upcoming expirations',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => push(context, const Expiries()),
                child: const Text('Expiry list'),
              ),
            ],
          ),
          if (upcoming.isEmpty) const Text('No upcoming expirations.'),
          for (final item in upcoming) entry(context, item),
        ],
      ],
    );
  }
}

Widget entry(BuildContext context, Warranty item) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: WarrantyTile(item, () => push(context, Details(item.id!))),
);

class Records extends StatefulWidget {
  const Records({super.key, this.initial, this.category, this.page = false});
  final Coverage? initial;
  final String? category;
  final bool page;
  @override
  State<Records> createState() => _RecordsState();
}

class _RecordsState extends State<Records> {
  late Coverage? state = widget.initial;
  late String? category = widget.category;
  final search = TextEditingController();
  int sort = 0;
  static const orders = [
    'Expiry date',
    'Purchase date',
    'Product name',
    'Price',
  ];
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> filters() async {
    Coverage? status = state;
    String? group = category;
    int order = sort;
    final choice = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Filter & sort',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Coverage>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  hint: const Text('All statuses'),
                  items: [
                    const DropdownMenuItem(child: Text('All statuses')),
                    for (final s in Coverage.values)
                      DropdownMenuItem(value: s, child: Text(labels[s.index])),
                  ],
                  onChanged: (v) => update(() => status = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Category'),
                  hint: const Text('All categories'),
                  items: [
                    const DropdownMenuItem(child: Text('All categories')),
                    for (final c in categories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => update(() => group = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: order,
                  decoration: const InputDecoration(labelText: 'Sort by'),
                  items: [
                    for (final i in orders.indexed)
                      DropdownMenuItem(value: i.$1, child: Text(i.$2)),
                  ],
                  onChanged: (v) => update(() => order = v!),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.pop(sheet, true),
                  child: const Text('Apply'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(sheet, false),
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && choice != null) {
      setState(() {
        state = choice ? status : null;
        category = choice ? group : null;
        sort = choice ? order : 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    final results = store.items
        .where(
          (w) =>
              w.name.toLowerCase().contains(search.text.trim().toLowerCase()) &&
              (state == null || store.status(w) == state) &&
              (category == null || w.category == category),
        )
        .toList();
    results.sort(
      (a, b) => switch (sort) {
        1 => b.purchase.compareTo(a.purchase),
        2 => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        3 => a.price.compareTo(b.price),
        _ => a.expiry.compareTo(b.expiry),
      },
    );
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      children: [
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search products',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Filter and sort',
              icon: const Icon(Icons.tune),
              onPressed: filters,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            if (!widget.page) ...[
              ActionChip(
                avatar: const Icon(Icons.category_outlined),
                label: const Text('Categories'),
                onPressed: () => push(context, const Categories()),
              ),
              ActionChip(
                avatar: const Icon(Icons.receipt_long_outlined),
                label: const Text('Receipts'),
                onPressed: () => push(context, const Receipts()),
              ),
            ],
            if (state != null)
              InputChip(
                label: Text(labels[state!.index]),
                onDeleted: () => setState(() => state = null),
              ),
            if (category != null)
              InputChip(
                label: Text(category!),
                onDeleted: () => setState(() => category = null),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text('${results.length} results · ${orders[sort]}'),
        ),
        if (results.isEmpty)
          const Center(child: Text('No matching warranties.')),
        for (final item in results) entry(context, item),
      ],
    );
    return widget.page
        ? Scaffold(
            appBar: AppBar(title: const Text('My Warranties')),
            body: SafeArea(child: list),
          )
        : list;
  }
}

class Categories extends StatelessWidget {
  const Categories({super.key});
  @override
  Widget build(BuildContext context) {
    final items = context.watch<WarrantyStore>().items;
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final group in categories)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(group),
                  subtitle: Text(
                    '${items.where((w) => w.category == group).length} products',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      push(context, Records(page: true, category: group)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class Expiries extends StatelessWidget {
  const Expiries({super.key, this.focus = Coverage.soon});
  final Coverage focus;
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Expiry List')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final state in [
              focus,
              focus == Coverage.soon ? Coverage.expired : Coverage.soon,
            ]) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  labels[state.index],
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (!store.items.any((w) => store.status(w) == state))
                const Text('No warranties in this group.'),
              for (final item in store.items.where(
                (w) => store.status(w) == state,
              ))
                entry(context, item),
            ],
          ],
        ),
      ),
    );
  }
}

class Details extends StatelessWidget {
  const Details(this.id, {super.key});
  final int id;
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    final w = store.find(id);
    if (w == null) {
      return const Scaffold(body: Center(child: Text('Warranty removed')));
    }
    final state = store.status(w).index;
    final days = w.daysLeft(store.today);
    return Scaffold(
      appBar: AppBar(title: const Text('Warranty Details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: mint,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Preview(
                      w.photo == null ? null : store.file(w.photo!),
                      size: 132,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      w.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text('${w.brand} · ${w.category}'),
                    const SizedBox(height: 12),
                    Text(
                      '${labels[state]} · ${days < 0
                          ? '${-days} days ago'
                          : days == 0
                          ? 'Today'
                          : '$days days remaining'}',
                      style: TextStyle(
                        color: colors[state],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  for (final pair in [
                    ('Purchased', Warranty.date(w.purchase)),
                    ('Expires', Warranty.date(w.expiry)),
                    ('Shop', w.shop),
                    ('Price', w.amount),
                    if (w.serial.isNotEmpty) ('Serial number', w.serial),
                    if (w.notes.isNotEmpty) ('Notes', w.notes),
                  ])
                    ListTile(title: Text(pair.$1), subtitle: Text(pair.$2)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (w.receipt != null)
              Card(
                child: ListTile(
                  leading: Preview(store.file(w.receipt!)),
                  title: const Text('View receipt'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => push(context, Viewer(id)),
                ),
              ),
            TextButton.icon(
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Manage photos'),
              onPressed: () => push(context, Photos(w)),
            ),
            FilledButton(
              onPressed: () => push(context, Editor(existing: w)),
              child: const Text('Edit warranty'),
            ),
            TextButton(
              onPressed: () async {
                if (!await confirm(
                      context,
                      'Delete warranty?',
                      'This removes the warranty and its saved photos from this device.',
                      'Delete',
                    ) ||
                    !context.mounted) {
                  return;
                }
                try {
                  await store.remove(w);
                  if (context.mounted) Navigator.pop(context);
                } catch (_) {
                  if (context.mounted) {
                    message(context, 'Could not delete this warranty.');
                  }
                }
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Color(0xffbe123c)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.watch<WarrantyStore>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Card(
          child: ListTile(
            leading: Icon(Icons.payments_outlined),
            title: Text('Default currency'),
            subtitle: Text('LKR'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Expiring soon threshold'),
            subtitle: Text('${store.threshold} days'),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final value = await showDialog<int>(
                context: context,
                builder: (_) => Threshold(store.threshold),
              );
              if (value == null || !context.mounted) return;
              try {
                await store.setPreference('threshold', value);
              } catch (_) {
                if (context.mounted) {
                  message(context, 'Could not save the threshold.');
                }
              }
            },
          ),
        ),
        const SizedBox(height: 16),
        for (final topic in ['Help', 'About'])
          Card(
            margin: EdgeInsets.only(top: topic == 'About' ? 12 : 0),
            child: ListTile(
              title: Text(topic),
              leading: Icon(
                topic == 'Help' ? Icons.help_outline : Icons.info_outline,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => push(
                context,
                Scaffold(
                  appBar: AppBar(title: Text(topic)),
                  body: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        if (topic == 'Help') ...[
                          const ListTile(
                            title: Text('Add a warranty'),
                            subtitle: Text(
                              'Tap +, enter the product, then add purchase details and a receipt. Tap Save warranty.',
                            ),
                          ),
                          ListTile(
                            title: const Text('Expiry alerts'),
                            subtitle: Text(
                              'Today through the next ${store.threshold} days is Expiring soon. Later dates are Active. Past dates are Expired.',
                            ),
                          ),
                          const ListTile(
                            title: Text('Find a receipt'),
                            subtitle: Text(
                              'Open Warranties, then Receipts. Tap an image to zoom or replace it.',
                            ),
                          ),
                        ] else ...[
                          const Icon(
                            Icons.verified_user_rounded,
                            color: primary,
                            size: 64,
                          ),
                          const ListTile(
                            title: Text('WarrentyWise'),
                            subtitle: Text(
                              'Version 1.0.2 · COM640 Advanced Mobile Development',
                            ),
                          ),
                          const Text(
                            'Records and photos stay on this device. Uninstalling the app deletes its local data.',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class Threshold extends StatelessWidget {
  const Threshold(this.days, {super.key});
  final int days;
  @override
  Widget build(BuildContext context) {
    final form = GlobalKey<FormState>();
    int? value;
    return AlertDialog(
      scrollable: true,
      title: const Text('Warning period'),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Days'),
            const SizedBox(height: 8),
            Semantics(
              label: 'Days',
              child: TextFormField(
                initialValue: '$days',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(),
                validator: (text) {
                  value = int.tryParse(text!.trim());
                  return value == null || value! < 1 || value! > 3650
                      ? 'Enter 1–3650 days'
                      : null;
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(context, value);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
