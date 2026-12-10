unit Hypothesis.Core;

interface

uses
  System.SysUtils,
  System.Rtti,
  System.TypInfo,
  Spring.Collections,
  Hypothesis.Generators.Interfaces;

type
  TParameterInfo = record
    ParamName: string;
    ParamType: TRttiType;
    Generator: IInterface;
  end;

  TExampleFailure = record
    ExceptionClass: ExceptClass;
    Message: string;

    function Description: string;
    function IsSameKindAs(const Other: TExampleFailure): Boolean;
  end;

  TFalsifyingExample = record
    Values: IList<TValue>;
    Failure: TExampleFailure;
  end;

  TPropertyTestRunner = class
  private
    FSeed: Integer;

    class function CreateFreshSeed: Integer; static;

    function ExtractParameterAttributes(const Method: TRttiMethod): IList<TParameterInfo>;
    function CreateParameterInfos(const Method: TRttiMethod; const Generators: array of IValueGenerator): IList<TParameterInfo>;
    procedure RunIterations(const Method: TRttiMethod; const Instance: TObject; const Params: IList<TParameterInfo>; const Iterations: Integer);
    procedure ApplySeedAttribute(const Method: TRttiMethod);
    procedure RunIteration(const Method: TRttiMethod;
                           const Instance: TObject;
                           const Params: IList<TParameterInfo>;
                           const Iteration: Integer;
                           const Iterations: Integer);
    function GenerateValues(const Params: IList<TParameterInfo>): IList<TValue>;
    function GenerateValue(const Param: TParameterInfo): TValue;
    function TryRunExample(const Method: TRttiMethod;
                           const Instance: TObject;
                           const Params: IList<TParameterInfo>;
                           const Values: IList<TValue>;
                           out Failure: TExampleFailure): Boolean;
    function CastArguments(const Params: IList<TParameterInfo>; const Values: IList<TValue>): TArray<TValue>;
    function ShrinkFailure(const Method: TRttiMethod;
                           const Instance: TObject;
                           const Params: IList<TParameterInfo>;
                           const Original: TFalsifyingExample): TFalsifyingExample;
    function TryFindSmallerExample(const Method: TRttiMethod;
                                   const Instance: TObject;
                                   const Params: IList<TParameterInfo>;
                                   const Current: TFalsifyingExample;
                                   out Smaller: TFalsifyingExample): Boolean;
    function ReplaceValue(const Values: IList<TValue>; const Index: Integer; const Value: TValue): IList<TValue>;
    function BuildFailureMessage(const Params: IList<TParameterInfo>;
                                 const Original: TFalsifyingExample;
                                 const Minimal: TFalsifyingExample;
                                 const Iteration: Integer;
                                 const Iterations: Integer): string;
    function FormatExample(const Params: IList<TParameterInfo>; const Values: IList<TValue>): string;
    function FormatValue(const Value: TValue; const TypeHandle: PTypeInfo): string;
    function FormatFloatValue(const Value: TValue; const TypeHandle: PTypeInfo): string;
    function FormatNumber(const Number: Double): string;
    function FormatArray(const Value: TValue): string;
    function FormatInterface(const Value: TValue): string;
    function TryFormatList<T>(const Value: TValue; out Text: string): Boolean;
    function TryFormatDictionary<TKey, TEntry>(const Value: TValue; out Text: string): Boolean;
    function FormatDictionary(const Keys: IList<TValue>; const EntryValues: IList<TValue>): string;

  public
    constructor Create;

    procedure RunPropertyTest(const Method: TRttiMethod; const Instance: TObject);
    procedure RunWithGenerators(const Method: TRttiMethod; const Instance: TObject;
                               const Generators: array of IValueGenerator;
                               const Iterations: Integer);

    property Seed: Integer read FSeed write FSeed;
  end;

implementation

uses
  DUnitX.Exceptions,
  Hypothesis.Attributes,
  Hypothesis.Exceptions,
  Hypothesis.Generators.Factory;

