import 'package:flutter/material.dart';
import '../../models.dart';
import '../../item_card.dart';
import '../../product_detail_screen.dart';
import '../../theme.dart';
import '../../widgets/search_bar_widget.dart';

class CatalogTab extends StatefulWidget {
  final List<Product> products;
  final List<Product> shuffledProducts;
  final List<String> categories;
  final String repoUrl;
  final bool sendRetailPrice;
  final Map<String, int> cart;
  final void Function(int productId, {bool showSnackbar}) onAddToCart;
  final void Function(int productId) onRemoveFromCart;
  final Future<void> Function() onRefresh;

  const CatalogTab({
    super.key,
    required this.products,
    required this.shuffledProducts,
    required this.categories,
    required this.repoUrl,
    required this.sendRetailPrice,
    required this.cart,
    required this.onAddToCart,
    required this.onRemoveFromCart,
    required this.onRefresh,
  });

  @override
  State<CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends State<CatalogTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Все';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var sourceList = _selectedCategory == 'Все'
        ? widget.shuffledProducts
        : widget.products;

    final query = _searchQuery.trim().toLowerCase();
    final isQueryEmpty = query.isEmpty;

    var filteredProducts = sourceList.where((p) {
      if (_selectedCategory != 'Все' && p.category != _selectedCategory) {
        return false;
      }
      if (isQueryEmpty) return true;
      return p.name.toLowerCase().contains(query) ||
             p.description.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchBarWidget(
          controller: _searchController,
          hintText: 'Поиск товаров...',
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        if (widget.categories.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                _buildCategoryPill(
                  label: 'Все',
                  isSelected: _selectedCategory == 'Все',
                  onTap: () => setState(() => _selectedCategory = 'Все'),
                ),
                ...widget.categories.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: _buildCategoryPill(
                      label: category,
                      isSelected: _selectedCategory == category,
                      onTap: () => setState(() => _selectedCategory = category),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.onRefresh,
            child: filteredProducts.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 80),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppTheme.getMutedSurfaceColor(context),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.search_off_rounded,
                                size: 32,
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Товары не найдены',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.getTextPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Попробуйте изменить поисковый запрос или фильтр категорий',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : GridView.builder(
                    padding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 16,
                      bottom: 120,
                    ),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 274,
                    ),
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      final imageUrl = product.image.isNotEmpty
                          ? "${widget.repoUrl}/images/${product.image}"
                          : "";
                      final displayPrice = (widget.sendRetailPrice && product.retailPrice > 0)
                          ? product.retailPrice
                          : product.price;

                      return ItemCard(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProductDetailScreen(
                                product: product,
                                allProducts: widget.products,
                                repoUrl: widget.repoUrl,
                                getCartQuantity: (id) => widget.cart[id.toString()] ?? 0,
                                onIncrement: (id) => widget.onAddToCart(id, showSnackbar: true),
                                onDecrement: (id) => widget.onRemoveFromCart(id),
                              ),
                            ),
                          );
                        },
                        imageUrl: imageUrl,
                        placeholderIcon: Icons.shopping_bag,
                        title: product.name,
                        description: product.description,
                        priceText: '$displayPrice ₽',
                        pointsText: '${product.points} баллов',
                        cartQuantity: widget.cart[product.id.toString()] ?? 0,
                        onIncrement: () => widget.onAddToCart(product.id),
                        onDecrement: () => widget.onRemoveFromCart(product.id),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveText = AppTheme.getTextPrimary(context).withValues(alpha: 0.8);

    return InkWell(
      onTap: onTap,
      borderRadius: AppTheme.roundedPill,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected
              ? null
              : (isDark
                  ? const Color(0x88132A45)
                  : Colors.white.withValues(alpha: 0.62)),
          borderRadius: AppTheme.roundedPill,
          border: Border.all(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.5)
                : (isDark
                    ? const Color(0x387DD3FC)
                    : Colors.white.withValues(alpha: 0.88)),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : inactiveText,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
