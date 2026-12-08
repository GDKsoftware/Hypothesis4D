unit Hypothesis.Generators.Integers.Tests;

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Rtti,
  Spring.Collections,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Generators.Integers;

type
  [TestFixture]
  TIntegerGeneratorTests = class
  private
    function GenerateMany(const Generator: IValueGenerator; const Count: Integer): IList<Int64>;

  public
    [Test]
    procedure GenerateValue_FullInt64Range_ProducesValuesOnBothSidesOfZero;

    [Test]
    procedure GenerateValue_DefaultNegativeRange_ProducesDistinctNegativeValues;

    [Test]
    [TestCase('Bottom of Int64', '-9223372036854775808,-9223372036854775806')]
    [TestCase('Top of Int64', '9223372036854775805,9223372036854775807')]
    [TestCase('Around zero', '-1,1')]
    procedure GenerateValue_NarrowRange_CoversEveryValue(const Min: Int64; const Max: Int64);

    [Test]
    procedure Create_MinAboveMax_RaisesArgumentOutOfRange;

    [Test]
    procedure Create_OnlyZeroWithExcludeZero_RaisesArgumentOutOfRange;

    [Test]
    procedure Shrink_LowestInt64_ReturnsCandidatesCloserToZero;
  end;

implementation

const
  SampleCount = 1000;

function TIntegerGeneratorTests.GenerateMany(const Generator: IValueGenerator; const Count: Integer): IList<Int64>;
begin
  Result := TCollections.CreateList<Int64>;
  for var Iteration := 1 to Count do
  begin
    const Value = Generator.GenerateValue;
    Result.Add(Value.AsInt64);
  end;
end;

procedure TIntegerGeneratorTests.GenerateValue_FullInt64Range_ProducesValuesOnBothSidesOfZero;
begin
  const Generator: IValueGenerator = TIntegerGenerator.Create(Low(Int64), High(Int64));

  const Values = GenerateMany(Generator, SampleCount);

  const Negatives = Values.Where(function(const Value: Int64): Boolean
                                 begin
                                   Result := (Value < 0);
                                 end);
  const Positives = Values.Where(function(const Value: Int64): Boolean
                                 begin
                                   Result := (Value > 0);
                                 end);
  const HasManyNegatives = (Negatives.Count > SampleCount div 4);
  const HasManyPositives = (Positives.Count > SampleCount div 4);
  Assert.IsTrue(HasManyNegatives, Format('Expected about half negative values, got %d', [Negatives.Count]));
  Assert.IsTrue(HasManyPositives, Format('Expected about half positive values, got %d', [Positives.Count]));
end;

procedure TIntegerGeneratorTests.GenerateValue_DefaultNegativeRange_ProducesDistinctNegativeValues;
begin
  const Generator: IValueGenerator = TIntegerGenerator.Create(Low(Int64), -1);

  const Values = GenerateMany(Generator, SampleCount);

  const AllNegative = Values.All(function(const Value: Int64): Boolean
                                 begin
                                   Result := (Value < 0);
                                 end);
  const Distinct = TCollections.CreateSet<Int64>(Values);
  const IsMostlyDistinct = (Distinct.Count > SampleCount div 2);
  Assert.IsTrue(AllNegative, 'Every value must be negative');
  Assert.IsTrue(IsMostlyDistinct, Format('Expected mostly distinct values, got %d', [Distinct.Count]));
end;

procedure TIntegerGeneratorTests.GenerateValue_NarrowRange_CoversEveryValue(const Min: Int64; const Max: Int64);
begin
  const Generator: IValueGenerator = TIntegerGenerator.Create(Min, Max);

  const Values = GenerateMany(Generator, SampleCount);

  const AllInRange = Values.All(function(const Value: Int64): Boolean
                                begin
                                  Result := ((Value >= Min) and (Value <= Max));
                                end);
  const Distinct = TCollections.CreateSet<Int64>(Values);
  Assert.IsTrue(AllInRange, 'Every value must lie within the range');
  Assert.AreEqual(3, Distinct.Count, 'Each of the three values must be generated');
end;

procedure TIntegerGeneratorTests.Create_MinAboveMax_RaisesArgumentOutOfRange;
begin
  Assert.WillRaise(
    procedure
    begin
      TIntegerGenerator.Create(10, 1);
    end,
    EArgumentOutOfRangeException);
end;

procedure TIntegerGeneratorTests.Create_OnlyZeroWithExcludeZero_RaisesArgumentOutOfRange;
begin
  Assert.WillRaise(
    procedure
    begin
      TIntegerGenerator.Create(0, 0, True);
    end,
    EArgumentOutOfRangeException);
end;

procedure TIntegerGeneratorTests.Shrink_LowestInt64_ReturnsCandidatesCloserToZero;
begin
  const Generator: IValueGenerator = TIntegerGenerator.Create(Low(Int64), -1);

  const Candidates = Generator.Shrink(TValue.From<Int64>(Low(Int64)));

  const AllCloserToZero = Candidates.All(function(const Candidate: TValue): Boolean
                                         begin
                                           Result := ((Candidate.AsInt64 > Low(Int64)) and (Candidate.AsInt64 < 0));
                                         end);
  Assert.IsTrue(Candidates.Count > 0, 'The lowest Int64 must have shrink candidates');
  Assert.IsTrue(AllCloserToZero, 'Every candidate must lie between Low(Int64) and zero');
end;

end.
