import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:niemyetdientu/model/category_model.dart';
import 'package:niemyetdientu/model/procedure_model.dart';
import 'package:niemyetdientu/service/category_service.dart';
import 'package:niemyetdientu/service/category_visit_service.dart';
import 'package:niemyetdientu/service/page_audio_controller.dart';
import 'package:niemyetdientu/service/procedure_service.dart';
import 'package:niemyetdientu/screens/detail_screen.dart';
import 'package:niemyetdientu/utils/idle_manager.dart';
import 'package:niemyetdientu/widgets/category_card.dart';
import 'package:niemyetdientu/widgets/voice_assistant_popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DanhMucThuTucPage extends StatefulWidget {
  const DanhMucThuTucPage({super.key});

  @override
  State<DanhMucThuTucPage> createState() => _DanhMucThuTucPageState();
}

class _DanhMucThuTucPageState extends State<DanhMucThuTucPage> {
  final PageAudioController _pageAudio = PageAudioController(
    'sounds/hdsdm1.mp3',
  );
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _allProceduresController =
      TextEditingController();
  String _query = "";
  String _allProceduresQuery = "";

  Future<List<CategoryModel>>? _futureCategories;
  final List<ProcedureModel> _allProcedures = [];
  bool _showAllProcedureResults = false;
  bool _isLoadingAllProcedures = false;
  bool _hasLoadedAllProcedures = false;
  String? _allProceduresError;
  late final Future<void> _companyLoadFuture;

  int _companyId = 8;

  final Map<int, String> _companies = {
    4: "Châu Thành - Cần Thơ",
    5: "Phú Tân",
    6: "Phụng Hiệp",
    7: "Đông Phước",
    8: "Cờ Đỏ",
    9: "Ô Môn",
    10: "Long Phú 1",
  };

  @override
  void initState() {
    super.initState();

    _companyLoadFuture = _loadCompany();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      IdleManager.start();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pageAudio.attach(context);
  }

  @override
  void dispose() {
    _pageAudio.dispose();
    _searchController.dispose();
    _allProceduresController.dispose();
    super.dispose();
  }

  Future<void> _openAllProcedures() async {
    setState(() => _showAllProcedureResults = true);
    if (_isLoadingAllProcedures || _hasLoadedAllProcedures) return;

    setState(() {
      _isLoadingAllProcedures = true;
      _allProceduresError = null;
    });

    try {
      await _companyLoadFuture;
      final categoriesFuture = _futureCategories;
      if (categoriesFuture != null) {
        await categoriesFuture;
      }

      final codes = await CategoryVisitService.getSavedCodes();
      if (codes.isEmpty) {
        if (!mounted) return;
        setState(() {
          _allProceduresError = 'Chưa có mã lĩnh vực nào được lưu.';
          _hasLoadedAllProcedures = false;
          _isLoadingAllProcedures = false;
        });
        return;
      }

      final proceduresByCode = <String, ProcedureModel>{};
      final errors = <String>[];

      for (final code in codes) {
        try {
          final procedures = await ProcedureService.fetchProceduresByFieldCode(
            code,
          );
          for (final procedure in procedures) {
            proceduresByCode.putIfAbsent(procedure.code, () => procedure);
          }
        } catch (error) {
          errors.add('$code: $error');
        }
      }

      if (!mounted) return;
      setState(() {
        _allProcedures
          ..clear()
          ..addAll(proceduresByCode.values);
        _allProceduresError = errors.isEmpty
            ? null
            : 'Không tải được một số lĩnh vực:\n${errors.join('\n')}';
        _hasLoadedAllProcedures = true;
        _isLoadingAllProcedures = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _allProceduresError = 'Không thể tải mã lĩnh vực đã lưu: $error';
        _isLoadingAllProcedures = false;
      });
    }
  }

  Future<void> _reloadAllProcedures() async {
    setState(() {
      _hasLoadedAllProcedures = false;
      _allProcedures.clear();
    });
    await _openAllProcedures();
  }

