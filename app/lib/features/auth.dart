import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/widgets.dart';
import 'home.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  final form = GlobalKey<FormState>(), name = TextEditingController(), phone = TextEditingController(), pass = TextEditingController();
  bool signup = false;

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final creds = {'phone': phone.text.trim(), 'password': pass.text};
    if (signup) await Api.call('POST', '/auth/register', body: {...creds, 'full_name': name.text.trim()});
    Api.save(await Api.call('POST', '/auth/login', body: creds));
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) => Screen('محفظتي', [
        const Icon(Icons.account_balance_wallet_rounded, size: 72, color: brand),
        Text(signup ? 'إنشاء حساب جديد' : 'أهلاً بعودتك', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        Form(
          key: form,
          child: Column(spacing: 14, children: [
            if (signup) TextFormField(controller: name, decoration: const InputDecoration(labelText: 'الاسم'), validator: (v) => v!.trim().length < 2 ? 'اكتب اسمك' : null),
            TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الموبايل'), validator: (v) => RegExp(r'^01\d{9}$').hasMatch(v!.trim()) ? null : '11 رقماً تبدأ بـ 01'),
            TextFormField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور'), validator: (v) => v!.length < 8 ? '8 أحرف على الأقل' : null),
          ]),
        ),
        BusyButton(signup ? 'إنشاء الحساب' : 'دخول', submit),
        TextButton(onPressed: () => setState(() => signup = !signup), child: Text(signup ? 'لديك حساب؟ سجل الدخول' : 'إنشاء حساب')),
      ]);
}
