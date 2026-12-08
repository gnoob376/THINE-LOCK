
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  static const Color blue = Color(0xFF1565C0);
  static const Color red = Color(0xFFD32F2F);

  List<Map<String, String>> products = [];
  bool isLoading = true;

  final modelController = TextEditingController();
  final ramController = TextEditingController();
  final storageController = TextEditingController();
  final priceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  @override
  void dispose() {
    modelController.dispose();
    ramController.dispose();
    storageController.dispose();
    priceController.dispose();
    super.dispose();
  }

  Future<void> loadProducts() async {
    setState(() => isLoading = true);

    try {
      final result = await FirebaseService.getProducts();

      if (!mounted) return;

      setState(() {
        products = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product load failed: $e')),
      );
    }
  }

  void clearFields() {
    modelController.clear();
    ramController.clear();
    storageController.clear();
    priceController.clear();
  }

  Future<void> showProductForm({
    Map<String, String>? product,
  }) async {
    clearFields();

    final isEditing = product != null;

    if (isEditing) {
      modelController.text = product['modelName'] ?? '';
      ramController.text = product['ram'] ?? '';
      storageController.text = product['storage'] ?? '';
      priceController.text = product['cashPrice'] ?? '';
    }

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEditing ? 'Edit HONOR Product' : 'Add HONOR Product',
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      productField(
                        'Model Name',
                        modelController,
                        requiredField: true,
                      ),
                      productField(
                        'RAM',
                        ramController,
                        requiredField: true,
                      ),
                      productField(
                        'Storage',
                        storageController,
                        requiredField: true,
                      ),
                      productField(
                        'Cash Price (৳)',
                        priceController,
                        requiredField: true,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          final price = double.tryParse(
                            priceController.text.trim().replaceAll(',', ''),
                          );

                          if (price == null || price <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Enter a valid cash price.'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            if (isEditing) {
                              await FirebaseService.updateProduct(
                                id: product['id']!,
                                modelName: modelController.text.trim(),
                                ram: ramController.text.trim(),
                                storage: storageController.text.trim(),
                                cashPrice: priceController.text.trim(),
                              );
                            } else {
                              await FirebaseService.addProduct(
                                modelName: modelController.text.trim(),
                                ram: ramController.text.trim(),
                                storage: storageController.text.trim(),
                                cashPrice: priceController.text.trim(),
                              );
                            }

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Product updated successfully'
                                      : 'Product added successfully',
                                ),
                              ),
                            );

                            await loadProducts();
                          } catch (e) {
                            setDialogState(() => saving = false);

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text('Save failed: $e')),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isEditing ? 'Update' : 'Save Product'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget productField(
    String label,
    TextEditingController controller, {
    bool requiredField = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        validator: requiredField
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Future<void> deleteProduct(Map<String, String> product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text(
          'Delete ${product['modelName']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseService.deleteProduct(product['id']!);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted successfully')),
      );

      await loadProducts();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  Widget productCard(Map<String, String> product) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE3F2FD),
          child: Icon(Icons.phone_android, color: blue),
        ),
        title: Text(
          product['modelName'] ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${product['ram']} RAM | ${product['storage']}\n'
          'Cash Price: ৳${product['cashPrice']}',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              showProductForm(product: product);
            } else if (value == 'delete') {
              deleteProduct(product);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'edit',
              child: Text('Edit'),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text(
                'Delete',
                style: TextStyle(color: red),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HONOR Product Management'),
        backgroundColor: blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadProducts,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showProductForm(),
        backgroundColor: red,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : products.isEmpty
              ? const Center(
                  child: Text(
                    'No HONOR Products Added Yet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadProducts,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 85, top: 8),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      return productCard(products[index]);
                    },
                  ),
                ),
    );
  }
}

