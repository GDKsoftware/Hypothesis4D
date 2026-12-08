unit Hypothesis.Generators.Collections.Tests;

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Rtti,
  System.TypInfo,
  System.Generics.Collections,
  Spring.Collections,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Generators.Collections,
  Hypothesis.Generators.Integers,
  Hypothesis.Generators.Strings,
  Hypothesis.Runner,
  Hypothesis.Exceptions,
  Hypothesis.Attributes;

type
  [TestFixture]
  TCollectionGeneratorTests = class
  public
    // Array generator tests
    [Test]
    procedure TestArrayGeneratorCreatesArray;

    [Test]
    procedure TestArrayGeneratorRespectsMinMaxCount;

    [Test]
    procedure TestArrayGeneratorUsesElementGenerator;

    // List generator tests
    [Test]
    procedure TestListGeneratorCreatesList;

    [Test]
    procedure TestListGeneratorRespectsMinMaxCount;

    // Dictionary generator tests
    [Test]
    procedure TestDictionaryGeneratorCreatesDictionary;

    [Test]
    procedure TestDictionaryGeneratorRespectsMinMaxCount;
  end;

  [TestFixture]
  TCollectionHelperTests = class
  public
    // ArrayOf helpers
    [Test]
    procedure TestArrayOfIntegersHelper;

    [Test]
    procedure TestArrayOfStringsHelper;

    // ListOf helpers
    [Test]
    procedure TestListOfIntegersHelper;

    [Test]
    procedure TestListOfStringsHelper;

    // DictOf helpers
    [Test]
    procedure TestDictIntegerToStringHelper;

    [Test]
    procedure TestDictStringToIntegerHelper;
  end;

  [TestFixture]
  TCollectionPropertyTests = class
  public
    // Integration tests using new Run overload
    [Test]
    procedure RunTestArraySum;

    procedure TestArraySum(const Values: TArray<Int64>);

    [Test]
    procedure RunTestListContains;

    procedure TestListContains(const Values: IList<Int64>);

    [Test]
    procedure RunTestArrayConcatenation;

    procedure TestArrayConcatenation(const A1: TArray<Int64>; const A2: TArray<Int64>);
  end;

  [TestFixture]
  TCollectionAttributePropertyTests = class
  public
    [Test]
    procedure Run_ArrayGenProperty_Passes;

    [Test]
    procedure Run_ListGenProperty_Passes;

    [Test]
    procedure Run_DictionaryGenProperty_Passes;

    [Test]
    procedure Run_FailingArrayGenProperty_ReportsMinimalArray;

    [ForAll(50)]
    procedure ArrayHasElementsInRange([ArrayGen(2, 6)] [IntRange(1, 100)] const Values: TArray<Integer>);

    [ForAll(50)]
    procedure ListHasAlphaElements([ListGen(1, 4)] [StringAlpha(1, 5)] const Values: IList<string>);

    [ForAll(50)]
    procedure DictionaryHasNumericValues([DictionaryGen(2, 3)] [IntRange(1, 50)] [StringNumeric(1, 3)] const Values: IDictionary<Int64, string>);

    [ForAll(100)]
    [Seed(12345)]
    procedure ArrayHasNoElementAbove50([ArrayGen(0, 10)] [IntRange(0, 100)] const Values: TArray<Integer>);
  end;

  [TestFixture]
  TCollectionShrinkTests = class
  private
    function ShrinkWhileFailing(const Generator: IValueGenerator;
                                const Value: TValue;
                                const PropertyHolds: TFunc<TValue, Boolean>): TValue;
    function ElementGenerator: IValueGenerator;

  public
    [Test]
    procedure Shrink_Array_TriesShorterArraysFirst;

    [Test]
    procedure Shrink_Array_ShrinksElementsWithElementGenerator;

    [Test]
    procedure Shrink_ArrayAtMinCount_KeepsMinCount;

    [Test]
    procedure Shrink_FailingArray_FindsMinimalExample;

    [Test]
    procedure Shrink_FailingList_FindsMinimalExample;

    [Test]
    procedure Shrink_Dictionary_RemovesEntriesAndShrinksValues;

    [Test]
    procedure Shrink_FailingDictionary_FindsMinimalExample;
  end;

  [TestFixture]
  TCollectionBoundsTests = class
  public
    [Test]
    procedure GenerateValue_KeySpaceEqualsMinCount_ReturnsMinCountEntries;

    [Test]
    procedure GenerateValue_KeySpaceSmallerThanMinCount_RaisesArgumentException;

    [Test]
    [TestCase('Min above max', '5,2')]
    [TestCase('Negative min', '-1,2')]
    procedure Create_InvalidCountBounds_RaisesArgumentOutOfRange(const MinCount: Integer; const MaxCount: Integer);
  end;

