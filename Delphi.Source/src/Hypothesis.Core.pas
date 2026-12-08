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
    function FormatValue(const Value: TValue; const ValueType: TRttiType): string;
    function FormatFloatValue(const Value: TValue; const ValueType: TRttiType): string;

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
  ArgumentCastFailed = 'Parameter %s of type %s cannot take a generated value of type %s';
  DateFormat = 'yyyy-mm-dd';
  TimeFormat = 'hh:nn:ss.zzz';
  DateTimeFormat = 'yyyy-mm-dd hh:nn:ss.zzz';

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
var
  Params: TArray<TRttiParameter>;
  Param: TRttiParameter;
  Attr: TCustomAttribute;
  Info: TParameterInfo;
  StrategyAttr: TStrategyAttribute;
begin
  Result := TCollections.CreateList<TParameterInfo>;
  Params := Method.GetParameters;

  for Param in Params do
  begin
    StrategyAttr := nil;

    for Attr in Param.GetAttributes do
    begin
      if Attr is TStrategyAttribute then
      begin
        StrategyAttr := TStrategyAttribute(Attr);
        Break;
      end;
    end;

    if StrategyAttr = nil then
      raise EInvalidPropertyTest.CreateFmt('Parameter %s has no strategy attribute', [Param.Name]);

    Info.ParamName := Param.Name;
    Info.ParamType := Param.ParamType;
    Info.Generator := TGeneratorFactory.CreateFromAttribute(StrategyAttr);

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
    const Generator = Param.Generator as IValueGenerator;
    const GeneratedValue = Generator.GenerateValue;
    Result.Add(GeneratedValue);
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
    const FormattedValue = FormatValue(Values[Index], Param.ParamType);
    Parts[Index] := Format(NamedValue, [Param.ParamName, FormattedValue]);
  end;

  Result := string.Join(', ', Parts);
end;

function TPropertyTestRunner.FormatValue(const Value: TValue; const ValueType: TRttiType): string;
begin
  case Value.Kind of
    tkString, tkUString, tkLString, tkWString : Result := QuotedStr(Value.AsString);
    tkFloat                                   : Result := FormatFloatValue(Value, ValueType);
  else
    Result := Value.ToString;
  end;
end;

function TPropertyTestRunner.FormatFloatValue(const Value: TValue; const ValueType: TRttiType): string;
begin
  const FloatValue = Value.AsExtended;
  const TypeHandle = ValueType.Handle;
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
    Result := FloatToStr(FloatValue, TFormatSettings.Invariant);
end;

end.
