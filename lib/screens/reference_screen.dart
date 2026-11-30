import 'package:flutter/material.dart';
import '../data/accounts_data.dart';
import '../models/account.dart';
import '../widgets/account_list_tile.dart';
import '../theme/app_theme.dart';
import '../services/settings_manager.dart';
import '../widgets/animated_backgrounds.dart';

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

  bool _matchesQuery(Account a) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    if (a.num.toLowerCase().contains(q)) return true;
    if (a.name.toLowerCase().contains(q)) return true;
    if (a.section.toLowerCase().contains(q)) return true;
    return a.subAccounts.any(
      (s) =>
          s.num.toLowerCase().contains(q) ||
          s.name.toLowerCase().contains(q),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color textColor = isDark ? Colors.white : AppTheme.ink;
    Color cardColor = isDark ? AppTheme.darkSurface : Colors.white;

    final bool searching = _query.trim().isNotEmpty;
    final filteredAccounts =
        globalAccounts.where(_matchesQuery).toList(growable: false);

    return Scaffold(
      // Прозрачный фон — анимированное «звёздное небо» видно под контентом.
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Анимированный фон (включается тумблером в настройках).
          // ВАЖНО: сам подписываемся на SettingsManager.notifier и при
          // выключении УДАЛЯЕМ StarfieldBackground из дерева — тогда
          // вызывается его dispose(), тикер останавливается и анимация
          // гарантированно прекращается.
          ValueListenableBuilder<bool>(
            valueListenable: SettingsManager.notifier,
            builder: (context, bgEnabled, _) {
              if (!bgEnabled) return const SizedBox.shrink();
              return Positioned.fill(
                child: StarfieldBackground(
                  starColor: isDark ? Colors.white : AppTheme.primary,
                ),
              );
            },
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppBar(
                  title: const Text('Справочник счетов'),
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  centerTitle: true,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Поиск по словарю
                      TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Поиск: номер или название счёта',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: searching
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Блок теории (скрыт во время поиска)
                      if (!searching) ...[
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
                        searching ? 'Результаты поиска' : 'Все счета',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                      ),
                      const SizedBox(height: 12),

                      // Список счетов (отфильтрованный поиском)
                      if (filteredAccounts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Text(
                              'Ничего не найдено по запросу «$_query»',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 15),
                            ),
                          ),
                        )
                      else
                        ...filteredAccounts.map((account) {
                          return AccountListTile(account: account);
                        }).toList(),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}