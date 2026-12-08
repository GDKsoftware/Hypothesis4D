unit Hypothesis.Generators.Collections;

interface

uses
  System.SysUtils,
  System.Rtti,
  System.TypInfo,
  Spring.Collections,
  Hypothesis.Generators.Interfaces;

type
  TDictionaryEntry = TPair<TValue, TValue>;

  TCollectionGenerator = class abstract(TInterfacedObject)
  private
    FMinCount: Integer;
    FMaxCount: Integer;

    procedure GuardCounts;

  protected
    class function UnsupportedElementType(const ElementTypeInfo: PTypeInfo): ENotSupportedException;

    function RandomCount: Integer;
    function GenerateElements(const ElementGenerator: IValueGenerator): IList<TValue>;
    function ShrinkElements(const Elements: IList<TValue>; const ElementGenerator: IValueGenerator): IList<IList<TValue>>;
    function ShorterLists<T>(const Items: IList<T>): IList<IList<T>>;
    function Prefix<T>(const Items: IList<T>; const Count: Integer): IList<T>;
    function ReplacedElementLists(const Elements: IList<TValue>; const ElementGenerator: IValueGenerator): IList<IList<TValue>>;

    property MinCount: Integer read FMinCount;

  public
    constructor Create(const MinCount: Integer; const MaxCount: Integer);
  end;

  TArrayGenerator = class(TCollectionGenerator, IValueGenerator)
  private
    FElementGenerator: IValueGenerator;
    FArrayTypeInfo: PTypeInfo;

    class function ArrayTypeFor(const ElementTypeInfo: PTypeInfo): PTypeInfo;

    function ToArrayValue(const Elements: IList<TValue>): TValue;
    function ElementsOf(const Value: TValue): IList<TValue>;

  public
    constructor Create(const MinCount: Integer; const MaxCount: Integer;
                       const ElementGenerator: IValueGenerator;
                       const ElementTypeInfo: PTypeInfo);
    constructor CreateForArrayType(const MinCount: Integer; const MaxCount: Integer;
                                   const ArrayTypeInfo: PTypeInfo;
                                   const ElementGenerator: IValueGenerator);

    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

  TListGenerator = class(TCollectionGenerator, IValueGenerator)
  private
    FElementGenerator: IValueGenerator;
    FElementTypeInfo: PTypeInfo;

    function ToListValue(const Elements: IList<TValue>): TValue;
    function ElementsOf(const Value: TValue): IList<TValue>;

  public
    constructor Create(const MinCount: Integer; const MaxCount: Integer;
                       const ElementGenerator: IValueGenerator;
                       const ElementTypeInfo: PTypeInfo);

    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

  TDictionaryGenerator = class(TCollectionGenerator, IValueGenerator)
  private
    FKeyGenerator: IValueGenerator;
    FValueGenerator: IValueGenerator;
    FKeyTypeInfo: PTypeInfo;
    FValueTypeInfo: PTypeInfo;

    class function ContainsKey(const Entries: IList<TDictionaryEntry>; const Key: TValue): Boolean;

    function GenerateEntries: IList<TDictionaryEntry>;
    procedure AddKeyShrinks(const Candidates: IList<TValue>; const Entries: IList<TDictionaryEntry>; const Index: Integer);
    procedure AddValueShrinks(const Candidates: IList<TValue>; const Entries: IList<TDictionaryEntry>; const Index: Integer);
    function ToDictionaryValue(const Entries: IList<TDictionaryEntry>): TValue;
    function EntriesOf(const Value: TValue): IList<TDictionaryEntry>;
    function UnsupportedCombination: ENotSupportedException;

  public
    constructor Create(const MinCount: Integer; const MaxCount: Integer;
                       const KeyGenerator: IValueGenerator;
                       const ValueGenerator: IValueGenerator;
                       const KeyTypeInfo: PTypeInfo;
                       const ValueTypeInfo: PTypeInfo);

    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

implementation

uses
  Spring;

const
  IntegerKinds = [tkInteger, tkInt64];
  StringKinds = [tkUString, tkString, tkWString, tkLString];
  MaxDuplicateKeysInARow = 100;

