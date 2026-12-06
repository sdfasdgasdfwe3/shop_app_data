import 'package:flutter/material.dart';
import '../../content_detail_screen.dart';
import '../../item_card.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets/search_bar_widget.dart';

/// Shared searchable grid feed for reviews, articles, and similar content lists.
class ContentFeedTab extends StatefulWidget {
  final List<Article> appItems;
  final List<Article> userItems;
  final String repoUrl;
  final bool isLoggedIn;
  final void Function(Article item) onDeleteItem;
  final Future<void> Function() onRefresh;
  final String searchHint;
  final String emptyTitle;
  final String emptySubtitle;
  final String detailPageTitle;
  final IconData emptyIcon;
  final IconData placeholderIcon;

  const ContentFeedTab({
    super.key,
    required this.appItems,
    required this.userItems,
    required this.repoUrl,
    required this.isLoggedIn,
    required this.onDeleteItem,
    required this.onRefresh,
    required this.searchHint,
    required this.emptyTitle,
    this.emptySubtitle = 'Попробуйте ввести другой поисковый запрос',
    required this.detailPageTitle,
    required this.emptyIcon,
    required this.placeholderIcon,
  });

  @override
  State<ContentFeedTab> createState() => _ContentFeedTabState();
}

class _ContentFeedTabState extends State<ContentFeedTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();
    final allItems = [...widget.userItems, ...widget.appItems];
    final filteredItems = query.isEmpty
        ? allItems
        : allItems
            .where(
              (item) =>
                  item.title.toLowerCase().contains(query) ||
                  item.content.toLowerCase().contains(query),
            )
            .toList();

    return Column(
      children: [
        SearchBarWidget(
          controller: _searchController,
          hintText: widget.searchHint,
          onChanged: (val) => setState(() => _searchQuery = val),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.onRefresh,
            child: filteredItems.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 80,
                        ),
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
                                widget.emptyIcon,
                                size: 32,
                                color: AppTheme.getTextSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              widget.emptyTitle,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.getTextPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.emptySubtitle,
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
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.54,
                    ),
                    itemCount: filteredItems.length,
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      final isUserAdded =
                          widget.userItems.any((e) => e.id == item.id);
                      final imageUrl = item.image.isNotEmpty
                          ? "${widget.repoUrl}/images/${item.image}"
                          : "";

                      return ItemCard(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ContentDetailScreen(
                                item: item,
                                pageTitle: widget.detailPageTitle,
                                shareEmoji: '',
                                repoUrl: widget.repoUrl,
                                canDelete: widget.isLoggedIn && isUserAdded,
                                onDelete: () => widget.onDeleteItem(item),
                              ),
                            ),
                          );
                        },
                        imageUrl: imageUrl,
                        placeholderIcon: widget.placeholderIcon,
                        title: item.title,
                        description: item.content,
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
