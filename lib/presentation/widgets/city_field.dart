import 'package:material_ui/material_ui.dart';

/// A text field that suggests cities and only accepts one of them.
class CityField extends StatefulWidget {
  const CityField({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.icon,
    required this.cities,
    required this.selected,
    required this.onChanged,
    this.errorText,
  });

  final String label;

  /// Read aloud instead of [label], which is too short without its icon.
  final String semanticLabel;

  final IconData icon;
  final List<String> cities;

  /// The chosen city, or null while the text is not a known city.
  final String? selected;

  /// Called with null when the text no longer names a city, so an earlier
  /// choice can never be searched while something else is shown.
  final ValueChanged<String?> onChanged;

  final String? errorText;

  @override
  State<CityField> createState() => _CityFieldState();
}

class _CityFieldState extends State<CityField> {
  late final _controller = TextEditingController(text: widget.selected);
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(CityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.cities, oldWidget.cities)) {
      // After a refresh, the same text can name a city that was unknown before.
      // Later, because the parent cannot be changed while it is building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onTextChanged();
      });
    }
    // The carousel can choose the city as well. Text that already names the
    // city is left alone, so it does not change while the user is typing.
    final selected = widget.selected;
    if (selected != null &&
        selected != oldWidget.selected &&
        _cityNamed(_controller.text) != selected) {
      _controller.text = selected;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final city = _cityNamed(_controller.text);
    if (city != widget.selected) widget.onChanged(city);
  }

  void _onFocusChanged() {
    final selected = widget.selected;
    if (!_focusNode.hasFocus && selected != null) {
      // Replaces "london " with the name as the data spells it.
      _controller.text = selected;
    }
    // Whether to show the "unknown city" message depends on the focus.
    setState(() {});
  }

  /// The city that [text] names, preferring the exact spelling in case two
  /// names differ only in upper and lower case.
  String? _cityNamed(String text) {
    if (widget.cities.contains(text)) return text;
    final query = _normalise(text);
    for (final city in widget.cities) {
      if (_normalise(city) == query) return city;
    }
    return null;
  }

  Iterable<String> _suggestionsFor(TextEditingValue value) {
    final query = _normalise(value.text);
    // First, because submitting picks the first suggestion. Another city can
    // differ from it only in upper and lower case.
    final named = _cityNamed(value.text);
    bool startsWithQuery(String city) => _normalise(city).startsWith(query);
    final matches = widget.cities.where(
      (city) => city != named && _normalise(city).contains(query),
    );
    return [
      ?named,
      ...matches.where(startsWithQuery),
      ...matches.where((city) => !startsWithQuery(city)),
    ];
  }

  String _normalise(String text) => text.trim().toLowerCase();

  /// Text that matches nothing is explained at once, where the suggestions
  /// would be. An incomplete name is only explained after leaving the field,
  /// because while typing every name is incomplete at first.
  String? get _unknownCityText {
    final query = _normalise(_controller.text);
    if (query.isEmpty || widget.selected != null) return null;
    if (!widget.cities.any((city) => _normalise(city).contains(query))) {
      return 'No such city';
    }
    return _focusNode.hasFocus ? null : 'Choose a city from the list';
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      textEditingController: _controller,
      focusNode: _focusNode,
      optionsBuilder: _suggestionsFor,
      onSelected: (_) => _focusNode.unfocus(),
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
        // Rebuilt for every change of the text, which decides about the message
        // and the clear button.
        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) => TextField(
            controller: controller,
            focusNode: focusNode,
            autocorrect: false,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            // Submitting picks the highlighted suggestion. In an empty field
            // that would choose a city the user never asked for.
            onSubmitted: (text) {
              if (text.trim().isNotEmpty) onSubmitted();
            },
            decoration: InputDecoration(
              label: Text(widget.label, semanticsLabel: widget.semanticLabel),
              hintText: 'Choose a city',
              prefixIcon: Icon(widget.icon),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      // Names the field, because there are two such buttons.
                      tooltip: 'Clear ${widget.semanticLabel.toLowerCase()}',
                      icon: const Icon(Icons.close),
                      onPressed: controller.clear,
                    ),
              errorText: widget.errorText ?? _unknownCityText,
            ),
          ),
        );
      },
    );
  }
}
