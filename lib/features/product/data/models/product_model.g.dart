// GENERATED CODE - MAINTAINED WITH BACKWARD COMPATIBILITY FOR OLD RECORDS

part of 'product_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ProductModelAdapter extends TypeAdapter<ProductModel> {
  @override
  final int typeId = 0;

  @override
  ProductModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProductModel(
      id: fields[0] as String,
      name: fields[1] as String,
      barcode: (fields[2] as String?) ?? '',
      price: (fields[3] as num?)?.toDouble() ?? 0.0,
      stock: (fields[4] as num?)?.toDouble() ?? 0.0,
      costPrice: (fields[5] as num?)?.toDouble() ?? 0.0,
      unit: (fields[6] as String?) ?? ProductUnit.piece,
      isQuickItem: (fields[7] as bool?) ?? false,
      imageUrl: (fields[8] as String?) ?? '',
    );
  }

  @override
  void write(BinaryWriter writer, ProductModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.barcode)
      ..writeByte(3)
      ..write(obj.price)
      ..writeByte(4)
      ..write(obj.stock)
      ..writeByte(5)
      ..write(obj.costPrice)
      ..writeByte(6)
      ..write(obj.unit)
      ..writeByte(7)
      ..write(obj.isQuickItem)
      ..writeByte(8)
      ..write(obj.imageUrl);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
