import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../models/admin_models.dart';
import '../widgets/status_badge.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  String _status = 'all';
  List<ReviewModel> _reviews = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ApiClient.instance.getReviews(status: _status);
      if (!mounted) return;
      setState(() {
        _reviews = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _moderate(ReviewModel r, String action) async {
    try {
      await ApiClient.instance.moderateReview(r.id, action);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Product Reviews (${_reviews.length})')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Theme.of(context).cardTheme.color,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['all', 'pending', 'approved', 'rejected'].map((s) {
                  final sel = _status == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(AppTheme.formatLabel(s)),
                      selected: sel,
                      selectedColor: AppTheme.greenPrimary,
                      labelStyle: TextStyle(color: sel ? Colors.white : AppTheme.textSecondary, fontWeight: FontWeight.w700),
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _status = s);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!))
                      : _reviews.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(32),
                              children: const [
                                SizedBox(height: 60),
                                Icon(Icons.rate_review_outlined, size: 54, color: AppTheme.textSecondary),
                                SizedBox(height: 10),
                                Text('No reviews found', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _reviews.length,
                              itemBuilder: (ctx, idx) {
                                final r = _reviews[idx];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(15),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(r.productName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                                              ),
                                              StatusBadge(label: r.status, statusKey: r.status == 'approved' ? 'paid' : r.status, showDot: false),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              ...List.generate(
                                                5,
                                                (i) => Icon(
                                                  i < r.rating ? Icons.star_rounded : Icons.star_border_rounded,
                                                  color: const Color(0xFFF59E0B),
                                                  size: 18,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text('by ${r.customerName}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                                            ],
                                          ),
                                          if (r.title.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                          ],
                                          if (r.comment.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(r.comment, style: const TextStyle(color: AppTheme.textSecondary, height: 1.35)),
                                          ],
                                          const Divider(height: 20),
                                          Row(
                                            children: [
                                              if (r.status != 'approved')
                                                TextButton.icon(
                                                  onPressed: () => _moderate(r, 'approve'),
                                                  icon: const Icon(Icons.check_circle_outline, color: AppTheme.greenPrimary, size: 18),
                                                  label: const Text('Approve', style: TextStyle(color: AppTheme.greenPrimary)),
                                                ),
                                              if (r.status != 'rejected')
                                                TextButton.icon(
                                                  onPressed: () => _moderate(r, 'reject'),
                                                  icon: const Icon(Icons.cancel_outlined, color: Color(0xFFB45309), size: 18),
                                                  label: const Text('Reject', style: TextStyle(color: Color(0xFFB45309))),
                                                ),
                                              const Spacer(),
                                              IconButton(
                                                onPressed: () => _moderate(r, 'delete'),
                                                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFB91C1C), size: 20),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
