import 'package:flutter/material.dart';
import '../data/accounts_data.dart';
import '../models/account.dart';
import '../widgets/account_list_tile.dart';
import '../theme/app_theme.dart';

// --- БАЗОВЫЕ ОПРЕДЕЛЕНИЯ (Прямо внутри экрана) ---
final List<Map<String, dynamic>> theoryBasics = [
  {
    'title': 'Активный счет (А)',
    'icon': 'active', 
    'color': 0xFF32D74B, // Зеленый
    'description': 'Счет для учета наличия и движения активов (имущества) организации (отражаются в активе баланса).',
    'details': [
      'Сальдо: только дебетовое (или 0).',
      'Записи: увеличение — по дебету, уменьшение — по кредиту.',
      'Формула: Ск = Сн + Од - Ок.'
    ]
  },
  {
    'title': 'Пассивный счет (П)',
    'icon': 'passive',
    'color': 0xFFFF453A, // Красный
    'description': 'Счет для учета источников формирования имущества — собственного капитала и обязательств (отражаются в пассиве баланса).',
    'details': [
      'Сальдо: только кредитовое (или 0).',
      'Записи: увеличение — по кредиту, уменьшение — по дебету.',
      'Формула: Ск = Сн + Ок - Од.'
    ]
  },
  {
    'title': 'Активно-пассивный счет (АП)',
    'icon': 'both',
    'color': 0xFFFF9F0A, // Оранжевый
    'description': 'Счет, сочетающий признаки активного и пассивного (используется для учета расчетов и финансовых результатов).',
    'details': [
      'Сальдо: может быть дебетовым, кредитовым или двусторонним (развернутым) одновременно.',
      'В балансе: дебетовое сальдо идет в актив, кредитовое — в пассив.'
    ]
  },
];

class ReferenceScreen extends StatefulWidget {
  const ReferenceScreen({super.key});

  @override
  State<ReferenceScreen> createState() => _ReferenceScreenState();
}

class _ReferenceScreenState extends State<ReferenceScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Account> get _filteredAccounts {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return globalAccounts;
    return globalAccounts.where((a) {
      final byNum = a.num.toLowerCase().contains(q);
      final byName = a.name.toLowerCase().contains(q);
      final bySection = a.section.toLowerCase().contains(q);
      final bySub = a.subAccounts.any(
        (s) => s.num.toLowerCase().contains(q) || s.name.toLowerCase().contains(q),
      );
      return byNum || byName || bySection || bySub;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color textColor = isDark ? Colors.white : AppTheme.ink;
    Color cardColor = isDark ? AppTheme.darkSurface : Colors.white;
    final accounts = _filteredAccounts;
    final hasQuery = _query.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Справочник счетов')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Поиск по номеру и названию
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              hintText: 'Поиск по номеру или названию (например: 50, касса)',
              hintStyle: TextStyle(color: AppTheme.textGrey),
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primary),
              suffixIcon: hasQuery
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppTheme.textGrey),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: cardColor,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.08),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppTheme.primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Блок теории (скрыт при поиске)
          if (!hasQuery) ...[
            Text(
              'Базовые определения',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
            ),
            const SizedBox(height: 12),

            ...theoryBasics.map((item) {
              Color itemColor = Color(item['color']);
              IconData iconData;
              switch (item['icon']) {
                case 'active': iconData = Icons.add_circle_outline; break;
                case 'passive': iconData = Icons.remove_circle_outline; break;
                default: iconData = Icons.swap_horiz;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: itemColor.withOpacity(0.3), width: 1.5),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    iconColor: itemColor,
                    collapsedIconColor: itemColor,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: itemColor.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(iconData, color: itemColor, size: 24),
                    ),
                    title: Text(
                      item['title'],
                      style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 16),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          item['description'],
                          style: TextStyle(color: textColor.withOpacity(0.8), fontSize: 14, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...item['details'].map<Widget>((detail) => Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.circle, size: 6, color: itemColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                detail,
                                style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 24),
          ],

          Text(
            hasQuery ? 'Найдено: ${accounts.length}' : 'Все счета',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 12),

          // Список счетов (отфильтрованный поиском)
          if (accounts.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32),
              alignment: Alignment.center,
              child: Column(
                children: [
                  Icon(Icons.search_off_rounded, size: 48, color: AppTheme.textGrey.withOpacity(0.5)),
                  const SizedBox(height: 12),
                  Text(
                    'Ничего не найдено по запросу «$_query»',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textGrey, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          else
            ...accounts.map((account) {
              return AccountListTile(account: account);
            }).toList(),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}