resourcestring
  InvalidCounts = 'Collection size range is invalid: MinCount (%d) must be at least 0 and at most MaxCount (%d)';
  UnsupportedElementTypeMessage = 'Unsupported element type for collection generation: %s';
  UnsupportedDictionaryTypes = 'Unsupported type combination for dictionary generation: key %s, value %s';
  NotEnoughUniqueKeys = 'The key generator produced only %d unique keys before %d duplicates in a row; ' +
                         'the dictionary needs at least MinCount (%d) entries';

{ TCollectionGenerator }

class function TCollectionGenerator.UnsupportedElementType(const ElementTypeInfo: PTypeInfo): ENotSupportedException;
begin
  const TypeName = GetTypeName(ElementTypeInfo);
  Result := ENotSupportedException.CreateFmt(UnsupportedElementTypeMessage, [TypeName]);
end;

constructor TCollectionGenerator.Create(const MinCount: Integer; const MaxCount: Integer);
begin
  inherited Create;
  FMinCount := MinCount;
  FMaxCount := MaxCount;
  GuardCounts;
end;

procedure TCollectionGenerator.GuardCounts;
begin
  const IsValid = ((FMinCount >= 0) and (FMinCount <= FMaxCount));
  if not IsValid then
    raise EArgumentOutOfRangeException.CreateFmt(InvalidCounts, [FMinCount, FMaxCount]);
end;

function TCollectionGenerator.RandomCount: Integer;
begin
  Result := FMinCount + Random(FMaxCount - FMinCount + 1);
end;

function TCollectionGenerator.GenerateElements(const ElementGenerator: IValueGenerator): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  for var Iteration := 1 to RandomCount do
  begin
    const Element = ElementGenerator.GenerateValue;
    Result.Add(Element);
  end;
end;

function TCollectionGenerator.ShrinkElements(const Elements: IList<TValue>; const ElementGenerator: IValueGenerator): IList<IList<TValue>>;
begin
  Result := ShorterLists<TValue>(Elements);
  const Replaced = ReplacedElementLists(Elements, ElementGenerator);
  Result.AddRange(Replaced);
end;

function TCollectionGenerator.ShorterLists<T>(const Items: IList<T>): IList<IList<T>>;
begin
  Result := TCollections.CreateList<IList<T>>;
  const CanRemove = (Items.Count > FMinCount);
  if not CanRemove then
    Exit;

  Result.Add(Prefix<T>(Items, FMinCount));

  const HalfCount = (Items.Count + FMinCount) div 2;
  const IsHalfBetween = ((HalfCount > FMinCount) and (HalfCount < Items.Count));
  if IsHalfBetween then
    Result.Add(Prefix<T>(Items, HalfCount));

  for var Index := 0 to Items.Count - 1 do
  begin
    const Shorter = TCollections.CreateList<T>(Items);
    Shorter.Delete(Index);
    Result.Add(Shorter);
  end;
end;

function TCollectionGenerator.Prefix<T>(const Items: IList<T>; const Count: Integer): IList<T>;
begin
  const FirstItems = Items.Take(Count);
  Result := TCollections.CreateList<T>(FirstItems);
end;

function TCollectionGenerator.ReplacedElementLists(const Elements: IList<TValue>; const ElementGenerator: IValueGenerator): IList<IList<TValue>>;
begin
  Result := TCollections.CreateList<IList<TValue>>;
  for var Index := 0 to Elements.Count - 1 do
  begin
    const Candidates = ElementGenerator.Shrink(Elements[Index]);
    for var Candidate in Candidates do
    begin
      const Replaced = TCollections.CreateList<TValue>(Elements);
      Replaced[Index] := Candidate;
      Result.Add(Replaced);
    end;
  end;
end;

{ TArrayGenerator }

class function TArrayGenerator.ArrayTypeFor(const ElementTypeInfo: PTypeInfo): PTypeInfo;
begin
  const IsBoolean = (ElementTypeInfo = TypeInfo(Boolean));
  if IsBoolean then
    Exit(TypeInfo(TArray<Boolean>));

  case ElementTypeInfo.Kind of
    tkInteger, tkInt64                        : Result := TypeInfo(TArray<Int64>);
    tkUString, tkString, tkWString, tkLString : Result := TypeInfo(TArray<string>);
    tkFloat                                   : Result := TypeInfo(TArray<Double>);
  else
    raise UnsupportedElementType(ElementTypeInfo);
  end;
