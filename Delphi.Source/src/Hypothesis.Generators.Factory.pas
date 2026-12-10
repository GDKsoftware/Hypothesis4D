unit Hypothesis.Generators.Factory;

interface

uses
  System.SysUtils,
  System.Rtti,
  System.TypInfo,
  Spring.Collections,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Generators.Integers,
  Hypothesis.Generators.Strings,
  Hypothesis.Generators.Booleans,
  Hypothesis.Generators.Floats,
  Hypothesis.Generators.DateTimes,
  Hypothesis.Generators.Collections;

type
  TGeneratorFactory = class
  private
    class function StrategiesOf(const Parameter: TRttiParameter): IList<TCustomAttribute>;
    class procedure GuardSingleStrategy(const Parameter: TRttiParameter; const Strategies: IList<TCustomAttribute>);
    class function IsCollectionStrategy(const Strategy: TCustomAttribute): Boolean;
    class function CreateCollection(const Collection: TCustomAttribute;
                                    const ElementStrategies: IList<TCustomAttribute>;
                                    const Parameter: TRttiParameter): IValueGenerator;
    class function CreateArray(const ArrayGen: TCustomAttribute;
                               const ElementStrategies: IList<TCustomAttribute>;
                               const Parameter: TRttiParameter): IValueGenerator;
    class function CreateList(const ListGen: TCustomAttribute;
                              const ElementStrategies: IList<TCustomAttribute>): IValueGenerator;
    class function CreateDictionary(const DictionaryGen: TCustomAttribute;
                                    const ElementStrategies: IList<TCustomAttribute>): IValueGenerator;
    class procedure GuardElementStrategyCount(const Collection: TCustomAttribute;
                                              const ElementStrategies: IList<TCustomAttribute>;
                                              const ExpectedCount: Integer);
    class function ElementTypeInfo(const Strategy: TCustomAttribute): PTypeInfo;
    class function IsAnyOf(const Strategy: TCustomAttribute; const StrategyClasses: array of TClass): Boolean;

  public
    class function CreateFromParameter(const Parameter: TRttiParameter): IValueGenerator;
    class function CreateFromAttribute(const Attribute: TCustomAttribute): IValueGenerator;
  end;

implementation

uses
  Hypothesis.Attributes,
  Hypothesis.Exceptions;

resourcestring
  UnsupportedAttribute = 'Unsupported attribute type: %s';
  NoStrategy = 'Parameter %s has no strategy attribute';
  MoreThanOneStrategy = 'Parameter %s has %d strategy attributes; only ArrayGen, ListGen and DictionaryGen ' +
                        'take further strategy attributes, for their elements';
  CollectionNeedsParameter = '%s takes its element strategies from the other attributes on the parameter; ' +
                              'create its generator with TGeneratorFactory.CreateFromParameter';
  WrongElementStrategyCount = '%s expects %d element strategy attribute(s) next to it on the same parameter, found %d';
  ArrayGenNeedsDynamicArray = 'ArrayGen needs a dynamic array parameter, but %s is %s';
  UnsupportedElementStrategy = '%s cannot be used for ListGen or DictionaryGen elements; ' +
                                'use an integer, string, float or Boolean strategy';

class function TGeneratorFactory.CreateFromParameter(const Parameter: TRttiParameter): IValueGenerator;
begin
  const Strategies = StrategiesOf(Parameter);
  if Strategies.IsEmpty then
    raise EInvalidPropertyTest.CreateFmt(NoStrategy, [Parameter.Name]);

  const Collection = Strategies.FirstOrDefault(function(const Strategy: TCustomAttribute): Boolean
                                               begin
                                                 Result := IsCollectionStrategy(Strategy);
                                               end);
  const IsCollection = Assigned(Collection);
  if not IsCollection then
  begin
    GuardSingleStrategy(Parameter, Strategies);
    const Strategy = Strategies.First;
    Exit(CreateFromAttribute(Strategy));
  end;

  const ElementStrategies = TCollections.CreateList<TCustomAttribute>(Strategies);
  ElementStrategies.Remove(Collection);
  Result := CreateCollection(Collection, ElementStrategies, Parameter);
end;

class function TGeneratorFactory.StrategiesOf(const Parameter: TRttiParameter): IList<TCustomAttribute>;
begin
  Result := TCollections.CreateList<TCustomAttribute>;
  for var Attribute in Parameter.GetAttributes do
  begin
    if Attribute is TStrategyAttribute then
      Result.Add(Attribute);
  end;
end;

class procedure TGeneratorFactory.GuardSingleStrategy(const Parameter: TRttiParameter; const Strategies: IList<TCustomAttribute>);
begin
  const HasSingleStrategy = (Strategies.Count = 1);
  if not HasSingleStrategy then
    raise EInvalidPropertyTest.CreateFmt(MoreThanOneStrategy, [Parameter.Name, Strategies.Count]);
end;

class function TGeneratorFactory.IsCollectionStrategy(const Strategy: TCustomAttribute): Boolean;
begin
  Result := IsAnyOf(Strategy, [ArrayGenAttribute, ListGenAttribute, DictionaryGenAttribute]);