implementation

{ TCollectionGeneratorTests }

procedure TCollectionGeneratorTests.TestArrayGeneratorCreatesArray;
var
  ElementGen: IValueGenerator;
  ArrayGen: IValueGenerator;
  Value: TValue;
  Values: TArray<Int64>;
begin
  ElementGen := TIntegerGenerator.Create(1, 100, False);
  ArrayGen := TArrayGenerator.Create(5, 10, ElementGen, TypeInfo(Int64));

  Value := ArrayGen.GenerateValue;
  Values := Value.AsType<TArray<Int64>>;

  Assert.IsTrue(Length(Values) >= 5, 'Array should have at least 5 elements');
  Assert.IsTrue(Length(Values) <= 10, 'Array should have at most 10 elements');
end;

procedure TCollectionGeneratorTests.TestArrayGeneratorRespectsMinMaxCount;
var
  ElementGen: IValueGenerator;
  ArrayGen: IValueGenerator;
  Value: TValue;
  Values: TArray<Int64>;
  I: Integer;
begin
  ElementGen := TIntegerGenerator.Create(1, 100, False);
  ArrayGen := TArrayGenerator.Create(3, 7, ElementGen, TypeInfo(Int64));

  // Generate multiple arrays and verify they all respect bounds
  for I := 1 to 20 do
  begin
    Value := ArrayGen.GenerateValue;
    Values := Value.AsType<TArray<Int64>>;
    Assert.IsTrue(Length(Values) >= 3, Format('Iteration %d: Array too short', [I]));
    Assert.IsTrue(Length(Values) <= 7, Format('Iteration %d: Array too long', [I]));
  end;
end;

procedure TCollectionGeneratorTests.TestArrayGeneratorUsesElementGenerator;
var
  ElementGen: IValueGenerator;
  ArrayGen: IValueGenerator;
  Value: TValue;
  Values: TArray<Int64>;
  I: Integer;
begin
  // Use a restricted range to test element generation
  ElementGen := TIntegerGenerator.Create(50, 100, False);
  ArrayGen := TArrayGenerator.Create(5, 10, ElementGen, TypeInfo(Int64));

  Value := ArrayGen.GenerateValue;
  Values := Value.AsType<TArray<Int64>>;

  // All values should be in the specified range
  for I := 0 to High(Values) do
  begin
    Assert.IsTrue(Values[I] >= 50, Format('Value[%d]=%d should be >= 50', [I, Values[I]]));
    Assert.IsTrue(Values[I] <= 100, Format('Value[%d]=%d should be <= 100', [I, Values[I]]));
  end;
end;

procedure TCollectionGeneratorTests.TestListGeneratorCreatesList;
var
  ElementGen: IValueGenerator;
  ListGen: IValueGenerator;
  Value: TValue;
  Values: IList<Int64>;
begin
  ElementGen := TIntegerGenerator.Create(1, 100, False);
  ListGen := TListGenerator.Create(5, 10, ElementGen, TypeInfo(Int64));

  Value := ListGen.GenerateValue;
  Values := Value.AsType<IList<Int64>>;

  Assert.IsNotNull(Values, 'Generated list should not be nil');
  Assert.IsTrue(Values.Count >= 5, 'List should have at least 5 elements');
  Assert.IsTrue(Values.Count <= 10, 'List should have at most 10 elements');
