import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'product_form_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() {
    return _ProductsScreenState();
  }
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  List<Product> _products = [];

  Map<String, dynamic> _summary = {
    'productTypes': 0,
    'totalUnits': 0,
    'inventoryPurchaseValue': 0,
    'inventorySaleValue': 0,
  };

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final List<dynamic> results = await Future.wait<dynamic>([
        _apiService.getProducts(),
        _apiService.getSummary(),
      ]);

      if (!mounted) {
        return;
      }

      setState(() {
        _products = results[0] as List<Product>;
        _summary = results[1] as Map<String, dynamic>;
      });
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
          _isLoading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openProductForm({Product? product}) async {
    final bool? changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) {
          return ProductFormScreen(apiService: _apiService, product: product);
        },
      ),
    );

    if (changed == true) {
      await _loadData();

      _showMessage(
        product == null
            ? 'Producto registrado correctamente.'
            : 'Producto modificado correctamente.',
      );
    }
  }

  Future<void> _sellProduct(Product product) async {
    String quantityText = '';
    String? validationError;

    final int? quantity = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('Disminuir existencia'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name),
                  const SizedBox(height: 8),
                  Text('Existencia actual: ${product.stock}'),
                  const SizedBox(height: 16),
                  TextField(
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Cantidad a descontar',
                      border: const OutlineInputBorder(),
                      errorText: validationError,
                    ),
                    onChanged: (String value) {
                      quantityText = value;

                      if (validationError != null) {
                        setDialogState(() {
                          validationError = null;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    FocusScope.of(dialogContext).unfocus();

                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    final int? parsed = int.tryParse(quantityText.trim());

                    if (parsed == null || parsed <= 0) {
                      setDialogState(() {
                        validationError =
                            'Ingresa una cantidad '
                            'mayor que cero.';
                      });

                      return;
                    }

                    if (parsed > product.stock) {
                      setDialogState(() {
                        validationError =
                            'La cantidad no puede '
                            'superar la existencia.';
                      });

                      return;
                    }

                    FocusScope.of(dialogContext).unfocus();

                    Navigator.of(dialogContext).pop(parsed);
                  },
                  child: const Text('Confirmar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (quantity == null) {
      return;
    }

    try {
      final Map<String, dynamic> result = await _apiService.sellProduct(
        product.id,
        quantity,
      );

      if (!mounted) {
        return;
      }

      await _loadData();

      if (!mounted) {
        return;
      }

      _showMessage(
        'Existencia actualizada: '
        '${result['previousStock']} → '
        '${result['currentStock']}.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(error.toString());
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar producto'),
          content: Text(
            '¿Deseas eliminar el producto '
            '"${product.name}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    try {
      await _apiService.deleteProduct(product.id);

      await _loadData();

      _showMessage('Producto eliminado correctamente.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _copyJwt() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('No existe una sesión activa.');

      return;
    }

    final String? token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      _showMessage('No fue posible obtener el JWT.');

      return;
    }

    await Clipboard.setData(ClipboardData(text: token));

    _showMessage(
      'JWT copiado. Úsalo únicamente '
      'para probar Swagger.',
    );
  }

  void _showProductDetails(Product product) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(product.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SKU: ${product.sku}'),
              const SizedBox(height: 8),
              Text(
                'Descripción: '
                '${product.description.isEmpty ? "Sin descripción" : product.description}',
              ),
              const SizedBox(height: 8),
              Text(
                'Precio de compra: '
                '\$${product.purchasePrice.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 8),
              Text(
                'Precio de venta: '
                '\$${product.salePrice.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 8),
              Text('Existencia: ${product.stock}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon),
              const SizedBox(height: 6),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64),
              const SizedBox(height: 16),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
                label: const Text('Intentar nuevamente'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            children: [
              _summaryCard(
                title: 'Productos',
                value: _summary['productTypes'].toString(),
                icon: Icons.category,
              ),
              _summaryCard(
                title: 'Unidades',
                value: _summary['totalUnits'].toString(),
                icon: Icons.inventory_2,
              ),
            ],
          ),
          Row(
            children: [
              _summaryCard(
                title: 'Valor de compra',
                value:
                    '\$${(_summary['inventoryPurchaseValue'] as num).toStringAsFixed(2)}',
                icon: Icons.shopping_cart,
              ),
              _summaryCard(
                title: 'Valor de venta',
                value:
                    '\$${(_summary['inventorySaleValue'] as num).toStringAsFixed(2)}',
                icon: Icons.sell,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_products.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(Icons.inventory_2_outlined, size: 72),
                  SizedBox(height: 16),
                  Text('No hay productos registrados.'),
                ],
              ),
            )
          else
            ..._products.map((Product product) {
              return Card(
                child: ListTile(
                  onTap: () {
                    _showProductDetails(product);
                  },
                  leading: const CircleAvatar(child: Icon(Icons.inventory)),
                  title: Text(
                    '${product.sku} - '
                    '${product.name}',
                  ),
                  subtitle: Text(
                    'Compra: '
                    '\$${product.purchasePrice.toStringAsFixed(2)}\n'
                    'Venta: '
                    '\$${product.salePrice.toStringAsFixed(2)}\n'
                    'Existencia: ${product.stock}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (String option) {
                      switch (option) {
                        case 'edit':
                          _openProductForm(product: product);
                          break;

                        case 'sell':
                          _sellProduct(product);
                          break;

                        case 'delete':
                          _deleteProduct(product);
                          break;
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      return const [
                        PopupMenuItem<String>(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(Icons.edit),
                            title: Text('Modificar'),
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'sell',
                          child: ListTile(
                            leading: Icon(Icons.remove_shopping_cart),
                            title: Text('Disminuir existencia'),
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete),
                            title: Text('Eliminar'),
                          ),
                        ),
                      ];
                    },
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'Copiar JWT para Swagger',
              onPressed: _copyJwt,
              icon: const Icon(Icons.key),
            ),
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _authService.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _openProductForm();
        },
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
    );
  }
}
