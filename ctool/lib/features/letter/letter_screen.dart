import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/common.dart';
import '../ads/ad_screen.dart';
import '../flow/flow_screen.dart';
import '../flow/standalone.dart';
import '../tools/panels.dart';
import 'letter_text.dart';
import 'look_card.dart';

/// Application letter and CV from one form. What is typed stays on the phone for next time.
class LetterScreen extends ConsumerStatefulWidget {
  const LetterScreen({super.key, this.entry = 'home'});

  final String entry;

  @override
  ConsumerState<LetterScreen> createState() => _LetterScreenState();
}

class _LetterScreenState extends ConsumerState<LetterScreen> {
  late final LetterProfile _p;
  final _v = Vacancy();
  final _opening = TextEditingController();
  final _body = TextEditingController();
  bool _edited = false;
  bool _cv = false;
  bool _busy = false;
  String? _signature;
  PickedFile? _photo;
  List<String> _signatures = const [];
  Timer? _save;

  Tool get _tool => toolById('job.letter')!;

  @override
  void initState() {
    super.initState();
    final raw = ref.read(settingsProvider).values['letter_profile'];
    Map<String, Object?>? json;
    if (raw != null && raw.isNotEmpty) {
      try {
        json = jsonDecode(raw) as Map<String, Object?>;
      } on FormatException catch (_) {
        // A damaged form is no reason to fail; start with an empty one.
      }
    }
    _p = LetterProfile(json);
    if (_p.school.isEmpty) _p.school.add(_blank());
    ref.read(analyticsProvider).log('tool_view', {'tool_id': _tool.id, 'entry': widget.entry});
    _loadSignatures();
  }

  static Map<String, String> _blank() => {'title': '', 'place': '', 'period': '', 'lines': ''};

  Future<void> _loadSignatures() async {
    final s = await ref.read(engineProvider).signatures();
    if (mounted) setState(() => _signatures = s.files);
  }

  @override
  void dispose() {
    if (_save?.isActive ?? false) {
      _save!.cancel();
      _store();
    }
    _opening.dispose();
    _body.dispose();
    super.dispose();
  }

  late final SettingsNotifier _settings = ref.read(settingsProvider.notifier);
  void _store() => _settings.set({'letter_profile': jsonEncode(_p.toJson())});

