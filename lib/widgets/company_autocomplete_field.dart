import 'package:flutter/material.dart';
import '../services/company_service.dart';
import '../utils/constants.dart';

class CompanyAutocompleteField extends StatefulWidget {
  const CompanyAutocompleteField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.textInputAction,
    required this.height,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final TextInputAction textInputAction;
  final double height;
  final ValueChanged<String>? onSubmitted;

  @override
  State<CompanyAutocompleteField> createState() =>
      _CompanyAutocompleteFieldState();
}

class _CompanyAutocompleteFieldState extends State<CompanyAutocompleteField> {
  List<String> _companies = [];
  bool _isLoading = true;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _loadCompanies();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadCompanies() async {
    final companies = await CompanyService.fetchCompanies();
    if (mounted) {
      setState(() {
        _companies = companies;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSmall = widget.height < 54.0;
    final double iconSize = isSmall ? 22.0 : (widget.height < 64.0 ? 25.0 : 29.0);
    final double fontSize = isSmall ? 16.0 : (widget.height < 64.0 ? 18.0 : 20.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        return RawAutocomplete<String>(
          textEditingController: widget.controller,
          focusNode: _focusNode,
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (_companies.isEmpty) {
              return const Iterable<String>.empty();
            }
            if (textEditingValue.text.isEmpty) {
              return _companies;
            }
            return _companies.where((String option) {
              return option.toLowerCase().contains(
                    textEditingValue.text.toLowerCase(),
                  );
            });
          },
          onSelected: (String selection) {
            _focusNode.unfocus();
            if (widget.onSubmitted != null) {
              widget.onSubmitted!(selection);
            }
          },
          fieldViewBuilder: (
            BuildContext context,
            TextEditingController fieldTextEditingController,
            FocusNode fieldFocusNode,
            VoidCallback onFieldSubmitted,
          ) {
            return Container(
              height: widget.height,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(isSmall ? 12 : 18),
                border: Border.all(color: const Color(0xFFE3ECF8)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF113B78).withValues(alpha: 0.08),
                    blurRadius: isSmall ? 16 : 24,
                    offset: Offset(0, isSmall ? 8 : 12),
                  ),
                ],
              ),
              child: TextField(
                controller: fieldTextEditingController,
                focusNode: fieldFocusNode,
                textInputAction: widget.textInputAction,
                onSubmitted: (value) {
                  onFieldSubmitted();
                  if (widget.onSubmitted != null) {
                    widget.onSubmitted!(value);
                  }
                },
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: TextStyle(
                    color: const Color(0xFF8A96A7),
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                  ),
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(
                      left: isSmall ? 14 : 20,
                      right: isSmall ? 10 : 14,
                    ),
                    child: Icon(widget.icon, color: const Color(0xFF0876F7), size: iconSize),
                  ),
                  prefixIconConstraints: BoxConstraints(minWidth: isSmall ? 50 : 70),
                  suffixIcon: _isLoading
                      ? SizedBox(
                          width: isSmall ? 40 : 50,
                          child: Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Color(0xFF0876F7),
                              ),
                            ),
                          ),
                        )
                      : AnimatedBuilder(
                          animation: fieldFocusNode,
                          builder: (context, child) {
                            final bool isFocused = fieldFocusNode.hasFocus;
                            return GestureDetector(
                              onTap: () {
                                if (isFocused) {
                                  fieldFocusNode.unfocus();
                                } else {
                                  fieldFocusNode.requestFocus();
                                }
                              },
                              behavior: HitTestBehavior.opaque,
                              child: SizedBox(
                                width: isSmall ? 40 : 50,
                                child: Center(
                                  child: AnimatedRotation(
                                    turns: isFocused ? 0.5 : 0.0,
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeInOut,
                                    child: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: const Color(0xFF8A96A7),
                                      size: iconSize,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                  suffixIconConstraints: BoxConstraints(minWidth: isSmall ? 40 : 50),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    vertical: (widget.height - fontSize - 4) / 2,
                  ),
                ),
              ),
            );
          },
          optionsViewBuilder: (
            BuildContext context,
            AutocompleteOnSelected<String> onSelected,
            Iterable<String> options,
          ) {
            return Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Material(
                  elevation: 16.0,
                  shadowColor: const Color(0xFF0C49F5).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white,
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: 260,
                      maxWidth: constraints.maxWidth,
                    ),
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      shrinkWrap: true,
                      itemCount: options.length,
                      separatorBuilder: (context, index) => const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF0F4FA),
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        final String option = options.elementAt(index);
                        return InkWell(
                          onTap: () {
                            onSelected(option);
                            _focusNode.unfocus();
                          },
                          splashColor: const Color(0xFFE8F2FF),
                          highlightColor: const Color(0xFFF5F8FF),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20.0,
                              vertical: 16.0,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.business_rounded,
                                  color: Color(0xFF0BA7FF),
                                  size: 20,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    option,
                                    style: TextStyle(
                                      color: const Color(0xFF0A1931),
                                      fontSize: fontSize,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
