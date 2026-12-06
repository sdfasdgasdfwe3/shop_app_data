import 'package:flutter/material.dart';
import '../../models.dart';
import 'content_feed_tab.dart';

class ReviewsTab extends StatelessWidget {
  final List<Article> appReviews;
  final List<Article> userReviews;
  final String repoUrl;
  final bool isLoggedIn;
  final void Function(Article review) onDeleteReview;
  final Future<void> Function() onRefresh;

  const ReviewsTab({
    super.key,
    required this.appReviews,
    required this.userReviews,
    required this.repoUrl,
    required this.isLoggedIn,
    required this.onDeleteReview,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return ContentFeedTab(
      appItems: appReviews,
      userItems: userReviews,
      repoUrl: repoUrl,
      isLoggedIn: isLoggedIn,
      onDeleteItem: onDeleteReview,
      onRefresh: onRefresh,
      searchHint: 'Поиск отзывов...',
      emptyTitle: 'Отзывы не найдены',
      detailPageTitle: 'Отзыв',
      emptyIcon: Icons.rate_review_outlined,
      placeholderIcon: Icons.rate_review,
    );
  }
}
