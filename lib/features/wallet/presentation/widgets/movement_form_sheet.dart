import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({super.key, this.movement});

  final Movement? movement;

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _category;
  late final TextEditingController _amount;
  late MovementType _type;
  late DateTime _date;

  bool get _isEditing => widget.movement != null;

  @override
  void initState() {
    super.initState();
    final movement = widget.movement;
    _title = TextEditingController(text: movement?.title ?? '');
    _category = TextEditingController(text: movement?.category ?? '');
    _amount = TextEditingController(
      text: movement == null ? '' : movement.amount.toStringAsFixed(2),
    );
    _type = movement?.type ?? MovementType.expense;
    _date = movement?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = double.parse(_amount.text.trim().replaceAll(',', '.'));
    final movement = Movement(
      id: widget.movement?.id ?? 'tx-${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      category: _category.text.trim(),
      amount: amount,
      type: _type,
      date: _date,
    );
    Navigator.of(context).pop(movement);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Editar movimiento' : 'Nueva transacción',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('movement_title'),
                controller: _title,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Escribe un título.';
                  if (text.length > 120) return 'Máximo 120 caracteres.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('movement_category'),
                controller: _category,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Escribe una categoría.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('movement_amount'),
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: 'S/ ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final amount = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );
                  if (amount == null || amount <= 0) {
                    return 'Ingresa un monto mayor que 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SegmentedButton<MovementType>(
                segments: const [
                  ButtonSegment(
                    value: MovementType.income,
                    label: Text('Ingreso'),
                    icon: Icon(Icons.south_west_rounded),
                  ),
                  ButtonSegment(
                    value: MovementType.expense,
                    label: Text('Egreso'),
                    icon: Icon(Icons.north_east_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() => _type = selection.first);
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                key: const Key('movement_date'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Fecha'),
                subtitle: Text(
                  '${_date.day.toString().padLeft(2, '0')}/'
                  '${_date.month.toString().padLeft(2, '0')}/'
                  '${_date.year}',
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('movement_save'),
                onPressed: _submit,
                icon: const Icon(Icons.save_rounded),
                label: Text(_isEditing ? 'Guardar cambios' : 'Registrar'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
