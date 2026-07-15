import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_service.dart';

class ProductFormScreen extends StatefulWidget {
  final ApiService apiService;
  final Product? product;

  const ProductFormScreen({super.key, required this.apiService, this.product});

  @override
  State<ProductFormScreen> createState() {
    return _ProductFormScreenState();
  }
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _skuController;
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _salePriceController;
  late final TextEditingController _stockController;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing {
    return widget.product != null;
  }

  @override
  void initState() {
    super.initState();

    final Product? product = widget.product;

    _skuController = TextEditingController(text: product?.sku ?? '');

    _nameController = TextEditingController(text: product?.name ?? '');

    _descriptionController = TextEditingController(
      text: product?.description ?? '',
    );

    _purchasePriceController = TextEditingController(
      text: product == null ? '' : product.purchasePrice.toStringAsFixed(2),
    );

    _salePriceController = TextEditingController(
      text: product == null ? '' : product.salePrice.toStringAsFixed(2),
    );

    _stockController = TextEditingController(
      text: product?.stock.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _skuController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _purchasePriceController.dispose();
    _salePriceController.dispose();
    _stockController.dispose();

    super.dispose();
  }

  double? _parseDouble(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final Map<String, dynamic> productData = {
      'sku': _skuController.text.trim(),
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'purchasePrice': _parseDouble(_purchasePriceController.text),
      'salePrice': _parseDouble(_salePriceController.text),
      'stock': int.parse(_stockController.text.trim()),
    };

    try {
      if (_isEditing) {
        await widget.apiService.updateProduct(widget.product!.id, productData);
      } else {
        await widget.apiService.createProduct(productData);
      }

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String? _requiredTextValidator(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio.';
    }

    return null;
  }

  String? _moneyValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }

    final double? parsed = _parseDouble(value);

    if (parsed == null) {
      return 'Ingresa un número válido.';
    }

    if (parsed < 0) {
      return 'El valor no puede ser negativo.';
    }

    return null;
  }

  String? _stockValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La existencia es obligatoria.';
    }

    final int? parsed = int.tryParse(value.trim());

    if (parsed == null) {
      return 'Ingresa un número entero.';
    }

    if (parsed < 0) {
      return 'La existencia no puede ser negativa.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Modificar producto' : 'Registrar producto'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _skuController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'SKU',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.qr_code),
              ),
              validator: (String? value) {
                return _requiredTextValidator(value, 'El SKU');
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.inventory),
              ),
              validator: (String? value) {
                return _requiredTextValidator(value, 'El nombre');
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _purchasePriceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Precio de compra',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.shopping_cart),
                prefixText: '\$ ',
              ),
              validator: _moneyValidator,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _salePriceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Precio de venta',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.sell),
                prefixText: '\$ ',
              ),
              validator: _moneyValidator,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _stockController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Existencia',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.numbers),
              ),
              validator: _stockValidator,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Guardando...' : 'Guardar producto'),
            ),
          ],
        ),
      ),
    );
  }
}
