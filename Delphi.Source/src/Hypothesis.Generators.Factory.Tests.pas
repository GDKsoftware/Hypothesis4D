unit Hypothesis.Generators.Factory.Tests;

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Rtti,
  System.RegularExpressions,
  Spring.Collections,
  Hypothesis.Attributes,
  Hypothesis.Exceptions,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Generators.Factory;

type
  TStrategyHost = class
  public
    procedure PlainInteger([IntRange(1, 3)] const Value: Integer);
    procedure ArrayOfIntegers([ArrayGen(2, 5)] [IntRange(1, 9)] const Values: TArray<Integer>);
    procedure ListOfStrings([ListGen(1, 3)] [StringAlpha(2, 4)] const Values: IList<string>);
    procedure DictionaryOfIntegerToString([DictionaryGen(3, 3)] [IntRange(1, 100)] [StringNumeric(1, 2)] const Values: IDictionary<Int64, string>);
    procedure ArrayWithoutElementStrategy([ArrayGen(1, 2)] const Values: TArray<Int64>);
    procedure ArrayGenOnList([ArrayGen(1, 2)] [IntRange(1, 9)] const Values: IList<Int64>);
    procedure ListOfDates([ListGen(1, 2)] [DateRange(2000, 2001)] const Values: IList<Double>);
    procedure WithoutStrategy(const Value: Integer);
    procedure TwoStrategies([IntRange(0, 9)] [StringAlpha(1, 3)] const Value: Integer);
  end;

  [TestFixture]
  TGeneratorFactoryTests = class
  private
    FContext: TRttiContext;

    function FirstParameterOf(const MethodName: string): TRttiParameter;
    function GeneratorFor(const MethodName: string): IValueGenerator;

  public
    [Setup]
    procedure Setup;

    [TearDown]
    procedure TearDown;

    [Test]
    [TestCase('One week', '7')]
    [TestCase('Thirty days', '30')]
    [TestCase('Today only', '0')]
    procedure CreateFromAttribute_DateRecent_ReturnsDatesWithinLastDays(const Days: Integer);

    [Test]
    procedure CreateFromParameter_PlainStrategy_UsesThatStrategy;

    [Test]
    procedure CreateFromParameter_ArrayGen_GeneratesArrayOfElementStrategy;

    [Test]
    procedure CreateFromParameter_ArrayGen_ShrinksToShorterArrayOfParameterType;

    [Test]
    procedure CreateFromParameter_ListGen_GeneratesListOfElementStrategy;

    [Test]
    procedure CreateFromParameter_DictionaryGen_UsesKeyThenValueStrategy;

    [Test]
    [TestCase('No element strategy', 'ArrayWithoutElementStrategy')]
    [TestCase('Not a dynamic array', 'ArrayGenOnList')]
    [TestCase('No strategy at all', 'WithoutStrategy')]
    [TestCase('Second strategy', 'TwoStrategies')]
    procedure CreateFromParameter_InvalidStrategies_RaisesInvalidPropertyTest(const MethodName: string);

    [Test]
    procedure CreateFromParameter_ListGenWithDateElements_RaisesInvalidPropertyTest;

    [Test]
    procedure CreateFromAttribute_ArrayGen_RaisesInvalidPropertyTest;
  end;

implementation

{ TStrategyHost }

procedure TStrategyHost.PlainInteger(const Value: Integer);
begin
end;

procedure TStrategyHost.ArrayOfIntegers(const Values: TArray<Integer>);
begin
end;

procedure TStrategyHost.ListOfStrings(const Values: IList<string>);
begin
end;

procedure TStrategyHost.DictionaryOfIntegerToString(const Values: IDictionary<Int64, string>);
begin
end;

procedure TStrategyHost.ArrayWithoutElementStrategy(const Values: TArray<Int64>);
begin
end;

procedure TStrategyHost.ArrayGenOnList(const Values: IList<Int64>);
begin
end;

procedure TStrategyHost.ListOfDates(const Values: IList<Double>);
begin
end;

procedure TStrategyHost.WithoutStrategy(const Value: Integer);
begin
end;

procedure TStrategyHost.TwoStrategies(const Value: Integer);
begin
end;

{ TGeneratorFactoryTests }

procedure TGeneratorFactoryTests.Setup;
begin
  FContext := TRttiContext.Create;
end;

procedure TGeneratorFactoryTests.TearDown;
begin
  FContext.Free;
end;

function TGeneratorFactoryTests.FirstParameterOf(const MethodName: string): TRttiParameter;
begin
  const HostType = FContext.GetType(TStrategyHost);
  const Method = HostType.GetMethod(MethodName);
  Result := Method.GetParameters[0];
end;

function TGeneratorFactoryTests.GeneratorFor(const MethodName: string): IValueGenerator;
begin
  Result := TGeneratorFactory.CreateFromParameter(FirstParameterOf(MethodName));
end;