end;

procedure TCollectionGeneratorTests.TestListGeneratorRespectsMinMaxCount;
var
  ElementGen: IValueGenerator;
  ListGen: IValueGenerator;
  Value: TValue;
  Values: IList<Int64>;
  I: Integer;
begin
  ElementGen := TIntegerGenerator.Create(1, 100, False);
  ListGen := TListGenerator.Create(2, 5, ElementGen, TypeInfo(Int64));

  for I := 1 to 20 do
  begin
    Value := ListGen.GenerateValue;
    Values := Value.AsType<IList<Int64>>;
    Assert.IsTrue(Values.Count >= 2, Format('Iteration %d: List too short', [I]));
    Assert.IsTrue(Values.Count <= 5, Format('Iteration %d: List too long', [I]));
  end;
end;

procedure TCollectionGeneratorTests.TestDictionaryGeneratorCreatesDictionary;
var
  KeyGen: IValueGenerator;
  ValueGen: IValueGenerator;
  DictGen: IValueGenerator;
  Value: TValue;
  Dict: IDictionary<Int64, string>;
begin
  KeyGen := TIntegerGenerator.Create(1, 1000, False);
  ValueGen := TStringGenerator.Create(5, 10, TStringCharSet.Alpha);
  DictGen := TDictionaryGenerator.Create(3, 8, KeyGen, ValueGen, TypeInfo(Int64), TypeInfo(string));

  Value := DictGen.GenerateValue;
  Dict := Value.AsType<IDictionary<Int64, string>>;

  Assert.IsNotNull(Dict, 'Generated dictionary should not be nil');
  Assert.IsTrue(Dict.Count >= 3, 'Dictionary should have at least 3 entries');
  Assert.IsTrue(Dict.Count <= 8, 'Dictionary should have at most 8 entries');
end;

procedure TCollectionGeneratorTests.TestDictionaryGeneratorRespectsMinMaxCount;
var
  KeyGen: IValueGenerator;
  ValueGen: IValueGenerator;
  DictGen: IValueGenerator;
  Value: TValue;
  Dict: IDictionary<Int64, string>;
  I: Integer;
begin
  KeyGen := TIntegerGenerator.Create(1, 10000, False);
  ValueGen := TStringGenerator.Create(5, 10, TStringCharSet.Alpha);
  DictGen := TDictionaryGenerator.Create(2, 4, KeyGen, ValueGen, TypeInfo(Int64), TypeInfo(string));

  for I := 1 to 20 do
  begin
    Value := DictGen.GenerateValue;
    Dict := Value.AsType<IDictionary<Int64, string>>;
    Assert.IsTrue(Dict.Count >= 2, Format('Iteration %d: Dictionary too small', [I]));
    Assert.IsTrue(Dict.Count <= 4, Format('Iteration %d: Dictionary too large', [I]));
  end;
end;

{ TCollectionHelperTests }

procedure TCollectionHelperTests.TestArrayOfIntegersHelper;
var
  ArrayGen: IValueGenerator;
  Value: TValue;
  Values: TArray<Int64>;
  I: Integer;
begin
  ArrayGen := THypothesis.ArrayOfIntegers(5, 10, 1, 100, False);
  Value := ArrayGen.GenerateValue;
  Values := Value.AsType<TArray<Int64>>;

  Assert.IsTrue(Length(Values) >= 5);
  Assert.IsTrue(Length(Values) <= 10);

  for I := 0 to High(Values) do
  begin
    Assert.IsTrue(Values[I] >= 1);
    Assert.IsTrue(Values[I] <= 100);
  end;
end;

procedure TCollectionHelperTests.TestArrayOfStringsHelper;
var
  ArrayGen: IValueGenerator;
  Value: TValue;
  Values: TArray<string>;
  I: Integer;
