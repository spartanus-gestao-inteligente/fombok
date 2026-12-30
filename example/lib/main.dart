import 'package:material_ui/material_ui.dart';
import 'package:fombok/fombok.dart';

import 'fombok_generated/fombok_registry.dart';

import 'package:fombok/ui.dart';

import 'models/order_model.dart';

void main() => runApp(const FombokExampleApp());

class FombokExampleApp extends StatelessWidget {
  const FombokExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fombok example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4E1020)),
        useMaterial3: true,
      ),
      home: const ExampleHomePage(),
    );
  }
}

class ExampleHomePage extends StatefulWidget {
  const ExampleHomePage({super.key});

  @override
  State<ExampleHomePage> createState() => _ExampleHomePageState();
}

class _ExampleHomePageState extends State<ExampleHomePage> {
  late final Order _order;
  late final UserApiFombokClient _client;
  late final FombokFieldDescriptor _phoneDescriptor;

  @override
  void initState() {
    super.initState();
    _order = OrderMapper.fromMap(<String, dynamic>{
      'id': 'o-1',
      'status': 'pending_payment',
      'standing': 'Active',
      'cpf': '52998224725',
      'total': '199.90',
      'createdAt': '2026-12-29',
      'contactEmail': 'ada@example.com',
      'phone': '(415) 555-2671',
      'postalCode': '94107',
    });
    _client = UserApiFombokClient(baseUrl: 'https://example.invalid');
    _phoneDescriptor = modelsOrderModelFombokFieldDescriptors['Order.phone']!;
  }

  @override
  Widget build(BuildContext context) {
    final status = _order.status.when(
      pendingPayment: () => 'pending payment',
      paid: () => 'paid',
      failed: () => 'failed',
      fombokUnknown: (raw) => 'unknown: ${raw ?? ''}',
    );
    final decoded = UserMapper.fromMap(<String, dynamic>{
      'id': 'u-1',
      'name': 'Ada',
      'emailAddress': 'ada@example.com',
      'active': true,
    });
    return Scaffold(
      appBar: AppBar(title: const Text('Fombok example')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Order ${_order.id}')
                .padding(8)
                .backgroundColor(const Color(0xFFF7F2E8)),
            Text('Status: $status'),
            Text(
              'Total: ${_order.total?.toWireString() ?? ''} '
              '(${_order.total?.currency ?? ''})',
            ),
            Text('Date: ${_order.createdAt?.toIso8601String() ?? ''}'),
            Text('User ${decoded.name}: ${decoded.email ?? ''}'),
            Text('Client: ${_client.runtimeType}'),
            const SizedBox(height: 16),
            FombokTextField(
              descriptor: _phoneDescriptor,
              labelText: 'US phone',
              initialValue: _order.phone,
            ),
            const SizedBox(height: 12),
            Text(
              'CPF valid: ${FombokCpf.isValid(_order.cpf ?? '')}, '
              'CEP: ${FombokPostalCodeValue.format('01310100', FombokLocale.ptBr)}',
            ),
          ],
        ),
      ),
    );
  }
}