const
  FailureMessageLines: array[0..4] of string = (
    'Property test failed on iteration %d/%d',
    'Original values: %s',
    'Minimal failing example: %s',
    'Failure: %s',
    'Seed: %d (replay with [Seed(%d)])'
  );
  FailureDescription = '%s: %s';
  NamedValue = '%s = %s';
  ValueSeparator = ', ';
  ListText = '[%s]';
  DictionaryText = '{%s}';
  DictionaryEntryText = '%s: %s';
  ArgumentCastFailed = 'Parameter %s of type %s cannot take a generated value of type %s';
  GeneratorCastFailed = 'Parameter %s of type %s cannot take a value from its generator: %s';
  DateFormat = 'yyyy-mm-dd';
  TimeFormat = 'hh:nn:ss.zzz';
  DateTimeFormat = 'yyyy-mm-dd hh:nn:ss.zzz';
  DefaultDigits = 15;
  RoundTripDigits = 17;

function TExampleFailure.Description: string;
begin
  Result := Format(FailureDescription, [ExceptionClass.ClassName, Message]);
end;

function TExampleFailure.IsSameKindAs(const Other: TExampleFailure): Boolean;
begin
  const BothAreAssertionFailures = (ExceptionClass.InheritsFrom(ETestFailure) and
                                    Other.ExceptionClass.InheritsFrom(ETestFailure));
  Result := BothAreAssertionFailures or (ExceptionClass = Other.ExceptionClass);
end;

class function TPropertyTestRunner.CreateFreshSeed: Integer;
begin
  const Guid = TGUID.NewGuid;
  Result := Integer(Guid.D1 and Cardinal(MaxInt));
end;

constructor TPropertyTestRunner.Create;
begin
  inherited Create;
  FSeed := CreateFreshSeed;
end;

procedure TPropertyTestRunner.RunPropertyTest(const Method: TRttiMethod; const Instance: TObject);
begin
  const ForAll = Method.GetAttribute<ForAllAttribute>;
  if not Assigned(ForAll) then
    raise EInvalidPropertyTest.Create('Method must have ForAll attribute');

  const Params = ExtractParameterAttributes(Method);
  RunIterations(Method, Instance, Params, ForAll.Iterations);
end;

procedure TPropertyTestRunner.RunWithGenerators(const Method: TRttiMethod;
                                               const Instance: TObject;
                                               const Generators: array of IValueGenerator;
                                               const Iterations: Integer);
begin
  const Params = CreateParameterInfos(Method, Generators);
  RunIterations(Method, Instance, Params, Iterations);
end;

function TPropertyTestRunner.ExtractParameterAttributes(const Method: TRttiMethod): IList<TParameterInfo>;
begin
  Result := TCollections.CreateList<TParameterInfo>;
  const Params = Method.GetParameters;

  for var Param in Params do
  begin
    var Info: TParameterInfo;
    Info.ParamName := Param.Name;
    Info.ParamType := Param.ParamType;
    Info.Generator := TGeneratorFactory.CreateFromParameter(Param);
    Result.Add(Info);
  end;
end;

function TPropertyTestRunner.CreateParameterInfos(const Method: TRttiMethod; const Generators: array of IValueGenerator): IList<TParameterInfo>;
begin
  const RttiParams = Method.GetParameters;
  const CountsMatch = (Length(Generators) = Length(RttiParams));
  if not CountsMatch then
    raise EInvalidPropertyTest.CreateFmt('Generator count (%d) does not match parameter count (%d)',
                                         [Length(Generators), Length(RttiParams)]);

  Result := TCollections.CreateList<TParameterInfo>;
  for var Index := 0 to High(Generators) do
  begin
    var ParamInfo: TParameterInfo;
    ParamInfo.ParamName := RttiParams[Index].Name;
    ParamInfo.ParamType := RttiParams[Index].ParamType;
    ParamInfo.Generator := Generators[Index];
    Result.Add(ParamInfo);
  end;