begin
  ArrayGen := THypothesis.ArrayOfStrings(3, 7, 5, 15, TStringCharSet.Alpha);
  Value := ArrayGen.GenerateValue;
  Values := Value.AsType<TArray<string>>;

  Assert.IsTrue(Length(Values) >= 3);
  Assert.IsTrue(Length(Values) <= 7);

  for I := 0 to High(Values) do
  begin
    Assert.IsTrue(Values[I].Length >= 5, Format('String[%d] too short: %d', [I, Values[I].Length]));
    Assert.IsTrue(Values[I].Length <= 15, Format('String[%d] too long: %d', [I, Values[I].Length]));
  end;
end;

procedure TCollectionHelperTests.TestListOfIntegersHelper;
var
  ListGen: IValueGenerator;
  Value: TValue;
  Values: IList<Int64>;
  I: Integer;
begin
  ListGen := THypothesis.ListOfIntegers(5, 10, 1, 100, False);
  Value := ListGen.GenerateValue;
  Values := Value.AsType<IList<Int64>>;

  Assert.IsTrue(Values.Count >= 5);
  Assert.IsTrue(Values.Count <= 10);

  for I := 0 to Values.Count - 1 do
  begin
    Assert.IsTrue(Values[I] >= 1);
    Assert.IsTrue(Values[I] <= 100);
  end;
end;

procedure TCollectionHelperTests.TestListOfStringsHelper;
var
  ListGen: IValueGenerator;
  Value: TValue;
  Values: IList<string>;
  I: Integer;
begin
  ListGen := THypothesis.ListOfStrings(3, 7, 5, 15, TStringCharSet.Alpha);
  Value := ListGen.GenerateValue;
  Values := Value.AsType<IList<string>>;

  Assert.IsTrue(Values.Count >= 3);
  Assert.IsTrue(Values.Count <= 7);

  for I := 0 to Values.Count - 1 do
  begin
    Assert.IsTrue(Values[I].Length >= 5);
    Assert.IsTrue(Values[I].Length <= 15);
  end;
end;

procedure TCollectionHelperTests.TestDictIntegerToStringHelper;
var
  DictGen: IValueGenerator;
  Value: TValue;
  Dict: IDictionary<Int64, string>;
begin
  DictGen := THypothesis.DictIntegerToString(3, 8, 1, 100, 5, 15, TStringCharSet.Alpha);
  Value := DictGen.GenerateValue;
  Dict := Value.AsType<IDictionary<Int64, string>>;

  Assert.IsTrue(Dict.Count >= 3);
  Assert.IsTrue(Dict.Count <= 8);
end;

procedure TCollectionHelperTests.TestDictStringToIntegerHelper;
var
  DictGen: IValueGenerator;
  Value: TValue;
  Dict: IDictionary<string, Int64>;
begin
  DictGen := THypothesis.DictStringToInteger(3, 8, 5, 15, TStringCharSet.Alpha, 1, 100);
  Value := DictGen.GenerateValue;
  Dict := Value.AsType<IDictionary<string, Int64>>;

  Assert.IsTrue(Dict.Count >= 3);
  Assert.IsTrue(Dict.Count <= 8);
end;

{ TCollectionPropertyTests }

procedure TCollectionPropertyTests.RunTestArraySum;
begin
  THypothesis.Run(Self, 'TestArraySum', [
    THypothesis.ArrayOfIntegers(5, 10, 1, 100)
  ], 50);
end;

procedure TCollectionPropertyTests.TestArraySum(const Values: TArray<Int64>);
var
  Sum: Int64;
  I: Integer;
begin
  Sum := 0;
  for I := 0 to High(Values) do
    Sum := Sum + Values[I];

  // Properties: all values are positive, so sum should be positive
  Assert.IsTrue(Sum > 0, Format('Sum of positive integers should be positive, got %d', [Sum]));
  Assert.IsTrue(Length(Values) >= 5, 'Array should have at least 5 elements');
  Assert.IsTrue(Length(Values) <= 10, 'Array should have at most 10 elements');
end;

