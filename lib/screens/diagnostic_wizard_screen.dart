import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/storage_service.dart';
import '../services/voice_alert_service.dart';
import '../services/rating_service.dart';

class DiagnosticWizardScreen extends StatefulWidget {
  final bool isAr;
  const DiagnosticWizardScreen({super.key, required this.isAr});

  @override
  State<DiagnosticWizardScreen> createState() => _DiagnosticWizardScreenState();
}

class _DiagnosticWizardScreenState extends State<DiagnosticWizardScreen> {
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _textController = TextEditingController();

  List<dynamic> _allIssues = [];
  Map<String, dynamic>? _matchedIssue;
  int _questionIndex = 0;
  bool _showResult = false;
  bool _isListening = false;
  String _selectedCountry = 'SA';

  @override
  void initState() {
    super.initState();
    _loadDbAndCountry();
  }

  Future<void> _loadDbAndCountry() async {
    final rawJson = await rootBundle.loadString('assets/diagnostics_db.json');
    final country = await StorageService.getCountryCode();
    setState(() {
      _allIssues = jsonDecode(rawJson);
      _selectedCountry = country;
    });
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      _analyzeSymptom(_textController.text);
      return;
    }

    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        localeId: widget.isAr ? 'ar_SA' : 'en_US',
        onResult: (result) {
          setState(() {
            _textController.text = result.recognizedWords;
          });
          if (result.finalResult) {
            setState(() => _isListening = false);
            _analyzeSymptom(result.recognizedWords);
          }
        },
      );
    }
  }

  void _analyzeSymptom(String input) {
    final query = input.toLowerCase();
    for (var issue in _allIssues) {
      final List keywords = issue['keywords'];
      if (keywords.any((kw) => query.contains(kw.toString().toLowerCase()))) {
        setState(() {
          _matchedIssue = issue;
          _questionIndex = 0;
          _showResult = false;
        });
        return;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.isAr
            ? 'لم نجد تطابقاً مباشراً، اختر من القائمة السريعة بالأسفل'
            : 'No direct match found, please select from the quick categories below'),
      ),
    );
  }

  Future<void> _answerQuestion(bool isYes) async {
    final questions = widget.isAr
        ? _matchedIssue!['questions_ar'] as List
        : _matchedIssue!['questions_en'] as List;

    if (!isYes) {
      setState(() {
        _matchedIssue = null;
        _showResult = false;
      });
      return;
    }

    if (_questionIndex + 1 < questions.length) {
      setState(() => _questionIndex++);
    } else {
      setState(() => _showResult = true);
      await VoiceAlertService.triggerVoiceAlert(
        id: 777,
        titleAr: 'نتيجة الفحص المبدئي',
        titleEn: 'Diagnostic Result',
        bodyAr: _matchedIssue!['diagnosis_ar'],
        bodyEn: _matchedIssue!['diagnosis_en'],
        spokenAr: _matchedIssue!['spoken_ar'],
        spokenEn: _matchedIssue!['spoken_en'],
        isUrgent: _matchedIssue!['severity'] == 'critical',
      );
      if (mounted) {
        await RatingService.recordPositiveInteraction(context, triggerImmediately: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isAr ? 'المشخص الذكي للأعطال' : 'Smart Fault Assistant'),
          actions: [
            DropdownButton<String>(
              value: _selectedCountry,
              dropdownColor: const Color(0xFF16161C),
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'SA', child: Text('🇸🇦 SA')),
                DropdownMenuItem(value: 'EG', child: Text('🇪🇬 EG')),
                DropdownMenuItem(value: 'AE', child: Text('🇦🇪 AE')),
                DropdownMenuItem(value: 'KW', child: Text('🇰🇼 KW')),
                DropdownMenuItem(value: 'QA', child: Text('🇶🇦 QA')),
                DropdownMenuItem(value: 'JO', child: Text('🇯🇴 JO')),
              ],
              onChanged: (val) async {
                if (val != null) {
                  await StorageService.setCountryCode(val);
                  setState(() => _selectedCountry = val);
                }
              },
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: _showResult
              ? _buildResultCard()
              : (_matchedIssue != null ? _buildQuestionStep() : _buildInputStep()),
        ),
      ),
    );
  }

  Widget _buildInputStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.isAr
              ? 'تحدث عن مشكلة السيارة أو اكتبها:'
              : 'Speak or type your car symptom:',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _textController,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: widget.isAr
                ? 'مثال: صوت طقطقة عند لف الدركسيون، أو حرارة السيارة مرتفعة...'
                : 'e.g., clicking noise when turning, or engine overheating...',
            filled: true,
            fillColor: const Color(0xFF16161C),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isListening ? Colors.green : const Color(0xFFE50914),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _toggleListening,
                icon: Icon(_isListening ? Icons.stop : Icons.mic, color: Colors.white),
                label: Text(
                  _isListening
                      ? (widget.isAr ? 'جاري الاستماع...' : 'Listening...')
                      : (widget.isAr ? 'تحدث الآن' : 'Speak Now'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4AF37),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              ),
              onPressed: () => _analyzeSymptom(_textController.text),
              child: Text(
                widget.isAr ? 'فحص' : 'Analyze',
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          widget.isAr ? 'أو اختر العرض مباشرة:' : 'Or select a symptom directly:',
          style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.builder(
            itemCount: _allIssues.length,
            itemBuilder: (ctx, i) {
              final issue = _allIssues[i];
              return Card(
                color: const Color(0xFF16161C),
                child: ListTile(
                  title: Text(widget.isAr ? issue['category_ar'] : issue['category_en']),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => setState(() {
                    _matchedIssue = issue;
                    _questionIndex = 0;
                  }),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionStep() {
    final questions = widget.isAr
        ? _matchedIssue!['questions_ar'] as List
        : _matchedIssue!['questions_en'] as List;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF16161C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD4AF37)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.isAr
                ? 'سؤال ${_questionIndex + 1} من ${questions.length}'
                : 'Question ${_questionIndex + 1} of ${questions.length}',
            style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            questions[_questionIndex],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, height: 1.5),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
                  onPressed: () => _answerQuestion(true),
                  child: Text(widget.isAr ? 'نعم' : 'Yes', style: const TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _answerQuestion(false),
                  child: Text(widget.isAr ? 'لا' : 'No', style: const TextStyle(color: Colors.white70)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final isCritical = _matchedIssue!['severity'] == 'critical';
    final diagnosis = widget.isAr ? _matchedIssue!['diagnosis_ar'] : _matchedIssue!['diagnosis_en'];
    final solution = widget.isAr ? _matchedIssue!['solution_ar'] : _matchedIssue!['solution_en'];
    final cost = _matchedIssue!['costs'][_selectedCountry][widget.isAr ? 'ar' : 'en'];

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF16161C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isCritical ? const Color(0xFFE50914) : const Color(0xFFD4AF37), width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCritical ? Icons.warning_amber_rounded : Icons.build_circle,
                  color: isCritical ? const Color(0xFFE50914) : const Color(0xFFD4AF37),
                  size: 32,
                ),
                const SizedBox(width: 10),
                Text(
                  widget.isAr ? 'السبب المتوقع للعطل:' : 'Expected Cause:',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(diagnosis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.4)),
            const Divider(color: Colors.white12, height: 24),
            Text(
              widget.isAr ? 'الحلول والخطوات المقترحة:' : 'Recommended Solutions:',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
            ),
            const SizedBox(height: 8),
            Text(solution, style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.6)),
            const Divider(color: Colors.white12, height: 24),
            Text(
              widget.isAr ? 'التكلفة المتوقعة في بلدك:' : 'Estimated Local Repair Cost:',
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              cost,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.greenAccent),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
                onPressed: () {
                  setState(() {
                    _matchedIssue = null;
                    _showResult = false;
                    _textController.clear();
                  });
                },
                child: Text(
                  widget.isAr ? 'فحص مشكلة أخرى' : 'Diagnose Another Issue',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