  void _changed([VoidCallback? edit]) {
    setState(() => edit?.call());
    _settings;
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 700), _store);
  }

  void _write() {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final t = writeLetter(_p, _v, english: english);
    _opening.text = t.opening;
    _body.text = t.body;
  }

  /// The names of required fields still empty.
  List<String> _missing(L10n l) => [
    if (_p['name'].isEmpty) l.ltName,
    if (_p['phone'].isEmpty) l.ltPhone,
    if (!_cv) ...[if (_v.company.trim().isEmpty) l.ltCompany, if (_v.position.trim().isEmpty) l.ltPosition],
  ];

  Future<void> _make() async {
    final l = L10n.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    if (LetterProfile.proLooks.contains(_cv ? _p.template : _p.style) && !await passAd(context, ref, _tool)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    _store();
    await runStandalone(
      context,
      ref,
      tool: _tool,
      job: _cv ? 'job.cv' : 'job.letter',
      options: _cv ? _cvOptions(l) : _letterOptions(l),
    );
    if (mounted) setState(() => _busy = false);
  }

  Map<String, Object?> _letterOptions(L10n l) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    if (!_edited) _write();
    final date = DateFormat.yMMMMd(english ? 'en' : 'id').format(DateTime.now());
    final bio = [
      for (final (k, v) in [
        (l.ltName, _p['name']),
        (l.ltBirth, _p['birth']),
        (l.ltEducation, _p['education']),
        (l.ltAddress, _p['address']),
        (l.ltPhone, _p['phone']),
        (l.ltEmail, _p['email']),
      ])
        if (v.isNotEmpty) [k, v],
    ];
    final paragraphs = _body.text.split(RegExp(r'\n\s*\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final extras = _p.attachments;
    return {
      'name': cleanName('Surat Lamaran ${_p['name']}'),
      'style': _p.style,
      'accent': _p.accent,
      'contacts': [
        for (final k in const ['phone', 'email', 'address'])
          if (_p[k].isNotEmpty) _p[k],
      ],
      'place_date': [if (_p['city'].isNotEmpty) _p['city'], date].join(', '),
      'head': [
        [
          english ? 'Subject' : 'Perihal',
          english ? 'Application for ${_v.position.trim()}' : 'Lamaran kerja sebagai ${_v.position.trim()}',
        ],
        if (extras.isNotEmpty)
          [english ? 'Enclosed' : 'Lampiran', english ? '${extras.length} documents' : '${extras.length} berkas'],
      ],
      'recipient': english
          ? 'To the Hiring Manager\n${_v.company.trim()}${_v.city.trim().isEmpty ? '' : '\n${_v.city.trim()}'}'
          : 'Yth. Bapak/Ibu Pimpinan HRD\n${_v.company.trim()}${_v.city.trim().isEmpty ? '' : '\ndi ${_v.city.trim()}'}',
      'blocks': [
        ..._opening.text.split('\n').where((e) => e.trim().isNotEmpty),
        bio,
        // The list of enclosures comes before the closing sentence, as is usual.
        ...paragraphs.take(math.max(0, paragraphs.length - 1)),
        if (extras.isNotEmpty)
          '${english ? 'Enclosed' : 'Berkas yang saya lampirkan'}:\n${[for (final (i, a) in extras.indexed) '${i + 1}. $a'].join('\n')}',
        if (paragraphs.isNotEmpty) paragraphs.last,
      ],
      'closing': english ? 'Yours faithfully,' : 'Hormat saya,',
      'sender': _p['name'],
      'signature': _signature ?? '',
    };
  }

  Map<String, Object?> _cvOptions(L10n l) {
    List<Map<String, Object?>> entries(List<Map<String, String>> list) => [
      for (final e in list)
        if ('${e['title']}${e['place']}'.trim().isNotEmpty)
          {
            'title': (e['title']!.trim().isEmpty ? e['place']! : e['title']!).trim(),
            'place': e['title']!.trim().isEmpty ? '' : e['place']!.trim(),
            'period': e['period']!.trim(),
            'lines': splitLines(e['lines']!),
          },
    ];
    final side = _p.template == 'side';
    final work = entries(_p.work), school = entries(_p.school), certs = splitLines(_p['certificates']);
    String listed(String v) => [
      for (final s in v.split(','))
        if (s.trim().isNotEmpty) s.trim(),
    ].join(side ? '\n' : ', ');
    return {
      'name': cleanName('CV ${_p['name']}'),
      'template': _p.template,
      'accent': _p.accent,
      'full_name': _p['name'],
      'headline': _p['headline'],
      'contact_title': l.ltContact,
      'contacts': [
        for (final k in const ['phone', 'email', 'address'])
          if (_p[k].isNotEmpty) _p[k],
      ],
      'photo': _photo?.path ?? '',
      'sections': [
        if (_p['summary'].isNotEmpty) {'title': l.ltSummary, 'text': _p['summary']},
        if (work.isNotEmpty) {'title': l.ltWork, 'items': work},
        if (school.isNotEmpty) {'title': l.ltSchool, 'items': school},
        if (_p['skills'].isNotEmpty) {'title': l.ltSkills, 'text': listed(_p['skills']), 'side': true},
        if (_p['languages'].isNotEmpty) {'title': l.ltLanguages, 'text': listed(_p['languages']), 'side': true},
        if (certs.isNotEmpty) {'title': l.ltCertificates.split(',').first, 'text': certs.join('\n')},
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final missing = _missing(l);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: Column(
          children: [
            FlowBar(tool: _tool, title: _tool.title(l)),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (on, label) in [(false, l.ltLetterTab), (true, l.ltCvTab)])
                            Choice(label: label, selected: _cv == on, color: _tool.color, onTap: () => setState(() => _cv = on)),
                        ],
                      ),
                      ..._about(l),
                      if (_cv) ..._cvFields(l) else ..._letterFields(l),
                      const SizedBox(height: 20),
                      Text(l.ltSaved, style: context.type.bodySmall),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              color: context.tone.card,
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (missing.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(l.ltNeed(missing.join(', ')), textAlign: TextAlign.center, style: context.type.labelMedium),
                    ),
                  BigButton(
                    label: _cv ? l.ltMakeCv : l.ltMakeLetter,
                    color: _tool.color,
                    badge: LetterProfile.proLooks.contains(_cv ? _p.template : _p.style)
                        ? const ProBadge(padding: EdgeInsets.only(left: 10))
                        : null,
                    busy: _busy,
                    onTap: missing.isEmpty ? _make : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String key, String label, {TextInputType? type, String? hint, int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: FormInput(
      key: ValueKey(key),
      value: _p.fields[key]!,
      label: label,
      hint: hint,
      type: type,
      lines: lines,
      onChanged: (v) => _changed(() => _p.fields[key] = v),
    ),
  );

  List<Widget> _about(L10n l) => [
    OptionGroup(
      label: l.ltSelf,
      child: Column(
        children: [
          _field('name', l.ltName, type: TextInputType.name),
          if (!_cv) _field('birth', l.ltBirth, hint: 'Bandung, 17 Agustus 2002'),
          _field('phone', l.ltPhone, type: TextInputType.phone),
          _field('email', l.ltEmail, type: TextInputType.emailAddress),
          _field('address', l.ltAddress, type: TextInputType.streetAddress, lines: 2),
          _field('headline', l.ltHeadline),
          if (!_cv) _field('education', l.ltEducation),
        ],
      ),
    ),
  ];

  List<Widget> _letterFields(L10n l) {
    Widget vacancy(String label, String value, void Function(String) set, {String? hint}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FormInput(key: ValueKey('v$label'), value: value, label: label, hint: hint, onChanged: (v) => setState(() => set(v))),
    );
    final attach = [l.apCv, l.apDiploma, l.apGrades, l.apId, l.apPhoto, l.apPolice, l.apCerts];
    return [
      OptionGroup(
        label: l.ltJob,
        child: Column(
          children: [
            vacancy(l.ltCompany, _v.company, (v) => _v.company = v),
            vacancy(l.ltCompanyCity, _v.city, (v) => _v.city = v),
            vacancy(l.ltPosition, _v.position, (v) => _v.position = v),
            vacancy(l.ltSource, _v.source, (v) => _v.source = v, hint: l.ltSourceHint),
            _field('city', l.ltCity),
          ],
        ),
      ),
      OptionGroup(
        label: l.ltTone,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (on, label) in [(false, l.ltFresh), (true, l.ltSkilled)])
              Choice(label: label, selected: _p.skilled == on, color: _tool.color, onTap: () => _changed(() => _p.skilled = on)),
          ],
        ),
      ),
      OptionGroup(
        label: l.ltAttach,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in attach)
              Choice(
                label: a,
                selected: _p.attachments.contains(a),
                color: _tool.color,
                onTap: () => _changed(() => _p.attachments.contains(a) ? _p.attachments.remove(a) : _p.attachments.add(a)),
              ),
          ],
        ),
      ),
      OptionGroup(
        label: l.ltText,
        child: !_edited
            ? BigButton(
                label: l.ltText,
                icon: Icons.edit_rounded,
                color: context.tone.card,
                textColor: context.tone.text,
                onTap: () => setState(() {
                  _write();
                  _edited = true;
                }),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _opening,
                    minLines: 3,
                    maxLines: 8,
                    decoration: InputDecoration(labelText: l.ltOpening),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _body,
                    minLines: 6,
                    maxLines: 18,
                    decoration: InputDecoration(labelText: l.ltBody),
                  ),
                  TextButton.icon(onPressed: _write, icon: const Icon(Icons.refresh_rounded), label: Text(l.ltRewrite)),
                ],
              ),
      ),
      _looks(l, _p.style, (v) => _p.style = v, [('plain', l.ltLetterPlain, l.ltLetterPlainHint), ('modern', l.ltModern, l.ltModernHint)]),
      if (_p.style == 'modern') _accents(l),
      OptionGroup(
        label: l.ltSign,
        child: _signatures.isEmpty
            ? Text(l.ltSignHint, style: context.type.bodySmall)
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Choice(
                    label: l.ltSignNone,
                    selected: _signature == null,
                    color: _tool.color,
                    onTap: () => setState(() => _signature = null),
                  ),
                  for (final (i, s) in _signatures.indexed)
                    Squish(
                      color: Colors.white,
                      radius: 14,
                      selected: _signature == s,
                      label: l.sgAdd(i + 1),
                      border: BorderSide(
                        color: _signature == s ? _tool.color : context.tone.line,
                        width: _signature == s ? 4 : 1.5,
                      ),
                      onTap: () => setState(() => _signature = s),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: SizedBox(width: 96, height: 40, child: Image.file(File(s), fit: BoxFit.contain)),
                      ),
                    ),
                ],
              ),
      ),
    ];
  }

  List<Widget> _cvFields(L10n l) => [
    OptionGroup(
      label: l.ltSummary,
      child: _field('summary', l.ltSummary, hint: l.ltSummaryHint, lines: 4),
    ),
    _entriesGroup(l.ltWork, _p.work, l.ltRole, l.ltPlace, l.ltDuties, l),
    _entriesGroup(l.ltSchool, _p.school, l.ltMajor, l.ltSchoolName, l.ltNotes, l),
    OptionGroup(
      label: l.ltSkills,
      child: Column(
        children: [
          _field('skills', l.ltSkills, hint: l.ltSkillsHint, lines: 2),
          _field('languages', l.ltLanguages, hint: l.ltSkillsHint),
          _field('certificates', l.ltCertificates, lines: 3),
        ],
      ),
    ),
    OptionGroup(
      label: l.ltPhoto,
      child: Row(
        children: [
          if (_photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 60, height: 80, child: Preview(_photo!.path, width: 200)),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: BigButton(
              label: _photo == null ? l.ltPhotoAdd : l.ltPhotoRemove,
              icon: _photo == null ? Icons.add_photo_alternate_rounded : Icons.close_rounded,
              color: context.tone.card,
              textColor: context.tone.text,
              onTap: () async {
                if (_photo != null) return setState(() => _photo = null);
                try {
                  final picked = await ref.read(engineProvider).pickImages(multiple: false);
                  if (mounted && picked.isNotEmpty && picked.single.error == null) setState(() => _photo = picked.single);
                } on EngineError catch (e) {
                  if (mounted) toast(context, e.message(l));
                }
              },
            ),
          ),
        ],
      ),
    ),
    _looks(l, _p.template, (v) => _p.template = v, [
      ('plain', l.ltPlain, l.ltPlainHint),
      ('side', l.ltSide, l.ltSideHint),
      ('band', l.ltBand, l.ltBandHint),
      ('timeline', l.ltTimeline, l.ltTimelineHint),
      ('classic', l.ltClassic, l.ltClassicHint),
    ]),
    if (_p.template != 'classic') _accents(l),
  ];

  Widget _looks(L10n l, String chosen, void Function(String) pick, List<(String, String, String)> looks) => OptionGroup(
    label: l.ltLook,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final across = largeText(context) ? 2 : (box.maxWidth / 104).floor().clamp(2, 5);
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (v, label, _) in looks)
                  SizedBox(
                    width: (box.maxWidth - 10 * (across - 1)) / across,
                    child: LookCard(
                      look: v,
                      label: label,
                      accent: Color(_p.accent),
                      pro: LetterProfile.proLooks.contains(v),
                      selected: chosen == v,
                      onTap: () => _changed(() => pick(v)),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Text(looks.firstWhere((e) => e.$1 == chosen).$3, style: context.type.bodySmall),
      ],
    ),
  );

  Widget _accents(L10n l) => OptionGroup(
    label: l.ltAccent,
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (c, name) in [
          (Hue.sky, l.colorBlue),
          (Hue.leaf, l.colorGreen),
          (Hue.sun, l.colorYellow),
          (Hue.pink, l.colorPink),
          (const Color(0xFFD9DCE6), l.colorGrey),
        ])
          Swatch(
            label: l.bgColor(name),
            selected: _p.accent == c.toARGB32(),
            onTap: () => _changed(() => _p.accent = c.toARGB32()),
            child: ColoredBox(color: c),
          ),
      ],
    ),
  );

  Widget _entriesGroup(String title, List<Map<String, String>> list, String first, String second, String lines, L10n l) =>
      OptionGroup(
        label: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in list)
              Container(
                key: ObjectKey(e),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    for (final (k, label, hint, n) in [
                      ('title', first, null, 1),
                      ('place', second, null, 1),
                      ('period', l.ltPeriod, l.ltPeriodHint, 1),
                      ('lines', lines, null, 3),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FormInput(
                          value: e[k]!,
                          label: label,
                          hint: hint,
                          lines: n,
                          onChanged: (v) => _changed(() => e[k] = v),
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: context.tone.danger),
                        onPressed: () => _changed(() => list.remove(e)),
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        label: Text(l.ltRemoveItem),
                      ),
                    ),
                  ],
                ),
              ),
            TextButton.icon(
              onPressed: () => _changed(() => list.add(_blank())),
              icon: const Icon(Icons.add_rounded),
              label: Text('${l.ltAddItem} ${title.toLowerCase()}'),
            ),
          ],
        ),
      );
}

/// A field that owns its controller, so long forms need no list of them.
class FormInput extends StatefulWidget {
  const FormInput({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.hint,
    this.type,
    this.lines = 1,
  });

  final String value, label;
  final String? hint;
  final TextInputType? type;
  final int lines;
  final ValueChanged<String> onChanged;

  @override
  State<FormInput> createState() => _FormInputState();
}

class _FormInputState extends State<FormInput> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.type,
    textCapitalization: widget.type == TextInputType.emailAddress ? TextCapitalization.none : TextCapitalization.sentences,
    minLines: widget.lines > 1 ? 2 : 1,
    maxLines: widget.lines > 1 ? widget.lines + 3 : 1,
    onChanged: widget.onChanged,
    decoration: InputDecoration(labelText: widget.label, hintText: widget.hint, hintMaxLines: 2),
  );
}