procedure TCollectionPropertyTests.RunTestListContains;
begin
  THypothesis.Run(Self, 'TestListContains', [
    THypothesis.ListOfIntegers(5, 10, 1, 100)
  ], 50);
end;

procedure TCollectionPropertyTests.TestListContains(const Values: IList<Int64>);
var
  TestValue: Int64;
begin
  // If list is not empty, first element should be contained
  if Values.Count > 0 then
  begin
    TestValue := Values[0];
    Assert.IsTrue(Values.Contains(TestValue), Format('List should contain its first element %d', [TestValue]));
  end;

  Assert.IsTrue(Values.Count >= 5);
  Assert.IsTrue(Values.Count <= 10);
end;

procedure TCollectionPropertyTests.RunTestArrayConcatenation;
begin
  THypothesis.Run(Self, 'TestArrayConcatenation', [
    THypothesis.ArrayOfIntegers(3, 5, 1, 100),
    THypothesis.ArrayOfIntegers(3, 5, 1, 100)
  ], 50);
end;

procedure TCollectionPropertyTests.TestArrayConcatenation(const A1, A2: TArray<Int64>);
var
  Combined: TArray<Int64>;
  I: Integer;
begin
  // Concatenate arrays
  SetLength(Combined, Length(A1) + Length(A2));
  for I := 0 to High(A1) do
    Combined[I] := A1[I];
  for I := 0 to High(A2) do
    Combined[Length(A1) + I] := A2[I];

  // Property: combined length equals sum of individual lengths
  Assert.AreEqual(Length(A1) + Length(A2), Length(Combined),
                  Format('Combined array length should be %d + %d = %d',
                        [Length(A1), Length(A2), Length(A1) + Length(A2)]));
end;

{ TCollectionAttributePropertyTests }

procedure TCollectionAttributePropertyTests.Run_ArrayGenProperty_Passes;
begin
  Assert.WillNotRaise(
    procedure
    begin
      THypothesis.Run(Self, 'ArrayHasElementsInRange');
    end);
end;

procedure TCollectionAttributePropertyTests.Run_ListGenProperty_Passes;
begin
  Assert.WillNotRaise(
    procedure
    begin
      THypothesis.Run(Self, 'ListHasAlphaElements');
    end);
end;

procedure TCollectionAttributePropertyTests.Run_DictionaryGenProperty_Passes;
begin
  Assert.WillNotRaise(
    procedure
    begin
      THypothesis.Run(Self, 'DictionaryHasNumericValues');
    end);
end;

procedure TCollectionAttributePropertyTests.Run_FailingArrayGenProperty_ReportsMinimalArray;
begin
  var Minimal: TArray<Integer>;
  try
    THypothesis.Run(Self, 'ArrayHasNoElementAbove50');
  except
    on Failure: TPropertyTestFailure do
    begin
      const MinimalValue = Failure.MinimalValues[0];
      Minimal := MinimalValue.AsType<TArray<Integer>>;
    end;
  end;

  Assert.AreEqual(1, Integer(Length(Minimal)), 'The minimal failing array has one element');
  Assert.AreEqual(51, Minimal[0], 'The minimal failing element is 51');
end;

procedure TCollectionAttributePropertyTests.ArrayHasElementsInRange(const Values: TArray<Integer>);
begin
  const HasValidLength = ((Length(Values) >= 2) and (Length(Values) <= 6));
  Assert.IsTrue(HasValidLength, Format('Array length %d is not in [2, 6]', [Length(Values)]));
  for var Value in Values do
  begin
    const IsInRange = ((Value >= 1) and (Value <= 100));
    Assert.IsTrue(IsInRange, Format('Element %d is not in [1, 100]', [Value]));
  end;
end;

procedure TCollectionAttributePropertyTests.ListHasAlphaElements(const Values: IList<string>);
begin
  const HasValidCount = ((Values.Count >= 1) and (Values.Count <= 4));
  Assert.IsTrue(HasValidCount, Format('List count %d is not in [1, 4]', [Values.Count]));
  for var Text in Values do
  begin
    const HasValidLength = ((Text.Length >= 1) and (Text.Length <= 5));
    Assert.IsTrue(HasValidLength, Format('Element "%s" does not have 1 to 5 characters', [Text]));
  end;