end;

constructor TArrayGenerator.Create(const MinCount: Integer; const MaxCount: Integer;
                                   const ElementGenerator: IValueGenerator;
                                   const ElementTypeInfo: PTypeInfo);
begin
  const ArrayTypeInfo = ArrayTypeFor(ElementTypeInfo);
  CreateForArrayType(MinCount, MaxCount, ArrayTypeInfo, ElementGenerator);
end;

constructor TArrayGenerator.CreateForArrayType(const MinCount: Integer; const MaxCount: Integer;
                                               const ArrayTypeInfo: PTypeInfo;
                                               const ElementGenerator: IValueGenerator);
begin
  inherited Create(MinCount, MaxCount);
  FElementGenerator := ElementGenerator;
  FArrayTypeInfo := ArrayTypeInfo;
end;

function TArrayGenerator.GenerateValue: TValue;
begin
  const Elements = GenerateElements(FElementGenerator);
  Result := ToArrayValue(Elements);
end;

function TArrayGenerator.Shrink(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  const Elements = ElementsOf(Value);
  const Candidates = ShrinkElements(Elements, FElementGenerator);
  for var Candidate in Candidates do
  begin
    const ArrayValue = ToArrayValue(Candidate);
    Result.Add(ArrayValue);
  end;
end;

function TArrayGenerator.ToArrayValue(const Elements: IList<TValue>): TValue;
begin
  const ElementArray = Elements.ToArray;
  Result := TValue.FromArray(FArrayTypeInfo, ElementArray);
end;

function TArrayGenerator.ElementsOf(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  for var Index := 0 to Value.GetArrayLength - 1 do
  begin
    const Element = Value.GetArrayElement(Index);
    Result.Add(Element);
  end;
end;

{ TListGenerator }

constructor TListGenerator.Create(const MinCount: Integer; const MaxCount: Integer;
                                  const ElementGenerator: IValueGenerator;
                                  const ElementTypeInfo: PTypeInfo);
begin
  inherited Create(MinCount, MaxCount);
  FElementGenerator := ElementGenerator;
  FElementTypeInfo := ElementTypeInfo;
end;

function TListGenerator.GenerateValue: TValue;
begin
  const Elements = GenerateElements(FElementGenerator);
  Result := ToListValue(Elements);
end;

function TListGenerator.Shrink(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  const Elements = ElementsOf(Value);
  const Candidates = ShrinkElements(Elements, FElementGenerator);
  for var Candidate in Candidates do
  begin
    const ListValue = ToListValue(Candidate);
    Result.Add(ListValue);
  end;
end;

function TListGenerator.ToListValue(const Elements: IList<TValue>): TValue;
begin
  const IsBoolean = (FElementTypeInfo = TypeInfo(Boolean));
  if IsBoolean then
  begin
    const Booleans = TCollections.CreateList<Boolean>;
    for var Element in Elements do
    begin
      Booleans.Add(Element.AsBoolean);
    end;
    Exit(TValue.From<IList<Boolean>>(Booleans));
  end;

  case FElementTypeInfo.Kind of
    tkInteger, tkInt64:
      begin
        const Integers = TCollections.CreateList<Int64>;
        for var Element in Elements do
        begin
          Integers.Add(Element.AsInt64);
        end;
        Result := TValue.From<IList<Int64>>(Integers);
      end;

    tkUString, tkString, tkWString, tkLString:
      begin
        const Strings = TCollections.CreateList<string>;
        for var Element in Elements do
        begin
          Strings.Add(Element.AsString);
        end;
        Result := TValue.From<IList<string>>(Strings);
      end;

    tkFloat:
      begin
        const Floats = TCollections.CreateList<Double>;
        for var Element in Elements do
        begin
          Floats.Add(Element.AsExtended);
        end;
        Result := TValue.From<IList<Double>>(Floats);
      end;
  else
    raise UnsupportedElementType(FElementTypeInfo);
  end;
end;

function TListGenerator.ElementsOf(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  const IsBoolean = (FElementTypeInfo = TypeInfo(Boolean));
  if IsBoolean then
  begin
    for var Item in Value.AsType<IList<Boolean>> do
    begin
      Result.Add(TValue.From<Boolean>(Item));
    end;
    Exit;
  end;

  case FElementTypeInfo.Kind of
    tkInteger, tkInt64:
      begin
        for var Item in Value.AsType<IList<Int64>> do
        begin
          Result.Add(TValue.From<Int64>(Item));
        end;
      end;

    tkUString, tkString, tkWString, tkLString:
      begin
        for var Item in Value.AsType<IList<string>> do
        begin
          Result.Add(TValue.From<string>(Item));
        end;
      end;

    tkFloat:
      begin
        for var Item in Value.AsType<IList<Double>> do
        begin
          Result.Add(TValue.From<Double>(Item));
        end;
      end;
  else
    raise UnsupportedElementType(FElementTypeInfo);
  end;
end;

{ TDictionaryGenerator }

class function TDictionaryGenerator.ContainsKey(const Entries: IList<TDictionaryEntry>; const Key: TValue): Boolean;
begin
  Result := Entries.Any(function(const Entry: TDictionaryEntry): Boolean
                        begin
                          Result := Entry.Key.Equals(Key);
                        end);
end;

constructor TDictionaryGenerator.Create(const MinCount: Integer; const MaxCount: Integer;
                                        const KeyGenerator: IValueGenerator;
                                        const ValueGenerator: IValueGenerator;
                                        const KeyTypeInfo: PTypeInfo;
                                        const ValueTypeInfo: PTypeInfo);
begin
  inherited Create(MinCount, MaxCount);
  FKeyGenerator := KeyGenerator;
  FValueGenerator := ValueGenerator;
  FKeyTypeInfo := KeyTypeInfo;
  FValueTypeInfo := ValueTypeInfo;
end;

function TDictionaryGenerator.GenerateValue: TValue;
begin
  const Entries = GenerateEntries;
  Result := ToDictionaryValue(Entries);
end;

function TDictionaryGenerator.GenerateEntries: IList<TDictionaryEntry>;
begin
  Result := TCollections.CreateList<TDictionaryEntry>;
  const TargetCount = RandomCount;

  var DuplicatesInARow := 0;
  while (Result.Count < TargetCount) and (DuplicatesInARow < MaxDuplicateKeysInARow) do
  begin
    const Key = FKeyGenerator.GenerateValue;
    if ContainsKey(Result, Key) then
    begin
      Inc(DuplicatesInARow);
    end
    else
    begin
      const EntryValue = FValueGenerator.GenerateValue;
      Result.Add(TDictionaryEntry.Create(Key, EntryValue));
      DuplicatesInARow := 0;
    end;
  end;

  const HasEnoughEntries = (Result.Count >= MinCount);
  if not HasEnoughEntries then
    raise EArgumentException.CreateFmt(NotEnoughUniqueKeys, [Result.Count, MaxDuplicateKeysInARow, MinCount]);
end;

function TDictionaryGenerator.Shrink(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  const Entries = EntriesOf(Value);

  const ShorterEntries = ShorterLists<TDictionaryEntry>(Entries);
  for var Shorter in ShorterEntries do
  begin
    const DictionaryValue = ToDictionaryValue(Shorter);
    Result.Add(DictionaryValue);
  end;

  for var Index := 0 to Entries.Count - 1 do
  begin
    AddKeyShrinks(Result, Entries, Index);
    AddValueShrinks(Result, Entries, Index);
  end;
end;

procedure TDictionaryGenerator.AddKeyShrinks(const Candidates: IList<TValue>; const Entries: IList<TDictionaryEntry>; const Index: Integer);
begin
  const Entry = Entries[Index];
  const Keys = FKeyGenerator.Shrink(Entry.Key);
  for var Key in Keys do
  begin
    if ContainsKey(Entries, Key) then
      Continue;

    const Replaced = TCollections.CreateList<TDictionaryEntry>(Entries);
    Replaced[Index] := TDictionaryEntry.Create(Key, Entry.Value);
    const DictionaryValue = ToDictionaryValue(Replaced);
    Candidates.Add(DictionaryValue);
  end;
end;

procedure TDictionaryGenerator.AddValueShrinks(const Candidates: IList<TValue>; const Entries: IList<TDictionaryEntry>; const Index: Integer);
begin
  const Entry = Entries[Index];
  const EntryValues = FValueGenerator.Shrink(Entry.Value);
  for var EntryValue in EntryValues do
  begin
    const Replaced = TCollections.CreateList<TDictionaryEntry>(Entries);
    Replaced[Index] := TDictionaryEntry.Create(Entry.Key, EntryValue);
    const DictionaryValue = ToDictionaryValue(Replaced);
    Candidates.Add(DictionaryValue);
  end;
end;

function TDictionaryGenerator.ToDictionaryValue(const Entries: IList<TDictionaryEntry>): TValue;
begin
  const IsIntegerKey = (FKeyTypeInfo.Kind in IntegerKinds);
  const IsStringKey = (FKeyTypeInfo.Kind in StringKinds);
  const IsIntegerValue = (FValueTypeInfo.Kind in IntegerKinds);
  const IsStringValue = (FValueTypeInfo.Kind in StringKinds);

  if IsIntegerKey and IsStringValue then
  begin
    const Dictionary = TCollections.CreateDictionary<Int64, string>;
    for var Entry in Entries do
    begin
      Dictionary.Add(Entry.Key.AsInt64, Entry.Value.AsString);
    end;
    Exit(TValue.From<IDictionary<Int64, string>>(Dictionary));
  end;

  if IsStringKey and IsIntegerValue then
  begin
    const Dictionary = TCollections.CreateDictionary<string, Int64>;
    for var Entry in Entries do
    begin
      Dictionary.Add(Entry.Key.AsString, Entry.Value.AsInt64);
    end;
    Exit(TValue.From<IDictionary<string, Int64>>(Dictionary));
  end;

  if IsStringKey and IsStringValue then
  begin
    const Dictionary = TCollections.CreateDictionary<string, string>;
    for var Entry in Entries do
    begin
      Dictionary.Add(Entry.Key.AsString, Entry.Value.AsString);
    end;
    Exit(TValue.From<IDictionary<string, string>>(Dictionary));
  end;

  raise UnsupportedCombination;
end;

function TDictionaryGenerator.EntriesOf(const Value: TValue): IList<TDictionaryEntry>;
begin
  Result := TCollections.CreateList<TDictionaryEntry>;
  const IsIntegerKey = (FKeyTypeInfo.Kind in IntegerKinds);
  const IsStringKey = (FKeyTypeInfo.Kind in StringKinds);
  const IsIntegerValue = (FValueTypeInfo.Kind in IntegerKinds);
  const IsStringValue = (FValueTypeInfo.Kind in StringKinds);

  if IsIntegerKey and IsStringValue then
  begin
    for var Pair in Value.AsType<IDictionary<Int64, string>> do
    begin
      Result.Add(TDictionaryEntry.Create(TValue.From<Int64>(Pair.Key), TValue.From<string>(Pair.Value)));
    end;
    Exit;
  end;

  if IsStringKey and IsIntegerValue then
  begin
    for var Pair in Value.AsType<IDictionary<string, Int64>> do
    begin
      Result.Add(TDictionaryEntry.Create(TValue.From<string>(Pair.Key), TValue.From<Int64>(Pair.Value)));
    end;
    Exit;
  end;

  if IsStringKey and IsStringValue then
  begin
    for var Pair in Value.AsType<IDictionary<string, string>> do
    begin
      Result.Add(TDictionaryEntry.Create(TValue.From<string>(Pair.Key), TValue.From<string>(Pair.Value)));
    end;
    Exit;
  end;

  raise UnsupportedCombination;
end;

function TDictionaryGenerator.UnsupportedCombination: ENotSupportedException;
begin
  const KeyTypeName = GetTypeName(FKeyTypeInfo);
  const ValueTypeName = GetTypeName(FValueTypeInfo);
  Result := ENotSupportedException.CreateFmt(UnsupportedDictionaryTypes, [KeyTypeName, ValueTypeName]);
end;

end.
