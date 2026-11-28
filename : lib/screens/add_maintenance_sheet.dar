import 'package:flutter/material.dart';
import '../models/maintenance_item.dart';

class AddMaintenanceSheet extends StatefulWidget {
  final int currentKm;
  final bool isAr;
  final Function(MaintenanceItem) onAdd;

  const AddMaintenanceSheet({
    super.key,
    required this.currentKm,
    required this.isAr,
    required this.onAdd,
  });

  @override
  State<AddMaintenanceSheet> createState() => _AddMaintenanceSheetState();
}

class _AddMaintenanceSheetState extends State<AddMaintenanceSheet> {
  final _nameArCtrl = TextEditingController();
  final _nameEnCtrl = TextEditingController();
  final _kmCtrl = TextEditingController(text: '10000');
  final _daysCtrl = TextEditingController(text: '180');

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: widget.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isAr ? 'إضافة موعد صيانة جديد' : 'Add Custom Maintenance',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameArCtrl,
              decoration: InputDecoration(
                labelText: widget.isAr ? 'اسم القطعة بالعربية (مثال: زيت الجير)' : 'Part Name (Arabic)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameEnCtrl,
              decoration: InputDecoration(
                labelText: widget.isAr ? 'الاسم بالإنجليزية للنطق الصوتي (مثال: Transmission oil)' : 'Part Name (English for Voice)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _kmCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: widget.isAr ? 'تتكرر كل (كم)' : 'Interval (km)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _daysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: widget.isAr ? 'أو كل (يوم)' : 'Or Every (days)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE50914),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  if (_nameArCtrl.text.trim().isEmpty) return;
                  final newItem = MaintenanceItem(
                    id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
                    name: _nameArCtrl.text.trim(),
                    spokenNameEn: _nameEnCtrl.text.trim().isEmpty ? 'car part' : _nameEnCtrl.text.trim(),
                    lastServiceKm: widget.currentKm,
                    intervalKm: int.tryParse(_kmCtrl.text) ?? 10000,
                    lastServiceDate: DateTime.now(),
                    intervalDays: int.tryParse(_daysCtrl.text) ?? 180,
                  );
                  widget.onAdd(newItem);
                  Navigator.pop(context);
                },
                child: Text(
                  widget.isAr ? 'حفظ الصيانة' : 'Save Maintenance',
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