end;

class function TGeneratorFactory.CreateCollection(const Collection: TCustomAttribute;
                                                  const ElementStrategies: IList<TCustomAttribute>;
                                                  const Parameter: TRttiParameter): IValueGenerator;
begin
  if Collection is ArrayGenAttribute then
    Result := CreateArray(Collection, ElementStrategies, Parameter)
  else if Collection is ListGenAttribute then
    Result := CreateList(Collection, ElementStrategies)
  else
    Result := CreateDictionary(Collection, ElementStrategies);
end;

class function TGeneratorFactory.CreateArray(const ArrayGen: TCustomAttribute;
                                             const ElementStrategies: IList<TCustomAttribute>;
                                             const Parameter: TRttiParameter): IValueGenerator;
begin
  GuardElementStrategyCount(ArrayGen, ElementStrategies, 1);

  const ParameterType = Parameter.ParamType;
  const IsDynamicArray = (ParameterType is TRttiDynamicArrayType);
  if not IsDynamicArray then
    raise EInvalidPropertyTest.CreateFmt(ArrayGenNeedsDynamicArray, [Parameter.Name, ParameterType.Name]);

  const Bounds = ArrayGenAttribute(ArrayGen);
  const ElementStrategy = ElementStrategies.First;
  const ElementGenerator = CreateFromAttribute(ElementStrategy);
  Result := TArrayGenerator.CreateForArrayType(Bounds.MinCount, Bounds.MaxCount, ParameterType.Handle, ElementGenerator);
end;

class function TGeneratorFactory.CreateList(const ListGen: TCustomAttribute;
                                            const ElementStrategies: IList<TCustomAttribute>): IValueGenerator;
begin
  GuardElementStrategyCount(ListGen, ElementStrategies, 1);

  const Bounds = ListGenAttribute(ListGen);
  const ElementStrategy = ElementStrategies.First;
  const ElementGenerator = CreateFromAttribute(ElementStrategy);
  const ElementType = ElementTypeInfo(ElementStrategy);
  Result := TListGenerator.Create(Bounds.MinCount, Bounds.MaxCount, ElementGenerator, ElementType);
end;

class function TGeneratorFactory.CreateDictionary(const DictionaryGen: TCustomAttribute;
                                                  const ElementStrategies: IList<TCustomAttribute>): IValueGenerator;
begin
  GuardElementStrategyCount(DictionaryGen, ElementStrategies, 2);

  const Bounds = DictionaryGenAttribute(DictionaryGen);
  const KeyStrategy = ElementStrategies[0];
  const ValueStrategy = ElementStrategies[1];
  const KeyGenerator = CreateFromAttribute(KeyStrategy);
  const ValueGenerator = CreateFromAttribute(ValueStrategy);
  const KeyType = ElementTypeInfo(KeyStrategy);
  const ValueType = ElementTypeInfo(ValueStrategy);
  Result := TDictionaryGenerator.Create(Bounds.MinCount, Bounds.MaxCount,
                                        KeyGenerator, ValueGenerator,
                                        KeyType, ValueType);
end;

class procedure TGeneratorFactory.GuardElementStrategyCount(const Collection: TCustomAttribute;
                                                            const ElementStrategies: IList<TCustomAttribute>;
                                                            const ExpectedCount: Integer);
begin
  const HasExpectedCount = (ElementStrategies.Count = ExpectedCount);
  if not HasExpectedCount then
    raise EInvalidPropertyTest.CreateFmt(WrongElementStrategyCount,
                                       [Collection.ClassName, ExpectedCount, ElementStrategies.Count]);
end;

class function TGeneratorFactory.ElementTypeInfo(const Strategy: TCustomAttribute): PTypeInfo;
begin
  const IsInteger = IsAnyOf(Strategy, [IntRangeAttribute, IntPositiveAttribute, IntNegativeAttribute, IntNonZeroAttribute]);
  if IsInteger then
    Exit(TypeInfo(Int64));

  const IsString = IsAnyOf(Strategy, [StringGenAttribute, StringAlphaAttribute, StringNumericAttribute, StringAsciiAttribute,
                                      StringUnicodeAttribute, StringEmailAttribute, StringUrlAttribute, StringRegexAttribute]);
  if IsString then
    Exit(TypeInfo(string));

  const IsFloat = IsAnyOf(Strategy, [FloatRangeAttribute, FloatPositiveAttribute, FloatNegativeAttribute, FloatUnitAttribute]);
  if IsFloat then
    Exit(TypeInfo(Double));

  if Strategy is BooleanAttribute then
    Exit(TypeInfo(Boolean));

  raise EInvalidPropertyTest.CreateFmt(UnsupportedElementStrategy, [Strategy.ClassName]);
end;

class function TGeneratorFactory.IsAnyOf(const Strategy: TCustomAttribute; const StrategyClasses: array of TClass): Boolean;
begin
  for var StrategyClass in StrategyClasses do
  begin
    const IsInstance = (Strategy is StrategyClass);
    if IsInstance then
      Exit(True);
  end;

  Result := False;