end;

procedure TPropertyTestRunner.RunIterations(const Method: TRttiMethod; const Instance: TObject; const Params: IList<TParameterInfo>; const Iterations: Integer);
begin
  ApplySeedAttribute(Method);

  const CallerRandSeed = RandSeed;
  RandSeed := FSeed;
  try
    for var Iteration := 1 to Iterations do
    begin
      RunIteration(Method, Instance, Params, Iteration, Iterations);
    end;
  finally
    RandSeed := CallerRandSeed;
  end;
end;

procedure TPropertyTestRunner.ApplySeedAttribute(const Method: TRttiMethod);
begin
  const FixedSeed = Method.GetAttribute<SeedAttribute>;
  if Assigned(FixedSeed) then
    FSeed := FixedSeed.Seed;
end;

procedure TPropertyTestRunner.RunIteration(const Method: TRttiMethod;
                                           const Instance: TObject;
                                           const Params: IList<TParameterInfo>;
                                           const Iteration: Integer;
                                           const Iterations: Integer);
begin
  var Original: TFalsifyingExample;
  Original.Values := GenerateValues(Params);
  const Passed = TryRunExample(Method, Instance, Params, Original.Values, Original.Failure);
  if Passed then
    Exit;

  const Minimal = ShrinkFailure(Method, Instance, Params, Original);
  const Message = BuildFailureMessage(Params, Original, Minimal, Iteration, Iterations);
  raise TPropertyTestFailure.Create(Message, Original.Values, Minimal.Values, Iteration, FSeed);
end;

function TPropertyTestRunner.GenerateValues(const Params: IList<TParameterInfo>): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  for var Param in Params do
  begin
    const GeneratedValue = GenerateValue(Param);
    Result.Add(GeneratedValue);
  end;
end;

function TPropertyTestRunner.GenerateValue(const Param: TParameterInfo): TValue;
begin
  const Generator = Param.Generator as IValueGenerator;
  const ParamTypeName = Param.ParamType.Name;
  try
    Result := Generator.GenerateValue;
  except
    on E: EInvalidCast do
      raise EInvalidCast.CreateFmt(GeneratorCastFailed, [Param.ParamName, ParamTypeName, E.Message]);
  end;
end;

function TPropertyTestRunner.TryRunExample(const Method: TRttiMethod;
                                           const Instance: TObject;
                                           const Params: IList<TParameterInfo>;
                                           const Values: IList<TValue>;
                                           out Failure: TExampleFailure): Boolean;
begin
  Failure := Default(TExampleFailure);
  const Arguments = CastArguments(Params, Values);

  try
    Method.Invoke(Instance, Arguments);
  except
    on ETestPass do
      raise;
    on ETimedOut do
      raise;
    on E: Exception do
    begin
      Failure.ExceptionClass := ExceptClass(E.ClassType);
      Failure.Message        := E.Message;
      Exit(False);
    end;
  end;

  Result := True;
end;

function TPropertyTestRunner.CastArguments(const Params: IList<TParameterInfo>; const Values: IList<TValue>): TArray<TValue>;
begin
  SetLength(Result, Values.Count);
  for var Index := 0 to Values.Count - 1 do
  begin
    const Param = Params[Index];
    const Value = Values[Index];
    const IsCast = Value.TryCast(Param.ParamType.Handle, Result[Index]);
    if not IsCast then
    begin
      const ValueTypeName = GetTypeName(Value.TypeInfo);
      raise EInvalidCast.CreateFmt(ArgumentCastFailed, [Param.ParamName, Param.ParamType.Name, ValueTypeName]);
    end;
  end;
end;

function TPropertyTestRunner.ShrinkFailure(const Method: TRttiMethod;
                                           const Instance: TObject;
                                           const Params: IList<TParameterInfo>;
                                           const Original: TFalsifyingExample): TFalsifyingExample;
