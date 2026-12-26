import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../core/api.dart';
import '../core/widgets.dart';

class AmountScreen extends StatefulWidget {
  final String type;
  final Map? to;
  const AmountScreen(this.type, {this.to, super.key});
  @override
  State<AmountScreen> createState() => _AmountState();
}

class _AmountState extends State<AmountScreen> {
  final input = TextEditingController();
  String key = const Uuid().v4();
  int? sentAmount;

  String get title => switch (widget.type) { 'deposit' => 'إيداع', 'withdraw' => 'سحب', _ => 'تحويل' };

  int? get piasters {
    final m = RegExp(r'^(\d{1,6})(?:\.(\d{1,2}))?$').firstMatch(input.text.trim());
    if (m == null) return null;
    final p = int.parse(m[1]!) * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
    return p > 0 && p <= 10000000 ? p : null;
  }

  Future<void> submit() async {
    final amount = piasters;
    if (amount == null) throw ApiError('VALIDATION');
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('تأكيد ال$title'),
        content: Text('${egp(amount)}${widget.to == null ? '' : '\nإلى ${widget.to!['full_name']}'}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد')),
        ],
      ),
    );
    if (yes != true) return;
    // Same amount retried keeps the same key; a new amount is a new request.
    if (sentAmount != null && sentAmount != amount) key = const Uuid().v4();
    sentAmount = amount;
    await Api.call('POST', widget.type == 'transfer' ? '/transfers' : '/wallet/${widget.type}',
        key: key, body: {'amount': amount, if (widget.to != null) 'recipient_id': widget.to!['id']});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم ال$title بنجاح: ${egp(amount)}')));
    Navigator.popUntil(context, (r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) => Screen(title, [
        if (widget.to != null) Card(child: ListTile(leading: const Icon(Icons.person), title: Text(widget.to!['full_name']))),
        TextField(controller: input, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 32), decoration: const InputDecoration(labelText: 'المبلغ (ج.م)')),
        BusyButton('متابعة', submit),
      ]);
}
