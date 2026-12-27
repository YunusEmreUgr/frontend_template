import 'package:flutter/material.dart';

enum FieldType { text, multiline, number, money, toggle, date, select, relation, image, url }
enum ListStyle { list, grid, feed }

class FieldSpec {
  const FieldSpec(this.name, this.label, this.type, {this.required = false, this.max, this.min, this.options = const {}, this.to, this.filter = false, this.initial});
  final String name;
  final String label;
  final FieldType type;
  final bool required;
  final int? max;
  final num? min;

  /// Deger -> gorunen ad
  final Map<String, String> options;

  /// Iliskili modulun anahtari
  final String? to;
  final bool filter;
  final Object? initial;
}

class ModuleSpec {
  const ModuleSpec({required this.key, required this.title, required this.singular, required this.icon, required this.fields, required this.titleField,
      this.subtitleField, this.imageField, this.trailingField, this.style = ListStyle.list, this.canWrite = false, this.showInNav = true, this.sort});
  final String key;
  final String title;
  final String singular;
  final IconData icon;
  final List<FieldSpec> fields;
  final String titleField;
  final String? subtitleField;
  final String? imageField;
  final String? trailingField;
  final ListStyle style;

  /// Kullanici ekleyip degistirebilir mi? Asil yetki kontrolu her zaman sunucudadir.
  final bool canWrite;
  final bool showInNav;
  final String? sort;

  FieldSpec? field(String? name) => fields.where((f) => f.name == name).firstOrNull;
}

/// Yeni modul icin buraya bir kayit eklemek yeterlidir; liste, detay ve form ekranlari hazir gelir.
/// key degeri API yolu ile aynidir: /api/v1/{key}
const modules = [
  ModuleSpec(
    key: 'products', title: 'Ürünler', singular: 'Ürün', icon: Icons.inventory_2_outlined, style: ListStyle.grid,
    titleField: 'name', subtitleField: 'categoryId', imageField: 'imageUrl', trailingField: 'price',
    fields: [
      FieldSpec('name', 'Ad', FieldType.text, required: true, max: 200),
      FieldSpec('imageUrl', 'Görsel', FieldType.image),
      FieldSpec('price', 'Fiyat', FieldType.money, required: true, min: 0),
      FieldSpec('stock', 'Stok', FieldType.number, required: true, min: 0),
      FieldSpec('categoryId', 'Kategori', FieldType.relation, required: true, to: 'categories', filter: true),
      FieldSpec('description', 'Açıklama', FieldType.multiline, max: 2000),
    ],
  ),
  ModuleSpec(
    key: 'categories', title: 'Kategoriler', singular: 'Kategori', icon: Icons.sell_outlined, titleField: 'name', showInNav: false, sort: 'name',
    fields: [FieldSpec('name', 'Ad', FieldType.text, required: true, max: 120)],
  ),
  ModuleSpec(
    key: 'notes', title: 'Notlar', singular: 'Not', icon: Icons.sticky_note_2_outlined, canWrite: true,
    titleField: 'title', subtitleField: 'content', trailingField: 'dueDate',
    fields: [
      FieldSpec('title', 'Başlık', FieldType.text, required: true, max: 200),
      FieldSpec('content', 'İçerik', FieldType.multiline, max: 2000),
      FieldSpec('priority', 'Öncelik', FieldType.select, required: true, initial: 'normal', filter: true, options: {'low': 'Düşük', 'normal': 'Normal', 'high': 'Yüksek'}),
      FieldSpec('dueDate', 'Son tarih', FieldType.date),
      FieldSpec('done', 'Tamamlandı', FieldType.toggle),
    ],
  ),
];

ModuleSpec moduleOf(String key) => modules.firstWhere((m) => m.key == key);
