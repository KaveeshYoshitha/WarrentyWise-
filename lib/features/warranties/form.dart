import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/common.dart';
import '../photos/photos.dart';
import 'record.dart';
import 'screens.dart';
import 'store.dart';

class Editor extends StatefulWidget {
  const Editor({super.key, this.existing});
  final Warranty? existing;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  final form = GlobalKey<FormState>();
  late final old = widget.existing;
  late final fields = {
    'Product name': TextEditingController(text: old?.name),
    'Brand': TextEditingController(text: old?.brand),
    'Serial number': TextEditingController(text: old?.serial),
    'Notes': TextEditingController(text: old?.notes),
    'Shop': TextEditingController(text: old?.shop),
    'Price (LKR)': TextEditingController(
      text: old == null ? '' : (old!.price / 100).toStringAsFixed(2),
    ),
  };
  late String? category = old?.category;
  late DateTime? purchase = old?.purchase;
  late DateTime? expiry = old?.expiry;
  String? photo, receipt;
  final receiptPreview = ValueNotifier<String?>(null);
  bool busy = false;
  String value(String key) => fields[key]!.text.trim();

  @override
  void dispose() {
    receiptPreview.dispose();
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Widget input(String key, {bool optional = false, bool price = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          controller: fields[key],
          maxLength: key == 'Notes' ? 500 : 100,
          maxLines: key == 'Notes' ? 3 : 1,
          keyboardType: price
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          decoration: InputDecoration(
            labelText: optional ? '$key (optional)' : key,
            counterText: '',
          ),
          validator: (text) {
            if (!optional && text!.trim().isEmpty) {
              return 'Enter ${key.toLowerCase()}';
            }
            if (price && Warranty.parsePrice(text!) == null) {
              return 'Enter a positive amount or zero, up to 2 decimals';
            }
            return null;
          },
        ),
      );

  Widget attachment(bool product) {
    final current = product ? photo : receipt;
    final saved = product ? old?.photo : old?.receipt;
    final file = current != null
        ? File(current)
        : saved == null
        ? null
        : context.read<WarrantyStore>().file(saved);
    return Card(
      child: ListTile(
        leading: Preview(
          file,
          icon: product
              ? Icons.add_a_photo_outlined
              : Icons.receipt_long_outlined,
        ),
        title: Text(product ? 'Product photo' : 'Receipt'),
        subtitle: Text(
          file == null ? 'Optional · Camera or gallery' : 'Tap to replace',
        ),
        onTap: busy
            ? null
            : () async {
                final image = await pick(context);
                if (mounted && image != null) {
                  setState(() {
                    if (product) {
                      photo = image;
                    } else {
                      receipt = image;
                      receiptPreview.value = image;
                    }
                  });
                }
              },
      ),
    );
  }

  Widget dateField(bool bought) => FormField<DateTime>(
    autovalidateMode: AutovalidateMode.onUserInteraction,
    initialValue: bought ? purchase : expiry,
    validator: (value) {
      if (value == null) return 'Select a date';
      if (!bought &&
          purchase != null &&
          Warranty.day(value).isBefore(Warranty.day(purchase!))) {
        return 'Expiry must be on or after purchase';
      }
      return null;
    },
    builder: (field) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () async {
          final today = DateTime.now();
          final chosen = await showDatePicker(
            context: context,
            initialDate:
                field.value ??
                (bought
                    ? today
                    : DateTime(today.year + 1, today.month, today.day)),
            firstDate: DateTime(1900),
            lastDate: bought ? today : DateTime(2200),
          );
          if (mounted && chosen != null) {
            field.didChange(chosen);
            setState(() {
              if (bought) {
                purchase = chosen;
              } else {
                expiry = chosen;
              }
            });
          }
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: bought ? 'Purchase date' : 'Expiry date',
            errorText: field.errorText,
            suffixIcon: const Icon(Icons.calendar_month_outlined),
          ),
          child: Text(
            field.value == null ? 'Select date' : Warranty.date(field.value!),
          ),
        ),
      ),
    ),
  );

  Future<void> save(BuildContext page) async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    final item = Warranty(
      id: old?.id,
      name: value('Product name'),
      brand: value('Brand'),
      category: category!,
      shop: value('Shop'),
      price: Warranty.parsePrice(value('Price (LKR)'))!,
      purchase: purchase!,
      expiry: expiry!,
      serial: value('Serial number'),
      notes: value('Notes'),
      photo: old?.photo,
      receipt: old?.receipt,
    );
    try {
      final id = await context.read<WarrantyStore>().save(
        item,
        photo: photo,
        receipt: receipt,
      );
      if (!mounted || !page.mounted) return;
      final navigator = Navigator.of(page);
      final messenger = ScaffoldMessenger.of(context);
      if (old == null) {
        final editorRoute = ModalRoute.of(context)!;
        navigator.pushReplacement(
          MaterialPageRoute(builder: (_) => Details(id)),
        );
        navigator.removeRoute(editorRoute);
      } else {
        navigator.pop();
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(old == null ? 'Warranty saved' : 'Changes saved'),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        message(context, 'Could not save. Check storage and try again.');
      }
    }
  }

  Widget purchaseFields(BuildContext page) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      input('Shop'),
      input('Price (LKR)', price: true),
      dateField(true),
      dateField(false),
      ValueListenableBuilder<String?>(
        valueListenable: receiptPreview,
        builder: (_, value, _) => attachment(false),
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: busy ? null : () => save(page),
        child: Text(old == null ? 'Save warranty' : 'Save changes'),
      ),
    ],
  );

  Widget purchasePage(BuildContext page) => Scaffold(
    appBar: AppBar(title: const Text('Purchase & Coverage')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Form(
            key: form,
            child: purchaseFields(page),
          ),
        ],
      ),
    ),
  );

  final productForm = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(old == null ? 'Add Warranty' : 'Edit Warranty')),
    body: SafeArea(
      child: Form(
        key: old == null ? productForm : form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            attachment(true),
            const SizedBox(height: 16),
            input('Product name'),
            input('Brand'),
            DropdownButtonFormField<String>(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              initialValue: category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final group in categories)
                  DropdownMenuItem(value: group, child: Text(group)),
              ],
              validator: (v) => v == null ? 'Choose a category' : null,
              onChanged: (v) => category = v,
            ),
            const SizedBox(height: 14),
            input('Serial number', optional: true),
            input('Notes', optional: true),
            if (old != null)
              purchaseFields(context)
            else
              FilledButton(
                onPressed: () {
                  if (productForm.currentState!.validate()) {
                    push(context, Builder(builder: purchasePage));
                  }
                },
                child: const Text('Continue'),
              ),
          ],
        ),
      ),
    ),
  );
}