begin
  Result := Original;

  var Smaller: TFalsifyingExample;
  while TryFindSmallerExample(Method, Instance, Params, Result, Smaller) do
  begin
    Result := Smaller;
  end;
end;

function TPropertyTestRunner.TryFindSmallerExample(const Method: TRttiMethod;
                                                   const Instance: TObject;
                                                   const Params: IList<TParameterInfo>;
                                                   const Current: TFalsifyingExample;
                                                   out Smaller: TFalsifyingExample): Boolean;
begin
  for var ParamIndex := 0 to Params.Count - 1 do
  begin
    const Generator = Params[ParamIndex].Generator as IValueGenerator;
    const Candidates = Generator.Shrink(Current.Values[ParamIndex]);

    for var Candidate in Candidates do
    begin
      Smaller.Values := ReplaceValue(Current.Values, ParamIndex, Candidate);
      const Passed = TryRunExample(Method, Instance, Params, Smaller.Values, Smaller.Failure);
      if Passed then
        Continue;

      const FailsTheSameWay = Smaller.Failure.IsSameKindAs(Current.Failure);
      if FailsTheSameWay then
        Exit(True);
    end;
  end;

  Result := False;
end;

function TPropertyTestRunner.ReplaceValue(const Values: IList<TValue>; const Index: Integer; const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>(Values);
  Result[Index] := Value;
end;

function TPropertyTestRunner.BuildFailureMessage(const Params: IList<TParameterInfo>;
                                                 const Original: TFalsifyingExample;
                                                 const Minimal: TFalsifyingExample;
                                                 const Iteration: Integer;
                                                 const Iterations: Integer): string;
begin
  const MessageTemplate = string.Join(sLineBreak, FailureMessageLines);
  const OriginalText = FormatExample(Params, Original.Values);
  const MinimalText = FormatExample(Params, Minimal.Values);
  const FailureText = Minimal.Failure.Description;

  Result := Format(MessageTemplate, [Iteration, Iterations, OriginalText, MinimalText, FailureText, FSeed, FSeed]);
end;

function TPropertyTestRunner.FormatExample(const Params: IList<TParameterInfo>; const Values: IList<TValue>): string;
begin
  var Parts: TArray<string>;
  SetLength(Parts, Values.Count);

  for var Index := 0 to Values.Count - 1 do
  begin
    const Param = Params[Index];
    const ParamTypeHandle = Param.ParamType.Handle;
    const FormattedValue = FormatValue(Values[Index], ParamTypeHandle);
    Parts[Index] := Format(NamedValue, [Param.ParamName, FormattedValue]);
  end;

  Result := string.Join(ValueSeparator, Parts);
end;

function TPropertyTestRunner.FormatValue(const Value: TValue; const TypeHandle: PTypeInfo): string;
begin
  case Value.Kind of
    tkString, tkUString, tkLString, tkWString : Result := QuotedStr(Value.AsString);
    tkFloat                                   : Result := FormatFloatValue(Value, TypeHandle);
    tkDynArray                                : Result := FormatArray(Value);
    tkInterface                               : Result := FormatInterface(Value);
  else
    Result := Value.ToString;
  end;
end;

function TPropertyTestRunner.FormatFloatValue(const Value: TValue; const TypeHandle: PTypeInfo): string;
begin
  const FloatValue = Value.AsExtended;
  const IsDate = (TypeHandle = TypeInfo(TDate));
  const IsTime = (TypeHandle = TypeInfo(TTime));
  const IsDateTime = (TypeHandle = TypeInfo(TDateTime));

  if IsDate then
    Result := FormatDateTime(DateFormat, FloatValue, TFormatSettings.Invariant)
  else if IsTime then
    Result := FormatDateTime(TimeFormat, FloatValue, TFormatSettings.Invariant)
  else if IsDateTime then
    Result := FormatDateTime(DateTimeFormat, FloatValue, TFormatSettings.Invariant)
  else
    Result := FormatNumber(FloatValue);
end;

function TPropertyTestRunner.FormatNumber(const Number: Double): string;
begin
  for var Digits := DefaultDigits to RoundTripDigits do
  begin
    Result := FloatToStrF(Number, ffGeneral, Digits, 0, TFormatSettings.Invariant);

    var ReadBack: Double;
    const IsReadable = TryStrToFloat(Result, ReadBack, TFormatSettings.Invariant);
    const IsExact = (IsReadable and (ReadBack = Number));
    if IsExact then
      Exit;
  end;
end;

function TPropertyTestRunner.FormatArray(const Value: TValue): string;
begin
  const Parts = TCollections.CreateList<string>;
  for var Index := 0 to Value.GetArrayLength - 1 do
  begin
    const Element = Value.GetArrayElement(Index);
    const ElementText = FormatValue(Element, Element.TypeInfo);
    Parts.Add(ElementText);
  end;

  const ElementsText = string.Join(ValueSeparator, Parts.ToArray);
  Result := Format(ListText, [ElementsText]);
end;

function TPropertyTestRunner.FormatInterface(const Value: TValue): string;
begin
  if Value.IsEmpty then
    Exit(Value.ToString);

  const IsFormatted = (TryFormatList<Int64>(Value, Result) or
                       TryFormatList<string>(Value, Result) or
                       TryFormatList<Double>(Value, Result) or
                       TryFormatList<Boolean>(Value, Result) or
                       TryFormatDictionary<Int64, string>(Value, Result) or
                       TryFormatDictionary<string, Int64>(Value, Result) or
                       TryFormatDictionary<string, string>(Value, Result));
  if not IsFormatted then
    Result := Value.ToString;
end;

function TPropertyTestRunner.TryFormatList<T>(const Value: TValue; out Text: string): Boolean;
begin
  const IsListOfT = (GetTypeName(Value.TypeInfo) = GetTypeName(TypeInfo(IList<T>)));
  if not IsListOfT then
    Exit(False);

  const List = Value.AsType<IList<T>>;
  const Elements = List.ToArray;
  const ElementsValue = TValue.From<TArray<T>>(Elements);
  Text := FormatArray(ElementsValue);
  Result := True;
end;

function TPropertyTestRunner.TryFormatDictionary<TKey, TEntry>(const Value: TValue; out Text: string): Boolean;
begin
  const IsDictionaryOfKeyAndEntry = (GetTypeName(Value.TypeInfo) = GetTypeName(TypeInfo(IDictionary<TKey, TEntry>)));
  if not IsDictionaryOfKeyAndEntry then
    Exit(False);

  const Dictionary = Value.AsType<IDictionary<TKey, TEntry>>;
  const Keys = TCollections.CreateList<TValue>;
  const EntryValues = TCollections.CreateList<TValue>;
  for var Pair in Dictionary do
  begin
    const KeyValue = TValue.From<TKey>(Pair.Key);
    const EntryValue = TValue.From<TEntry>(Pair.Value);
    Keys.Add(KeyValue);
    EntryValues.Add(EntryValue);
  end;

  Text := FormatDictionary(Keys, EntryValues);
  Result := True;
end;

function TPropertyTestRunner.FormatDictionary(const Keys: IList<TValue>; const EntryValues: IList<TValue>): string;
begin
  const Entries = TCollections.CreateList<string>;
  for var Index := 0 to Keys.Count - 1 do
  begin
    const Key = Keys[Index];
    const EntryValue = EntryValues[Index];
    const KeyText = FormatValue(Key, Key.TypeInfo);
    const EntryValueText = FormatValue(EntryValue, EntryValue.TypeInfo);
    const EntryText = Format(DictionaryEntryText, [KeyText, EntryValueText]);
    Entries.Add(EntryText);
  end;

  const EntriesText = string.Join(ValueSeparator, Entries.ToArray);
  Result := Format(DictionaryText, [EntriesText]);
end;

end.