procedure TGeneratorFactoryTests.CreateFromAttribute_DateRecent_ReturnsDatesWithinLastDays(const Days: Integer);
begin
  const Strategy = DateRecentAttribute.Create(Days);
  try
    const Generator = TGeneratorFactory.CreateFromAttribute(Strategy);
    const Today = Date;
    const Earliest = Today - Days;

    for var Iteration := 1 to 500 do
    begin
      const Generated: TDateTime = Generator.GenerateValue.AsExtended;

      const IsWithinLastDays = (Generated >= Earliest) and (Generated <= Today);
      Assert.IsTrue(IsWithinLastDays, Format('%s is not between %s and %s',
                                             [DateToStr(Generated), DateToStr(Earliest), DateToStr(Today)]));
    end;
  finally
    Strategy.Free;
  end;
end;

procedure TGeneratorFactoryTests.CreateFromParameter_PlainStrategy_UsesThatStrategy;
begin
  const Generator = GeneratorFor('PlainInteger');

  for var Iteration := 1 to 100 do
  begin
    const Value = Generator.GenerateValue.AsInt64;

    const IsInRange = (Value >= 1) and (Value <= 3);
    Assert.IsTrue(IsInRange, Format('%d is not in [1, 3]', [Value]));
  end;
end;

procedure TGeneratorFactoryTests.CreateFromParameter_ArrayGen_GeneratesArrayOfElementStrategy;
begin
  const Generator = GeneratorFor('ArrayOfIntegers');

  for var Iteration := 1 to 100 do
  begin
    const Values = Generator.GenerateValue.AsType<TArray<Integer>>;

    const HasValidLength = (Length(Values) >= 2) and (Length(Values) <= 5);
    Assert.IsTrue(HasValidLength, Format('Array length %d is not in [2, 5]', [Length(Values)]));
    for var Value in Values do
    begin
      const IsInRange = (Value >= 1) and (Value <= 9);
      Assert.IsTrue(IsInRange, Format('Element %d is not in [1, 9]', [Value]));
    end;
  end;
end;

procedure TGeneratorFactoryTests.CreateFromParameter_ArrayGen_ShrinksToShorterArrayOfParameterType;
begin
  const Generator = GeneratorFor('ArrayOfIntegers');
  const Original: TArray<Integer> = [7, 8, 9];

  const Candidates = Generator.Shrink(TValue.From<TArray<Integer>>(Original));

  const Shortest = Candidates.First.AsType<TArray<Integer>>;
  Assert.AreEqual(2, Integer(Length(Shortest)), 'The first candidate keeps MinCount elements');
  Assert.AreEqual(7, Shortest[0], 'The first candidate keeps the first element');
end;

procedure TGeneratorFactoryTests.CreateFromParameter_ListGen_GeneratesListOfElementStrategy;
begin
  const Generator = GeneratorFor('ListOfStrings');

  for var Iteration := 1 to 100 do
  begin
    const Values = Generator.GenerateValue.AsType<IList<string>>;

    const HasValidCount = (Values.Count >= 1) and (Values.Count <= 3);
    Assert.IsTrue(HasValidCount, Format('List count %d is not in [1, 3]', [Values.Count]));
    for var Text in Values do
    begin
      const HasValidLength = (Text.Length >= 2) and (Text.Length <= 4);
      Assert.IsTrue(HasValidLength, Format('Element "%s" does not have 2 to 4 characters', [Text]));
    end;
  end;
end;

procedure TGeneratorFactoryTests.CreateFromParameter_DictionaryGen_UsesKeyThenValueStrategy;
begin
  const Generator = GeneratorFor('DictionaryOfIntegerToString');

  for var Iteration := 1 to 100 do
  begin
    const Dictionary = Generator.GenerateValue.AsType<IDictionary<Int64, string>>;

    Assert.AreEqual(3, Dictionary.Count, 'The dictionary holds exactly 3 entries');
    for var Pair in Dictionary do
    begin
      const IsValidKey = (Pair.Key >= 1) and (Pair.Key <= 100);
      const IsValidValue = TRegEx.IsMatch(Pair.Value, '\A[0-9]{1,2}\z');
      Assert.IsTrue(IsValidKey, Format('Key %d is not in [1, 100]', [Pair.Key]));
      Assert.IsTrue(IsValidValue, Format('Value "%s" is not 1 or 2 digits', [Pair.Value]));
    end;
  end;
end;

procedure TGeneratorFactoryTests.CreateFromParameter_InvalidStrategies_RaisesInvalidPropertyTest(const MethodName: string);
begin
  const Parameter = FirstParameterOf(MethodName);

  Assert.WillRaise(
    procedure
    begin
      TGeneratorFactory.CreateFromParameter(Parameter);
    end,
    EInvalidPropertyTest);
end;

procedure TGeneratorFactoryTests.CreateFromParameter_ListGenWithDateElements_RaisesInvalidPropertyTest;
begin
  const Parameter = FirstParameterOf('ListOfDates');

  Assert.WillRaise(
    procedure
    begin
      TGeneratorFactory.CreateFromParameter(Parameter);
    end,
    EInvalidPropertyTest);
end;

procedure TGeneratorFactoryTests.CreateFromAttribute_ArrayGen_RaisesInvalidPropertyTest;
begin
  const Strategy = ArrayGenAttribute.Create(1, 2);
  try
    Assert.WillRaise(
      procedure
      begin
        TGeneratorFactory.CreateFromAttribute(Strategy);
      end,
      EInvalidPropertyTest);
  finally
    Strategy.Free;
  end;
end;

end.
