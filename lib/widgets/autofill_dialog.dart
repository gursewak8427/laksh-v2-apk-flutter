import 'package:flutter/material.dart';

class AutofillDialog extends StatefulWidget {
  final List<String> suggestions;
  final String fieldLabel;
  final bool isLoading;
  final Future<List<String>> Function()? onRefetch;

  const AutofillDialog({
    super.key,
    required this.suggestions,
    required this.fieldLabel,
    this.isLoading = false,
    this.onRefetch,
  });

  @override
  State<AutofillDialog> createState() => _AutofillDialogState();

  static Future<String?> show(
    BuildContext context, {
    required List<String> suggestions,
    required String fieldLabel,
    bool isLoading = false,
    Future<List<String>> Function()? onRefetch,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => AutofillDialog(
        suggestions: suggestions,
        fieldLabel: fieldLabel,
        isLoading: isLoading,
        onRefetch: onRefetch,
      ),
    );
  }
}

class _AutofillDialogState extends State<AutofillDialog> {
  List<String> _currentSuggestions = [];
  bool _isRefetching = false;

  @override
  void initState() {
    super.initState();
    _currentSuggestions = widget.suggestions;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 400),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 20,
                      color: Colors.green.shade600,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.isLoading || _isRefetching
                          ? 'Loading suggestions...'
                          : 'Suggestions for "${widget.fieldLabel}"',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            if (widget.onRefetch != null && !widget.isLoading && !_isRefetching)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Refetch Suggestions'),
                    onPressed: _isRefetching ? null : () async {
                      setState(() {
                        _isRefetching = true;
                      });
                      try {
                        final newSuggestions = await widget.onRefetch!();
                        setState(() {
                          _currentSuggestions = newSuggestions;
                          _isRefetching = false;
                        });
                      } catch (e) {
                        setState(() {
                          _isRefetching = false;
                        });
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Flexible(
              child: widget.isLoading || _isRefetching
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : _currentSuggestions.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No suggestions available',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _currentSuggestions.length,
                          itemBuilder: (context, index) {
                            final suggestion = _currentSuggestions[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.of(context).pop(suggestion);
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey.shade200),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle_outline,
                                          size: 18,
                                          color: Colors.green.shade600,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            suggestion,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          Icons.arrow_forward_ios,
                                          size: 14,
                                          color: Colors.grey.shade400,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