end;

procedure TCollectionAttributePropertyTests.DictionaryHasNumericValues(const Values: IDictionary<Int64, string>);
begin
  const HasValidCount = ((Values.Count >= 2) and (Values.Count <= 3));
  Assert.IsTrue(HasValidCount, Format('Dictionary count %d is not in [2, 3]', [Values.Count]));
  for var Pair in Values do
  begin
    const IsValidKey = ((Pair.Key >= 1) and (Pair.Key <= 50));
    const IsValidValue = ((Pair.Value.Length >= 1) and (Pair.Value.Length <= 3));
    Assert.IsTrue(IsValidKey, Format('Key %d is not in [1, 50]', [Pair.Key]));
    Assert.IsTrue(IsValidValue, Format('Value "%s" does not have 1 to 3 characters', [Pair.Value]));
  end;
end;

procedure TCollectionAttributePropertyTests.ArrayHasNoElementAbove50(const Values: TArray<Integer>);
begin
  for var Value in Values do
  begin
    const IsTooLarge = (Value > 50);
    Assert.IsFalse(IsTooLarge, Format('Element %d is above 50', [Value]));
  end;
end;

{ TCollectionShrinkTests }

function TCollectionShrinkTests.ShrinkWhileFailing(const Generator: IValueGenerator;
                                                   const Value: TValue;
                                                   const PropertyHolds: TFunc<TValue, Boolean>): TValue;
const
  MaxRounds = 10000;
begin
  Result := Value;

  for var Attempt := 1 to MaxRounds do
  begin
    const Candidates = Generator.Shrink(Result);
    const FailingCandidate = Candidates.FirstOrDefault(function(const Candidate: TValue): Boolean
                                                       begin
                                                         Result := not PropertyHolds(Candidate);
                                                       end,
                                                       TValue.Empty);
    if FailingCandidate.IsEmpty then
      Exit;

    Result := FailingCandidate;
  end;

  Assert.Fail('Shrinking did not finish');
end;

function TCollectionShrinkTests.ElementGenerator: IValueGenerator;
begin
  Result := TIntegerGenerator.Create(0, 100);
end;

procedure TCollectionShrinkTests.Shrink_Array_TriesShorterArraysFirst;
begin
  const Generator: IValueGenerator = TArrayGenerator.Create(1, 10, ElementGenerator, TypeInfo(Int64));
  const Original: TArray<Int64> = [50, 60, 70];

  const Candidates = Generator.Shrink(TValue.From<TArray<Int64>>(Original));

  Assert.IsTrue(Candidates.Count > 0, 'An array above MinCount must have shrink candidates');
  const FirstCandidate = Candidates.First;
  const IsShorter = (FirstCandidate.GetArrayLength < Length(Original));
  Assert.IsTrue(IsShorter, 'The first candidate must be a shorter array');
end;

procedure TCollectionShrinkTests.Shrink_Array_ShrinksElementsWithElementGenerator;
begin
  const Generator: IValueGenerator = TArrayGenerator.Create(3, 10, ElementGenerator, TypeInfo(Int64));
  const Original: TArray<Int64> = [50, 60, 70];

  const Candidates = Generator.Shrink(TValue.From<TArray<Int64>>(Original));

  const HasZeroedFirstElement = Candidates.Any(function(const Candidate: TValue): Boolean
                                               begin
                                                 const Elements = Candidate.AsType<TArray<Int64>>;
                                                 Result := ((Length(Elements) = 3) and (Elements[0] = 0));
                                               end);
  Assert.IsTrue(HasZeroedFirstElement, 'The element generator must shrink 50 towards 0');
end;