  void _closeAllProcedureSearch() {
    _allProceduresController.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _allProceduresQuery = "";
      _showAllProcedureResults = false;
    });
  }

  Future<void> _loadCompany() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCompanyId = prefs.getInt('company_id');

    if (savedCompanyId == null) {
      _companyId = 8;

      if (mounted) {
        await _showCompanyDialog();
      }
    } else {
      _companyId = savedCompanyId;
    }

    _futureCategories = _fetchAndSaveCategories(_companyId);

    if (mounted) {
      setState(() {});
    }
  }

  Future<List<CategoryModel>> _fetchAndSaveCategories(int companyId) async {
    final categories = await CategoryService.fetchCategories(
      companyId: companyId,
    );
    await CategoryVisitService.saveCodes(
      categories.map((category) => category.code),
    );
    return categories;
  }

  Future<void> _showCompanyDialog() async {
    int selectedCompanyId = _companyId;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("Chọn đơn vị"),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return SizedBox(
                width: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _companies.entries.map((entry) {
                    return RadioListTile<int>(
                      title: Text(entry.value),
                      value: entry.key,
                      groupValue: selectedCompanyId,
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedCompanyId = value;
                          });
                        }
                      },
                    );
                  }).toList(),
                ),
              );
            },
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();

                await prefs.setInt('company_id', selectedCompanyId);

                _companyId = selectedCompanyId;

                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text("Xác nhận"),
            ),
          ],
        );
      },
    );
  }

  void showVoicePopup() {
    showDialog(
      context: context,
      barrierColor: Colors.black54, // nền mờ TV
      builder: (context) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 900, // TV rộng nhưng không full
              maxHeight: 1200, // 👈 giữ “lưng lưng”
            ),
            child: Material(
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: const VoiceAssistantPopup(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAllProcedures({required double padding, required bool isTV}) {
    if (_isLoadingAllProcedures) {
      return const Center(child: CircularProgressIndicator());
    }

    final query = _allProceduresQuery.toLowerCase();
    final filteredProcedures = _allProcedures.where((procedure) {
      return procedure.name.toLowerCase().contains(query) ||
          procedure.code.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        if (_allProceduresError != null)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _allProceduresError!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ),
        Expanded(
          child: filteredProcedures.isEmpty
              ? Center(
                  child: Text(
                    _allProceduresError == null
                        ? 'Không tìm thấy thủ tục phù hợp.'
                        : 'Không có thủ tục để hiển thị.',
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.symmetric(
                    horizontal: padding,
                    vertical: 8,
                  ),
                  itemCount: filteredProcedures.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final procedure = filteredProcedures[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          procedure.name,
                          style: TextStyle(
                            fontSize: isTV ? 22 : 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: procedure.code.isEmpty
                            ? null
                            : Text(procedure.code),
                        trailing: const Icon(Icons.arrow_forward_ios),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailScreen(code: procedure.code),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;

    final bool isTV = width >= 1200;

    final double padding = isTV ? 32 : 16;
    final double spacing = isTV ? 24 : 12;
    final double searchHeight = isTV ? 72 : 48;
    final double searchFont = isTV ? 22 : 14;
    final double titleSize = isTV ? 28 : 20;
    final double buttonSize = isTV ? 100 : width * 0.14;

    return Scaffold(
      backgroundColor: Colors.grey[200],

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text(
          "Danh mục thủ tục",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: titleSize,
          ),
        ),
      ),

      body: Stack(
        children: [
          Column(
            children: [
              /// 🔍 SEARCH
              Padding(
                padding: EdgeInsets.fromLTRB(
                  padding,
                  padding,
                  padding,
                  spacing,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: searchHeight,
                        child: TextField(
                          controller: _searchController,
                          style: TextStyle(fontSize: searchFont),
                          decoration: InputDecoration(
                            hintText: "Tìm kiếm nhóm lĩnh vực",
                            hintStyle: TextStyle(fontSize: isTV ? 22 : 12),
                            prefixIcon: Icon(
                              Icons.search,
                              size: isTV ? 28 : 20,
                              color: Colors.grey,
                            ),
                            prefixIconConstraints: BoxConstraints(
                              minWidth: isTV ? 48 : 36,
                            ),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: Icon(
                                      Icons.clear,
                                      size: isTV ? 28 : 20,
                                    ),
                                    onPressed: () => setState(() {
                                      _searchController.clear();
                                      _query = "";
                                    }),
                                  )
                                : null,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isTV ? 20 : 8,
                              vertical: isTV ? 20 : 12,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                isTV ? 20 : 12,
                              ),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                isTV ? 20 : 12,
                              ),
                              borderSide: BorderSide(
                                color: Colors.blue.shade400,
                                width: 2,
                              ),
                            ),
                          ),
                          onTap: () {
                            if (_showAllProcedureResults) {
                              _allProceduresController.clear();
                              setState(() {
                                _allProceduresQuery = "";
                                _showAllProcedureResults = false;
                              });
                            }
                          },
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ),
                    ),
                    SizedBox(width: spacing),
                    Expanded(
                      child: SizedBox(
                        height: searchHeight,
                        child: TextField(
                          controller: _allProceduresController,
                          style: TextStyle(fontSize: searchFont),
                          decoration: InputDecoration(
                            hintText: "Tìm kiếm tất cả thủ tục",
                            hintStyle: TextStyle(fontSize: isTV ? 22 : 12),
                            prefixIcon: Icon(
                              Icons.manage_search,
                              size: isTV ? 28 : 20,
                              color: Colors.grey,
                            ),
                            prefixIconConstraints: BoxConstraints(
                              minWidth: isTV ? 48 : 36,
                            ),
                            suffixIcon: _showAllProcedureResults
                                ? PopupMenuButton<String>(
                                    icon: Icon(
                                      Icons.more_vert,
                                      size: isTV ? 28 : 20,
                                    ),
                                    tooltip: 'Tùy chọn tìm kiếm',
                                    onSelected: (action) {
                                      switch (action) {
                                        case 'clear':
                                          _allProceduresController.clear();
                                          setState(() {
                                            _allProceduresQuery = "";
                                          });
                                          break;
                                        case 'reload':
                                          _reloadAllProcedures();
                                          break;
                                        case 'close':
                                          _closeAllProcedureSearch();
                                          break;
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      if (_allProceduresController
                                          .text
                                          .isNotEmpty)
                                        const PopupMenuItem(
                                          value: 'clear',
                                          child: Text('Xóa tìm kiếm'),
                                        ),
                                      const PopupMenuItem(
                                        value: 'reload',
                                        child: Text('Tải lại thủ tục'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'close',
                                        child: Text('Quay lại danh mục'),
                                      ),
                                    ],
                                  )
                                : null,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isTV ? 20 : 8,
                              vertical: isTV ? 20 : 12,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                isTV ? 20 : 12,
                              ),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                isTV ? 20 : 12,
                              ),
                              borderSide: BorderSide(
                                color: Colors.blue.shade400,
                                width: 2,
                              ),
                            ),
                          ),
                          onTap: _openAllProcedures,
                          onChanged: (value) => setState(() {
                            _allProceduresQuery = value;
                            _showAllProcedureResults = true;
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              /// 📦 GRID (LUÔN 2 CỘT)
              Expanded(
                child: _showAllProcedureResults
                    ? _buildAllProcedures(padding: padding, isTV: isTV)
                    : _futureCategories == null
                    ? const Center(child: CircularProgressIndicator())
                    : FutureBuilder<List<CategoryModel>>(
                        future: _futureCategories,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (snapshot.hasError) {
                            return Center(
                              child: Text("Lỗi: ${snapshot.error}"),
                            );
                          }

                          final categories = [...(snapshot.data ?? [])];

                          // ID ưu tiên (thay bằng ID thật)
                          const priorityIds = [
                            139, // Hộ tịch
                            144, // Văn hóa
                            136, // Thành lập và hoạt động doanh nghiệp
                            117, // Hoạt động xây dựng
                            182, // Nông nghiệp
                            121, // Giáo dục và Đào tạo
                            128, // Đất đai
                          ];

                          categories.sort((a, b) {
                            final indexA = priorityIds.indexOf(a.id);
                            final indexB = priorityIds.indexOf(b.id);

                            // Cả hai đều không nằm trong danh sách ưu tiên
                            if (indexA == -1 && indexB == -1) {
                              return 0;
                            }

                            // a không ưu tiên -> xuống dưới
                            if (indexA == -1) {
                              return 1;
                            }

                            // b không ưu tiên -> xuống dưới
                            if (indexB == -1) {
                              return -1;
                            }

                            // Cả hai đều ưu tiên -> sắp theo thứ tự trong priorityIds
                            return indexA.compareTo(indexB);
                          });

                          final filteredItems = categories.where((item) {
                            return item.title.toLowerCase().contains(
                              _query.toLowerCase(),
                            );
                          }).toList();

                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: padding),
                            child: GridView.builder(
                              itemCount: filteredItems.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2, // 🔥 LUÔN 2 CỘT
                                    crossAxisSpacing: spacing,
                                    mainAxisSpacing: spacing,
                                    childAspectRatio: isTV ? 4.5 : 3.4,
                                  ),
                              itemBuilder: (context, index) {
                                return CategoryCard(
                                  category: filteredItems[index],
                                  height: isTV ? 160 : 96,
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),

          /// 🤖 NÚT CHATBOT (GIỮA MÀN BÊN PHẢI)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: EdgeInsets.only(right: isTV ? 40 : 16),
              child: GestureDetector(
                onTap: showVoicePopup,
                child: Container(
                  width: buttonSize,
                  height: buttonSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blue.shade600,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.4),
                        blurRadius: isTV ? 30 : 20,
                        spreadRadius: isTV ? 8 : 5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/bot.svg',
                      width: buttonSize * 0.45,
                      height: buttonSize * 0.45,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
