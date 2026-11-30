import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CategoryCarousel extends StatefulWidget {
  final List<String> items; // названия разделов
  final List<String>? labels; // готовые подписи на карточках (название + кол-во)
  final ValueChanged<int> onChanged;
  final int initialIndex;

  const CategoryCarousel({
    super.key,
    required this.items,
    required this.onChanged,
    this.labels,
    this.initialIndex = 0,
  });

  @override
  State<CategoryCarousel> createState() => _CategoryCarouselState();
}

class _CategoryCarouselState extends State<CategoryCarousel> {
  late final PageController _controller =
      PageController(viewportFraction: 0.72, initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData _iconFor(String category) {
    if (category.contains('Долгосрочные')) return Icons.account_balance_outlined;
    if (category.contains('запасы')) return Icons.inventory_2_outlined;
    if (category.contains('Затраты')) return Icons.production_quantity_limits;
    if (category.contains('продукция')) return Icons.factory_outlined;
    if (category.contains('Денежные')) return Icons.payments_outlined;
    if (category.contains('Расчеты') || category.contains('Расчёты')) return Icons.swap_horiz_outlined;
    if (category.contains('капитал') || category.contains('Капитал')) return Icons.savings_outlined;
    if (category.contains('результаты') || category.contains('Результаты')) return Icons.trending_up_rounded;
    return Icons.category_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppTheme.ink;

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.items.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              widget.onChanged(i);
            },
            itemBuilder: (context, index) {
              final cat = widget.items[index];
              final isSelected = index == _index;
              final label = widget.labels != null && index < widget.labels!.length
                  ? widget.labels![index]
                  : cat;

              return AnimatedScale(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                scale: isSelected ? 1.0 : 0.9,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [Color(0xFF7B61FF), Color(0xFF5E3FE8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isSelected
                        ? null
                        : (isDark ? AppTheme.darkSurface : Colors.white),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isSelected ? Colors.transparent : AppTheme.primary.withOpacity(0.25),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isSelected ? const Color(0xFF7B61FF) : AppTheme.primary)
                            .withOpacity(isSelected ? 0.4 : 0.1),
                        blurRadius: isSelected ? 18 : 8,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withOpacity(0.2)
                              : AppTheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _iconFor(cat),
                          color: isSelected ? Colors.white : AppTheme.primary,
                          size: 26,
                        ),
                      ),
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : textColor,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            widget.items.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _index == i ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: _index == i ? AppTheme.primary : Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}