procedure TCollectionShrinkTests.Shrink_ArrayAtMinCount_KeepsMinCount;
begin
  const Generator: IValueGenerator = TArrayGenerator.Create(2, 10, ElementGenerator, TypeInfo(Int64));
  const Original: TArray<Int64> = [50, 60];

  const Candidates = Generator.Shrink(TValue.From<TArray<Int64>>(Original));

  const AllKeepMinCount = Candidates.All(function(const Candidate: TValue): Boolean
                                         begin
                                           Result := (Candidate.GetArrayLength = 2);
                                         end);
  Assert.IsTrue(Candidates.Count > 0, 'Elements must still shrink at MinCount');
  Assert.IsTrue(AllKeepMinCount, 'No candidate may drop below MinCount');
end;

procedure TCollectionShrinkTests.Shrink_FailingArray_FindsMinimalExample;
begin
  const Generator: IValueGenerator = TArrayGenerator.Create(0, 10, ElementGenerator, TypeInfo(Int64));
  const Original: TArray<Int64> = [10, 80, 3, 99, 42];

  const Minimal = ShrinkWhileFailing(Generator,
                                     TValue.From<TArray<Int64>>(Original),
                                     function(Value: TValue): Boolean
                                     begin
                                       Result := True;
                                       const Elements = Value.AsType<TArray<Int64>>;
                                       for var Element in Elements do
                                       begin
                                         const IsTooLarge = (Element > 50);
                                         if IsTooLarge then
                                           Exit(False);
                                       end;
                                     end);

  const Elements = Minimal.AsType<TArray<Int64>>;
  Assert.AreEqual(1, Integer(Length(Elements)), 'The minimal failing array has one element');
  Assert.AreEqual<Int64>(51, Elements[0], 'The minimal failing element is 51');
end;

procedure TCollectionShrinkTests.Shrink_FailingList_FindsMinimalExample;
begin
  const Generator: IValueGenerator = TListGenerator.Create(0, 10, ElementGenerator, TypeInfo(Int64));
  const Original = TCollections.CreateList<Int64>([5, 17, 99, 42]);

  const Minimal = ShrinkWhileFailing(Generator,
                                     TValue.From<IList<Int64>>(Original),
                                     function(Value: TValue): Boolean
                                     begin
                                       const Elements = Value.AsType<IList<Int64>>;
                                       Result := (Elements.Count < 3);
                                     end);

  const Elements = Minimal.AsType<IList<Int64>>;
  Assert.AreEqual(3, Elements.Count, 'The minimal failing list has three elements');
  const AllZero = Elements.All(function(const Element: Int64): Boolean
                               begin
                                 Result := (Element = 0);
                               end);
  Assert.IsTrue(AllZero, 'Every element of the minimal failing list is 0');
end;

procedure TCollectionShrinkTests.Shrink_Dictionary_RemovesEntriesAndShrinksValues;
begin
  const KeyGenerator: IValueGenerator = TIntegerGenerator.Create(0, 1000);
  const ValueGenerator: IValueGenerator = TStringGenerator.Create(0, 10, TStringCharSet.Alpha);
  const Generator: IValueGenerator = TDictionaryGenerator.Create(1, 5, KeyGenerator, ValueGenerator,
                                                                 TypeInfo(Int64), TypeInfo(string));
  const Original = TCollections.CreateDictionary<Int64, string>;
  Original.Add(10, 'abc');
  Original.Add(20, 'def');
  Original.Add(30, 'ghi');

  const Candidates = Generator.Shrink(TValue.From<IDictionary<Int64, string>>(Original));

  const HasFewerEntries = Candidates.Any(function(const Candidate: TValue): Boolean
                                         begin
                                           const Dictionary = Candidate.AsType<IDictionary<Int64, string>>;
                                           Result := (Dictionary.Count < 3);
                                         end);
  const HasShorterValue = Candidates.Any(function(const Candidate: TValue): Boolean
                                         begin
                                           const Dictionary = Candidate.AsType<IDictionary<Int64, string>>;
                                           Result := ((Dictionary.Count = 3) and Dictionary.ContainsValue(''));
                                         end);
  Assert.IsTrue(HasFewerEntries, 'Shrinking must try dictionaries with fewer entries');
  Assert.IsTrue(HasShorterValue, 'Shrinking must shrink values with the value generator');