end;

class function TGeneratorFactory.CreateFromAttribute(const Attribute: TCustomAttribute): IValueGenerator;
begin
  if Attribute is IntRangeAttribute then
  begin
    const IntRange = IntRangeAttribute(Attribute);
    Exit(TIntegerGenerator.Create(IntRange.Min, IntRange.Max, False));
  end;

  if Attribute is IntPositiveAttribute then
  begin
    const IntPositive = IntPositiveAttribute(Attribute);
    Exit(TIntegerGenerator.Create(1, IntPositive.Max, False));
  end;

  if Attribute is IntNegativeAttribute then
  begin
    const IntNegative = IntNegativeAttribute(Attribute);
    Exit(TIntegerGenerator.Create(IntNegative.Min, -1, False));
  end;

  if Attribute is IntNonZeroAttribute then
  begin
    const IntNonZero = IntNonZeroAttribute(Attribute);
    Exit(TIntegerGenerator.Create(IntNonZero.Min, IntNonZero.Max, True));
  end;

  if Attribute is StringGenAttribute then
  begin
    const StrGen = StringGenAttribute(Attribute);
    Exit(TStringGenerator.Create(StrGen.MinLen, StrGen.MaxLen, TStringCharSet.Any));
  end;

  if Attribute is StringAlphaAttribute then
  begin
    const StrAlpha = StringAlphaAttribute(Attribute);
    Exit(TStringGenerator.Create(StrAlpha.MinLen, StrAlpha.MaxLen, TStringCharSet.Alpha));
  end;

  if Attribute is StringNumericAttribute then
  begin
    const StrNumeric = StringNumericAttribute(Attribute);
    Exit(TStringGenerator.Create(StrNumeric.MinLen, StrNumeric.MaxLen, TStringCharSet.Numeric));
  end;

  if Attribute is StringAsciiAttribute then
  begin
    const StrAscii = StringAsciiAttribute(Attribute);
    Exit(TStringGenerator.Create(StrAscii.MinLen, StrAscii.MaxLen, TStringCharSet.Ascii));
  end;

  if Attribute is StringUnicodeAttribute then
  begin
    const StrUnicode = StringUnicodeAttribute(Attribute);
    Exit(TStringGenerator.Create(StrUnicode.MinLen, StrUnicode.MaxLen, TStringCharSet.Unicode));
  end;

  if Attribute is StringEmailAttribute then
    Exit(TStringGenerator.Create(0, 0, TStringCharSet.Email));

  if Attribute is StringUrlAttribute then
  begin
    const StrUrl = StringUrlAttribute(Attribute);
    Exit(TStringGenerator.Create(StrUrl.IncludeProtocol));
  end;

  if Attribute is StringRegexAttribute then
  begin
    const StrRegex = StringRegexAttribute(Attribute);
    Exit(TStringGenerator.Create(StrRegex.Pattern));
  end;

  if Attribute is BooleanAttribute then
    Exit(TBooleanGenerator.Create);

  if Attribute is FloatRangeAttribute then
  begin
    const FloatRange = FloatRangeAttribute(Attribute);
    Exit(TFloatGenerator.Create(FloatRange.Min, FloatRange.Max,
                                  FloatRange.AllowNaN, FloatRange.AllowInfinity));
  end;

  if Attribute is FloatPositiveAttribute then
  begin
    const FloatPos = FloatPositiveAttribute(Attribute);
    Exit(TFloatGenerator.Create(1e-10, FloatPos.Max, False, False));
  end;

  if Attribute is FloatNegativeAttribute then
  begin
    const FloatNeg = FloatNegativeAttribute(Attribute);
    Exit(TFloatGenerator.Create(FloatNeg.Min, -1e-10, False, False));
  end;

  if Attribute is FloatUnitAttribute then
    Exit(TFloatGenerator.Create(0.0, 1.0, False, False));

  if Attribute is DateRangeAttribute then
  begin
    const DateRange = DateRangeAttribute(Attribute);
    Exit(TDateTimeGenerator.Create(DateRange.MinYear, DateRange.MaxYear, False));
  end;

  if Attribute is DateTimeRangeAttribute then
  begin
    const DateTimeRange = DateTimeRangeAttribute(Attribute);
    Exit(TDateTimeGenerator.Create(DateTimeRange.MinYear, DateTimeRange.MaxYear, True));
  end;

  if Attribute is DateRecentAttribute then
  begin
    const DateRecent = DateRecentAttribute(Attribute);
    const Today = Date;
    Exit(TDateTimeGenerator.CreateForDates(Today - DateRecent.Days, Today, False));
  end;

  if Attribute is TimeRangeAttribute then
    Exit(TTimeGenerator.Create);

  if IsCollectionStrategy(Attribute) then
    raise EInvalidPropertyTest.CreateFmt(CollectionNeedsParameter, [Attribute.ClassName]);

  raise EInvalidPropertyTest.CreateFmt(UnsupportedAttribute, [Attribute.ClassName]);
end;

end.