end;

procedure TCollectionShrinkTests.Shrink_FailingDictionary_FindsMinimalExample;
begin
  const KeyGenerator: IValueGenerator = TIntegerGenerator.Create(0, 1000);
  const ValueGenerator: IValueGenerator = TStringGenerator.Create(0, 10, TStringCharSet.Alpha);
  const Generator: IValueGenerator = TDictionaryGenerator.Create(0, 5, KeyGenerator, ValueGenerator,
                                                                 TypeInfo(Int64), TypeInfo(string));
  const Original = TCollections.CreateDictionary<Int64, string>;
  Original.Add(17, 'xy');
  Original.Add(250, 'hello');
  Original.Add(999, 'q');

  const Minimal = ShrinkWhileFailing(Generator,
                                     TValue.From<IDictionary<Int64, string>>(Original),
                                     function(Value: TValue): Boolean
                                     begin
                                       const Dictionary = Value.AsType<IDictionary<Int64, string>>;
                                       const Values = Dictionary.Values;
                                       Result := (not Values.Any(function(const Text: string): Boolean
                                                                 begin
                                                                   Result := (Text.Length >= 3);
                                                                 end));
                                     end);

  const Dictionary = Minimal.AsType<IDictionary<Int64, string>>;
  Assert.AreEqual(1, Dictionary.Count, 'The minimal failing dictionary has one entry');
  Assert.IsTrue(Dictionary.ContainsKey(0), 'The key of the minimal entry shrinks to 0');
  Assert.AreEqual('aaa', Dictionary[0], 'The value of the minimal entry shrinks to "aaa"');
end;

{ TCollectionBoundsTests }

procedure TCollectionBoundsTests.GenerateValue_KeySpaceEqualsMinCount_ReturnsMinCountEntries;
begin
  const KeyGenerator: IValueGenerator = TIntegerGenerator.Create(1, 5);
  const ValueGenerator: IValueGenerator = TStringGenerator.Create(1, 3, TStringCharSet.Alpha);
  const Generator: IValueGenerator = TDictionaryGenerator.Create(5, 5, KeyGenerator, ValueGenerator,
                                                                 TypeInfo(Int64), TypeInfo(string));

  for var Iteration := 1 to 50 do
  begin
    const Dictionary = Generator.GenerateValue.AsType<IDictionary<Int64, string>>;

    Assert.AreEqual(5, Dictionary.Count, Format('Iteration %d: the dictionary must hold MinCount entries', [Iteration]));
  end;
end;

procedure TCollectionBoundsTests.GenerateValue_KeySpaceSmallerThanMinCount_RaisesArgumentException;
begin
  const KeyGenerator: IValueGenerator = TIntegerGenerator.Create(1, 3);
  const ValueGenerator: IValueGenerator = TStringGenerator.Create(1, 3, TStringCharSet.Alpha);
  const Generator: IValueGenerator = TDictionaryGenerator.Create(5, 5, KeyGenerator, ValueGenerator,
                                                                 TypeInfo(Int64), TypeInfo(string));

  Assert.WillRaise(
    procedure
    begin
      Generator.GenerateValue;
    end,
    EArgumentException);
end;

procedure TCollectionBoundsTests.Create_InvalidCountBounds_RaisesArgumentOutOfRange(const MinCount: Integer; const MaxCount: Integer);
begin
  const Element: IValueGenerator = TIntegerGenerator.Create(0, 100);

  Assert.WillRaise(
    procedure
    begin
      TArrayGenerator.Create(MinCount, MaxCount, Element, TypeInfo(Int64));
    end,
    EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      TListGenerator.Create(MinCount, MaxCount, Element, TypeInfo(Int64));
    end,
    EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      TDictionaryGenerator.Create(MinCount, MaxCount, Element, Element, TypeInfo(Int64), TypeInfo(Int64));
    end,
    EArgumentOutOfRangeException);
end;

end.
