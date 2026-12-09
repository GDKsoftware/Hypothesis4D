unit Hypothesis.Core.Tests;

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Math,
  Spring.Collections,
  Hypothesis.Attributes,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Runner;

type
  [TestFixture]
  TIntegerPropertyTests = class
  public
    [Test]
    procedure RunTestReversePreservesSign;

    [ForAll(100)]
    procedure TestReversePreservesSign([IntRange(-1000, 1000)] const Value: Integer);

    [Test]
    procedure RunTestAdditionIsCommutative;

    [ForAll(100)]
    procedure TestAdditionIsCommutative([IntRange(-1000, 1000)] const A: Integer;
                                        [IntRange(-1000, 1000)] const B: Integer);

    [Test]
    procedure RunTestAbsoluteValueIsNonNegative;

    [ForAll(100)]
    procedure TestAbsoluteValueIsNonNegative([IntRange(Low(Integer) + 1, High(Integer) - 1)] const Value: Integer);

    [Test]
    procedure RunTestPositiveValuesArePositive;

    [ForAll(100)]
    procedure TestPositiveValuesArePositive([IntPositive(10000)] const Value: Integer);

    [Test]
    procedure RunTestNegativeValuesAreNegative;

    [ForAll(100)]
    procedure TestNegativeValuesAreNegative([IntNegative(-10000)] const Value: Integer);

    [Test]
    procedure RunTestNonZeroValuesAreNotZero;

    [ForAll(100)]
    procedure TestNonZeroValuesAreNotZero([IntNonZero(-1000, 1000)] const Value: Integer);
  end;

  [TestFixture]
  TBooleanPropertyTests = class
  public
    [Test]
    procedure RunTestDoubleNegation;

    [ForAll(100)]
    procedure TestDoubleNegation([Boolean] const Value: Boolean);

    [Test]
    procedure RunTestAndIsCommutative;

    [ForAll(100)]
    procedure TestAndIsCommutative([Boolean] const A: Boolean;
                                   [Boolean] const B: Boolean);

    [Test]
    procedure RunTestOrIsCommutative;

    [ForAll(100)]
    procedure TestOrIsCommutative([Boolean] const A: Boolean;
                                  [Boolean] const B: Boolean);

    [Test]
    procedure RunTestDeMorganAnd;

    [ForAll(100)]
    procedure TestDeMorganAnd([Boolean] const A: Boolean;
                              [Boolean] const B: Boolean);

    [Test]
    procedure RunTestDeMorganOr;

    [ForAll(100)]
    procedure TestDeMorganOr([Boolean] const A: Boolean;
                             [Boolean] const B: Boolean);
  end;

  [TestFixture]
  TFloatPropertyTests = class
  public
    [Test]
    procedure RunTestAdditionIsCommutative;

    [ForAll(100)]
    procedure TestAdditionIsCommutative([FloatRange(-1000.0, 1000.0)] const A: Double;
                                        [FloatRange(-1000.0, 1000.0)] const B: Double);

    [Test]
    procedure RunTestAbsoluteValueIsPositive;

    [ForAll(100)]
    procedure TestAbsoluteValueIsPositive([FloatRange(-1000.0, 1000.0)] const Value: Double);

    [Test]
    procedure RunTestSqrtSquare;

    [ForAll(100)]
    procedure TestSqrtSquare([FloatPositive(1000.0)] const Value: Double);

    [Test]
    procedure RunTestUnitIntervalBounds;

    [ForAll(100)]
    procedure TestUnitIntervalBounds([FloatUnit] const Value: Double);

    [Test]
    procedure RunTestPositiveValuesArePositive;

    [ForAll(100)]
    procedure TestPositiveValuesArePositive([FloatPositive(1000.0)] const Value: Double);

    [Test]
    procedure RunTestNegativeValuesAreNegative;

    [ForAll(100)]
    procedure TestNegativeValuesAreNegative([FloatNegative(-1000.0)] const Value: Double);
  end;

  [TestFixture]
  TDateTimePropertyTests = class
  public
    [Test]
    procedure RunTestDateAddSubtract;

    [ForAll(100)]
    procedure TestDateAddSubtract([DateRange(1900, 2100)] const Date: TDate);

    [Test]
    procedure RunTestDateOrdering;

    [ForAll(100)]
    procedure TestDateOrdering([DateRange(1900, 2100)] const Date1: TDate;
                               [DateRange(1900, 2100)] const Date2: TDate);

    [Test]
    procedure RunTestTimeWithinDay;

    [ForAll(100)]
    procedure TestTimeWithinDay([TimeRange] const Time: TTime);

    [Test]
    procedure RunTestDateTimeComponents;

    [ForAll(100)]
    procedure TestDateTimeComponents([DateTimeRange(1900, 2100)] const DT: TDateTime);

    [Test]
    procedure RunTestRecentDatesAreRecent;

    [ForAll(100)]
    procedure TestRecentDatesAreRecent([DateRecent(30)] const RecentDate: TDate);
  end;

  [TestFixture]
  TStringPropertyTests = class
  public
    [Test]
    procedure RunTestReverseOfReverseIsIdentity;

    [ForAll(100)]
    procedure TestReverseOfReverseIsIdentity([StringAlpha(0, 100)] const Text: string);

    [Test]
    procedure RunTestConcatenationLength;

    [ForAll(100)]
    procedure TestConcatenationLength([StringAlpha(0, 50)] const A: string;
                                      [StringAlpha(0, 50)] const B: string);

    [Test]
    procedure RunTestUpperCaseIsIdempotent;

    [ForAll(100)]
    procedure TestUpperCaseIsIdempotent([StringAlpha(0, 100)] const Text: string);

    [Test]
    procedure RunTestAlphaStringContainsOnlyLetters;

    [ForAll(100)]
    procedure TestAlphaStringContainsOnlyLetters([StringAlpha(1, 50)] const Text: string);

    [Test]
    procedure RunTestNumericStringContainsOnlyDigits;

    [ForAll(100)]
    procedure TestNumericStringContainsOnlyDigits([StringNumeric(1, 50)] const Text: string);

    [Test]
    procedure RunTestEmptyStringHandling;

    [ForAll(100)]
    procedure TestEmptyStringHandling([StringGen(0, 100)] const Text: string);

    [Test]
    procedure RunTestAsciiStringContainsOnlyAscii;

    [ForAll(100)]
    procedure TestAsciiStringContainsOnlyAscii([StringAscii(1, 50)] const Text: string);

    [Test]
    procedure RunTestUnicodeStringNotEmpty;

    [ForAll(100)]
    procedure TestUnicodeStringNotEmpty([StringUnicode(1, 50)] const Text: string);

    [Test]
    procedure RunTestEmailFormat;

    [ForAll(100)]
    procedure TestEmailFormat([StringEmail] const Email: string);

    [Test]
    procedure RunTestUrlNotEmpty;

    [ForAll(100)]
    procedure TestUrlNotEmpty([StringUrl] const Url: string);

    [Test]
    procedure RunTestRegexPatternLength;

    [ForAll(100)]
    procedure TestRegexPatternLength([StringRegex('[a-z][a-z][a-z][0-9][0-9]')] const Text: string);
  end;

  [TestFixture]
  TCombinedPropertyTests = class
  public
    [Test]
    procedure RunTestStringRepetition;

    [ForAll(100)]
    procedure TestStringRepetition([StringAlpha(1, 20)] const Text: string;
                                   [IntPositive(10)] const Count: Integer);

    [Test]
    procedure RunTestSubstringLength;

    [ForAll(100)]
    procedure TestSubstringLength([StringAlpha(5, 50)] const Text: string;
                                  [IntPositive(5)] const Start: Integer);
  end;

  [TestFixture]
  TPropertyRunnerTests = class
  private
    FRecordedValues: IList<Integer>;

    function FailureMessageOf(const PropertyName: string): string;
    function FailureMessageWithGenerator(const PropertyName: string; const Generator: IValueGenerator): string;
    function CaptureFailureMessage(const PropertyName: string; const RunProperty: TProc): string;
    function RecordValuesWithRunnerSeed(const Seed: Integer): IList<Integer>;
    function RecordValuesWithSeedAttribute: IList<Integer>;

  public
    [Test]
    procedure Create_AfterGlobalRandSeedReset_PicksDifferentSeed;

    [Test]
    procedure Run_PassingProperty_LeavesGlobalRandSeedUntouched;

    [Test]
    procedure RunPropertyTest_SameRunnerSeed_GeneratesSameValues;

    [Test]
    procedure Run_SeedAttribute_ReplaysSameValues;

    [Test]
    procedure Run_FailingPropertyWithSeedAttribute_ReportsSeed;

    [Test]
    procedure Run_PropertyRaisesException_ReportsClassAndMessage;

    [Test]
    procedure Run_PropertyCallsAssertPass_RaisesTestPass;

    [Test]
    procedure Run_GeneratorTypeDoesNotMatchParameter_RaisesInvalidCast;

    [Test]
    procedure Run_FailingProperty_RaisesTestFailure;

    [Test]
    procedure Run_FailingFloatProperty_FormatsValueAsNumber;

    [Test]
    procedure Run_FailingDateProperty_FormatsValueAsDate;

    [Test]
    procedure Run_FailingProperty_ReportsParameterNames;

    [Test]
    procedure Run_SmallerValueFailsWithOtherException_KeepsOriginalFailure;

    [Test]
    procedure Run_SmallerValueFailsOtherAssertion_ShrinksAcrossAssertions;

    [Test]
    procedure Run_ArrayElementsDoNotFitParameter_RaisesInvalidCastNamingParameter;

    [Test]
    procedure Run_FloatFailingAboveBoundary_ShrinksToBoundary;

    [Test]
    procedure Run_FailingFloatProperty_FormatsValueWithAllSignificantDigits;

    [Test]
    [TestCase('Array', 'PropertyArrayNeverHolds;Values = [7, 7]', ';')]
    [TestCase('List', 'PropertyListNeverHolds;Values = [7, 7]', ';')]
    [TestCase('Dictionary', 'PropertyDictionaryNeverHolds;Values = {3: ''0''}', ';')]
    procedure Run_FailingCollectionProperty_ReportsElements(const PropertyName: string; const Expected: string);

    procedure PropertyFailsByMagnitude(const Value: Integer);

    procedure PropertyAssertsByMagnitude(const Value: Integer);

    [ForAll(10)]
    procedure PropertyAlwaysHolds([IntRange(0, 100)] const Value: Integer);

    [ForAll(20)]
    procedure PropertyRecordsValue([IntRange(0, 1000000)] const Value: Integer);

    [ForAll(20)]
    [Seed(4242)]
    procedure PropertyRecordsValueWithFixedSeed([IntRange(0, 1000000)] const Value: Integer);

    [ForAll(10)]
    [Seed(99)]
    procedure PropertyNeverHoldsWithFixedSeed([IntRange(0, 100)] const Value: Integer);

    [ForAll(10)]
    procedure PropertyRaisesInvalidOp([IntRange(0, 100)] const Value: Integer);

    [ForAll(10)]
    procedure PropertyCallsAssertPass([IntRange(0, 100)] const Value: Integer);

    [ForAll(10)]
    procedure PropertyWithMismatchedGenerator([StringAlpha(1, 5)] const Value: Integer);

    [ForAll(10)]
    procedure PropertyFloatIsNotOneAndAHalf([FloatRange(1.5, 1.5)] const Value: Double);

    [ForAll(10)]
    procedure PropertyDateIsNever2000([DateRange(2000, 2000)] const Day: TDate);

    [ForAll(10)]
    procedure PropertyCountTextNeverHolds([IntRange(7, 7)] const Count: Integer;
                                          [StringAlpha(3, 3)] const Text: string);

    [ForAll(10)]
    procedure PropertyArrayOfStringsFromIntegers([ArrayGen(1, 3)] [IntRange(1, 9)] const Values: TArray<string>);

    [ForAll(100)]
    procedure PropertyFloatIsAtMostHalf([FloatUnit] const Value: Double);

    [ForAll(1)]
    procedure PropertyFloatIsNeverJustAboveOne([FloatRange(1.0000000000000002, 1.0000000000000002)] const Value: Double);

    [ForAll(10)]
    procedure PropertyArrayNeverHolds([ArrayGen(2, 2)] [IntRange(7, 7)] const Values: TArray<Integer>);

    [ForAll(10)]
    procedure PropertyListNeverHolds([ListGen(2, 2)] [IntRange(7, 7)] const Values: IList<Int64>);

    [ForAll(10)]
    procedure PropertyDictionaryNeverHolds([DictionaryGen(1, 1)] [IntRange(3, 3)] [StringNumeric(1, 1)] const Values: IDictionary<Int64, string>);
  end;

implementation

uses
  System.DateUtils,
  System.Rtti,
  DUnitX.Exceptions,
  Hypothesis.Core,
  Hypothesis.Exceptions;

type
  THalvingGenerator = class(TInterfacedObject, IValueGenerator)
  public
    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

const
  FloatPropertyName = 'PropertyFloatIsNotOneAndAHalf';
  HalvingStartValue = 1000;
  LargeValueThreshold = 100;
  LargeValueMessage = 'Large value %d';
  FloatBoundary = 0.5;
  FloatShrinkTolerance = 1e-6;

function THalvingGenerator.GenerateValue: TValue;
begin
  Result := TValue.From<Integer>(HalvingStartValue);
end;

function THalvingGenerator.Shrink(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;

  const Current = Value.AsInteger;
  const CanShrink = (Current > 0);
  if CanShrink then
  begin
    Result.Add(TValue.From<Integer>(0));
    Result.Add(TValue.From<Integer>(Current div 2));
  end;
end;

function ReverseInteger(const Value: Integer): Integer;
var
  AbsValue: Integer;
  IsNegative: Boolean;
begin
  Result := 0;
  AbsValue := Abs(Value);
  IsNegative := (Value < 0);

  while AbsValue > 0 do
  begin
    Result := Result * 10 + (AbsValue mod 10);
    AbsValue := AbsValue div 10;
  end;

  if IsNegative then
    Result := -Result;
end;

function ReverseString(const Text: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := Text.Length downto 1 do
    Result := Result + Text[I];
end;

function IsAlpha(const Ch: Char): Boolean;
begin
  Result := ((Ch >= 'A') and (Ch <= 'Z')) or ((Ch >= 'a') and (Ch <= 'z'));
end;

function IsNumeric(const Ch: Char): Boolean;
begin
  Result := (Ch >= '0') and (Ch <= '9');
end;

procedure TBooleanPropertyTests.RunTestDoubleNegation;
begin
  THypothesis.Run(Self, 'TestDoubleNegation');
end;

procedure TBooleanPropertyTests.RunTestAndIsCommutative;
begin
  THypothesis.Run(Self, 'TestAndIsCommutative');
end;

procedure TBooleanPropertyTests.RunTestOrIsCommutative;
begin
  THypothesis.Run(Self, 'TestOrIsCommutative');
end;

procedure TBooleanPropertyTests.RunTestDeMorganAnd;
begin
  THypothesis.Run(Self, 'TestDeMorganAnd');
end;

procedure TBooleanPropertyTests.RunTestDeMorganOr;
begin
  THypothesis.Run(Self, 'TestDeMorganOr');
end;

procedure TBooleanPropertyTests.TestDoubleNegation(const Value: Boolean);
begin
  Assert.AreEqual(Value, not (not Value), 'Double negation should equal original value');
end;

procedure TBooleanPropertyTests.TestAndIsCommutative(const A: Boolean; const B: Boolean);
begin
  Assert.AreEqual(A and B, B and A, 'Boolean AND should be commutative');
end;

procedure TBooleanPropertyTests.TestOrIsCommutative(const A: Boolean; const B: Boolean);
begin
  Assert.AreEqual(A or B, B or A, 'Boolean OR should be commutative');
end;

procedure TBooleanPropertyTests.TestDeMorganAnd(const A: Boolean; const B: Boolean);
begin
  Assert.AreEqual(not (A and B), (not A) or (not B), 'De Morgan''s law for AND should hold');
end;

procedure TBooleanPropertyTests.TestDeMorganOr(const A: Boolean; const B: Boolean);
begin
  Assert.AreEqual(not (A or B), (not A) and (not B), 'De Morgan''s law for OR should hold');
end;

procedure TFloatPropertyTests.RunTestAdditionIsCommutative;
begin
  THypothesis.Run(Self, 'TestAdditionIsCommutative');
end;

procedure TFloatPropertyTests.RunTestAbsoluteValueIsPositive;
begin
  THypothesis.Run(Self, 'TestAbsoluteValueIsPositive');
end;

procedure TFloatPropertyTests.RunTestSqrtSquare;
begin
  THypothesis.Run(Self, 'TestSqrtSquare');
end;

procedure TFloatPropertyTests.RunTestUnitIntervalBounds;
begin
  THypothesis.Run(Self, 'TestUnitIntervalBounds');
end;

procedure TFloatPropertyTests.RunTestPositiveValuesArePositive;
begin
  THypothesis.Run(Self, 'TestPositiveValuesArePositive');
end;

procedure TFloatPropertyTests.RunTestNegativeValuesAreNegative;
begin
  THypothesis.Run(Self, 'TestNegativeValuesAreNegative');
end;

procedure TFloatPropertyTests.TestAdditionIsCommutative(const A: Double; const B: Double);
const
  Epsilon = 1e-10;
begin
  Assert.IsTrue(Abs((A + B) - (B + A)) < Epsilon,
                Format('Addition should be commutative: %g + %g ≈ %g + %g', [A, B, B, A]));
end;

procedure TFloatPropertyTests.TestAbsoluteValueIsPositive(const Value: Double);
begin
  Assert.IsTrue(Abs(Value) >= 0,
                Format('Absolute value of %g should be non-negative, got %g', [Value, Abs(Value)]));
end;

procedure TFloatPropertyTests.TestSqrtSquare(const Value: Double);
const
  Epsilon = 1e-9;
var
  Square: Double;
  SqrtSquare: Double;
begin
  Square := Value * Value;
  SqrtSquare := Sqrt(Square);

  Assert.IsTrue(Abs(SqrtSquare - Value) < Epsilon,
                Format('Sqrt(%g * %g) should equal %g, got %g', [Value, Value, Value, SqrtSquare]));
end;

procedure TFloatPropertyTests.TestUnitIntervalBounds(const Value: Double);
begin
  Assert.IsTrue((Value >= 0.0) and (Value <= 1.0),
                Format('Value %g should be in [0.0, 1.0]', [Value]));
end;

procedure TFloatPropertyTests.TestPositiveValuesArePositive(const Value: Double);
begin
  Assert.IsTrue(Value > 0,
                Format('Value should be positive, got %g', [Value]));
end;

procedure TFloatPropertyTests.TestNegativeValuesAreNegative(const Value: Double);
begin
  Assert.IsTrue(Value < 0,
                Format('Value should be negative, got %g', [Value]));
end;

procedure TDateTimePropertyTests.RunTestDateAddSubtract;
begin
  THypothesis.Run(Self, 'TestDateAddSubtract');
end;

procedure TDateTimePropertyTests.RunTestDateOrdering;
begin
  THypothesis.Run(Self, 'TestDateOrdering');
end;

procedure TDateTimePropertyTests.RunTestTimeWithinDay;
begin
  THypothesis.Run(Self, 'TestTimeWithinDay');
end;

procedure TDateTimePropertyTests.RunTestDateTimeComponents;
begin
  THypothesis.Run(Self, 'TestDateTimeComponents');
end;

procedure TDateTimePropertyTests.RunTestRecentDatesAreRecent;
begin
  THypothesis.Run(Self, 'TestRecentDatesAreRecent');
end;

procedure TDateTimePropertyTests.TestDateAddSubtract(const Date: TDate);
var
  DatePlusOne: TDate;
  DateMinusOne: TDate;
begin
  DatePlusOne := Date + 1;
  DateMinusOne := DatePlusOne - 1;

  Assert.AreEqual(Int(Date), Int(DateMinusOne),
                  Format('(Date + 1) - 1 should equal original date', []));
end;

procedure TDateTimePropertyTests.TestDateOrdering(const Date1: TDate; const Date2: TDate);
var
  DaysDiff: Int64;
begin
  DaysDiff := DaysBetween(Date1, Date2);
  Assert.IsTrue(DaysDiff >= 0,
                Format('DaysBetween should always be non-negative, got %d', [DaysDiff]));
end;

procedure TDateTimePropertyTests.TestTimeWithinDay(const Time: TTime);
begin
  Assert.IsTrue((Time >= 0) and (Time < 1.0),
                Format('Time %g should be in range [0.0, 1.0)', [Time]));
end;

procedure TDateTimePropertyTests.TestDateTimeComponents(const DT: TDateTime);
var
  Year, Month, Day: Word;
  Hour, Min, Sec, MSec: Word;
  Reconstructed: TDateTime;
const
  Epsilon = 0.001; // 1 millisecond tolerance
begin
  DecodeDate(DT, Year, Month, Day);
  DecodeTime(DT, Hour, Min, Sec, MSec);

  Assert.IsTrue((Year >= 1900) and (Year <= 2100),
                Format('Year %d should be in valid range', [Year]));
  Assert.IsTrue((Month >= 1) and (Month <= 12),
                Format('Month %d should be in valid range', [Month]));
  Assert.IsTrue((Day >= 1) and (Day <= 31),
                Format('Day %d should be in valid range', [Day]));

  // Verify we can reconstruct the datetime
  Reconstructed := EncodeDate(Year, Month, Day) + EncodeTime(Hour, Min, Sec, MSec);
  Assert.IsTrue(Abs(DT - Reconstructed) < Epsilon,
                Format('Reconstructed datetime should match original within %g', [Epsilon]));
end;

procedure TDateTimePropertyTests.TestRecentDatesAreRecent(const RecentDate: TDate);
begin
  const Today = Date;
  const IsWithinLastThirtyDays = ((RecentDate >= Today - 30) and (RecentDate <= Today));

  Assert.IsTrue(IsWithinLastThirtyDays,
                Format('%s is not within the 30 days up to %s', [DateToStr(RecentDate), DateToStr(Today)]));
end;

procedure TIntegerPropertyTests.RunTestReversePreservesSign;
begin
  THypothesis.Run(Self, 'TestReversePreservesSign');
end;

procedure TIntegerPropertyTests.RunTestAdditionIsCommutative;
begin
  THypothesis.Run(Self, 'TestAdditionIsCommutative');
end;

procedure TIntegerPropertyTests.RunTestAbsoluteValueIsNonNegative;
begin
  THypothesis.Run(Self, 'TestAbsoluteValueIsNonNegative');
end;

procedure TIntegerPropertyTests.RunTestPositiveValuesArePositive;
begin
  THypothesis.Run(Self, 'TestPositiveValuesArePositive');
end;

procedure TIntegerPropertyTests.RunTestNegativeValuesAreNegative;
begin
  THypothesis.Run(Self, 'TestNegativeValuesAreNegative');
end;

procedure TIntegerPropertyTests.RunTestNonZeroValuesAreNotZero;
begin
  THypothesis.Run(Self, 'TestNonZeroValuesAreNotZero');
end;

procedure TIntegerPropertyTests.TestReversePreservesSign(const Value: Integer);
var
  Reversed: Integer;
begin
  Reversed := ReverseInteger(Value);

  if Value > 0 then
    Assert.IsTrue(Reversed > 0, Format('Reversing positive %d should give positive result, got %d', [Value, Reversed]))
  else if Value < 0 then
    Assert.IsTrue(Reversed < 0, Format('Reversing negative %d should give negative result, got %d', [Value, Reversed]))
  else
    Assert.AreEqual(0, Reversed, 'Reversing zero should give zero');
end;

procedure TIntegerPropertyTests.TestAdditionIsCommutative(const A: Integer; const B: Integer);
var
  Sum1: Int64;
  Sum2: Int64;
begin
  Sum1 := Int64(A) + Int64(B);
  Sum2 := Int64(B) + Int64(A);

  Assert.AreEqual(Sum1, Sum2, Format('Addition should be commutative: %d + %d = %d + %d', [A, B, B, A]));
end;

procedure TIntegerPropertyTests.TestAbsoluteValueIsNonNegative(const Value: Integer);
var
  AbsValue: Int64;
begin
  AbsValue := Abs(Int64(Value));

  Assert.IsTrue(AbsValue >= 0, Format('Absolute value of %d should be non-negative, got %d', [Value, AbsValue]));
end;

procedure TIntegerPropertyTests.TestPositiveValuesArePositive(const Value: Integer);
begin
  Assert.IsTrue(Value > 0, Format('Value should be positive, got %d', [Value]));
end;

procedure TIntegerPropertyTests.TestNegativeValuesAreNegative(const Value: Integer);
begin
  Assert.IsTrue(Value < 0, Format('Value should be negative, got %d', [Value]));
end;

procedure TIntegerPropertyTests.TestNonZeroValuesAreNotZero(const Value: Integer);
begin
  Assert.AreNotEqual(0, Value, 'Value should not be zero');
end;

procedure TStringPropertyTests.RunTestReverseOfReverseIsIdentity;
begin
  THypothesis.Run(Self, 'TestReverseOfReverseIsIdentity');
end;

procedure TStringPropertyTests.RunTestConcatenationLength;
begin
  THypothesis.Run(Self, 'TestConcatenationLength');
end;

procedure TStringPropertyTests.RunTestUpperCaseIsIdempotent;
begin
  THypothesis.Run(Self, 'TestUpperCaseIsIdempotent');
end;

procedure TStringPropertyTests.RunTestAlphaStringContainsOnlyLetters;
begin
  THypothesis.Run(Self, 'TestAlphaStringContainsOnlyLetters');
end;

procedure TStringPropertyTests.RunTestNumericStringContainsOnlyDigits;
begin
  THypothesis.Run(Self, 'TestNumericStringContainsOnlyDigits');
end;

procedure TStringPropertyTests.RunTestEmptyStringHandling;
begin
  THypothesis.Run(Self, 'TestEmptyStringHandling');
end;

procedure TStringPropertyTests.RunTestAsciiStringContainsOnlyAscii;
begin
  THypothesis.Run(Self, 'TestAsciiStringContainsOnlyAscii');
end;

procedure TStringPropertyTests.RunTestUnicodeStringNotEmpty;
begin
  THypothesis.Run(Self, 'TestUnicodeStringNotEmpty');
end;

procedure TStringPropertyTests.RunTestEmailFormat;
begin
  THypothesis.Run(Self, 'TestEmailFormat');
end;

procedure TStringPropertyTests.RunTestUrlNotEmpty;
begin
  THypothesis.Run(Self, 'TestUrlNotEmpty');
end;

procedure TStringPropertyTests.RunTestRegexPatternLength;
begin
  THypothesis.Run(Self, 'TestRegexPatternLength');
end;

procedure TStringPropertyTests.TestReverseOfReverseIsIdentity(const Text: string);
var
  Reversed: string;
  DoubleReversed: string;
begin
  Reversed := ReverseString(Text);
  DoubleReversed := ReverseString(Reversed);

  Assert.AreEqual(Text, DoubleReversed, 'Reverse of reverse should equal original text');
end;

procedure TStringPropertyTests.TestConcatenationLength(const A: string; const B: string);
var
  Combined: string;
begin
  Combined := A + B;

  Assert.AreEqual(A.Length + B.Length, Combined.Length, Format('Concatenation length should equal sum of parts: %d + %d', [A.Length, B.Length]));
end;

procedure TStringPropertyTests.TestUpperCaseIsIdempotent(const Text: string);
var
  Upper1: string;
  Upper2: string;
begin
  Upper1 := Text.ToUpper;
  Upper2 := Upper1.ToUpper;

  Assert.AreEqual(Upper1, Upper2, 'Uppercase should be idempotent');
end;

procedure TStringPropertyTests.TestAlphaStringContainsOnlyLetters(const Text: string);
var
  I: Integer;
begin
  for I := 1 to Text.Length do
  begin
    Assert.IsTrue(IsAlpha(Text[I]), Format('Character at position %d should be a letter, got %s', [I, Text[I]]));
  end;
end;

procedure TStringPropertyTests.TestNumericStringContainsOnlyDigits(const Text: string);
var
  I: Integer;
begin
  for I := 1 to Text.Length do
  begin
    Assert.IsTrue(IsNumeric(Text[I]), Format('Character at position %d should be a digit, got %s', [I, Text[I]]));
  end;
end;

procedure TStringPropertyTests.TestEmptyStringHandling(const Text: string);
begin
  Assert.IsTrue(Text.Length >= 0, 'String length should be non-negative');

  if Text.Length = 0 then
    Assert.IsTrue(Text.IsEmpty, 'Empty string should report IsEmpty as true');
end;

procedure TCombinedPropertyTests.TestStringRepetition(const Text: string; const Count: Integer);
var
  Repeated: string;
  I: Integer;
begin
  Repeated := '';
  for I := 1 to Count do
    Repeated := Repeated + Text;

  Assert.AreEqual(Text.Length * Count, Repeated.Length, Format('Repeated string length should be %d * %d = %d', [Text.Length, Count, Text.Length * Count]));
end;

procedure TCombinedPropertyTests.TestSubstringLength(const Text: string; const Start: Integer);
var
  SafeStart: Integer;
  Sub: string;
begin
  SafeStart := Min(Start, Text.Length);

  if SafeStart > 0 then
  begin
    Sub := Text.Substring(SafeStart - 1);
    Assert.AreEqual(Text.Length - SafeStart + 1, Sub.Length, Format('Substring from position %d should have correct length', [SafeStart]));
  end;
end;

procedure TCombinedPropertyTests.RunTestStringRepetition;
begin
  THypothesis.Run(Self, 'TestStringRepetition');
end;

procedure TCombinedPropertyTests.RunTestSubstringLength;
begin
  THypothesis.Run(Self, 'TestSubstringLength');
end;

procedure TStringPropertyTests.TestAsciiStringContainsOnlyAscii(const Text: string);
var
  I: Integer;
  Ch: Char;
begin
  for I := 1 to Text.Length do
  begin
    Ch := Text[I];
    Assert.IsTrue((Ord(Ch) >= 32) and (Ord(Ch) <= 126),
                  Format('ASCII character at position %d should be in range [32-126], got %d', [I, Ord(Ch)]));
  end;
end;

procedure TStringPropertyTests.TestUnicodeStringNotEmpty(const Text: string);
begin
  Assert.IsTrue(Text.Length > 0,
                Format('Unicode string should not be empty, got length %d', [Text.Length]));
end;

procedure TStringPropertyTests.TestEmailFormat(const Email: string);
begin
  Assert.IsTrue(Email.Contains('@'), 'Email should contain @ symbol');
  Assert.IsTrue(Email.Length > 3, 'Email should have minimum length');

  var AtPos := Email.IndexOf('@');
  Assert.IsTrue(AtPos > 0, 'Email should have local part before @');
  Assert.IsTrue(AtPos < Email.Length - 1, 'Email should have domain after @');
end;

procedure TStringPropertyTests.TestUrlNotEmpty(const Url: string);
begin
  Assert.IsTrue(Url.Length > 0, 'URL should not be empty');

  // Should contain a domain (has a dot)
  Assert.IsTrue(Url.Contains('.'), 'URL should contain a domain with dot');
end;

procedure TStringPropertyTests.TestRegexPatternLength(const Text: string);
begin
  // Pattern is [a-z][a-z][a-z][0-9][0-9], so we expect exactly 5 characters
  Assert.AreEqual(5, Text.Length, Format('Text from pattern should have 5 characters, got %d', [Text.Length]));

  // Verify first 3 chars are lowercase letters
  for var I := 1 to 3 do
    Assert.IsTrue((Text[I] >= 'a') and (Text[I] <= 'z'),
                  Format('Character at position %d should be lowercase letter, got %s', [I, Text[I]]));

  // Verify last 2 chars are digits
  for var I := 4 to 5 do
    Assert.IsTrue((Text[I] >= '0') and (Text[I] <= '9'),
                  Format('Character at position %d should be digit, got %s', [I, Text[I]]));
end;

procedure TPropertyRunnerTests.Create_AfterGlobalRandSeedReset_PicksDifferentSeed;
begin
  RandSeed := 0;
  const FirstRunner = TPropertyTestRunner.Create;
  try
    RandSeed := 0;
    const SecondRunner = TPropertyTestRunner.Create;
    try
      Assert.AreNotEqual(FirstRunner.Seed, SecondRunner.Seed);
    finally
      SecondRunner.Free;
    end;
  finally
    FirstRunner.Free;
  end;
end;

procedure TPropertyRunnerTests.Run_PassingProperty_LeavesGlobalRandSeedUntouched;
begin
  const Expected = 12345;
  RandSeed := Expected;

  THypothesis.Run(Self, 'PropertyAlwaysHolds');

  Assert.AreEqual(Expected, RandSeed);
end;

procedure TPropertyRunnerTests.RunPropertyTest_SameRunnerSeed_GeneratesSameValues;
begin
  const FirstRun = RecordValuesWithRunnerSeed(4242);
  const SecondRun = RecordValuesWithRunnerSeed(4242);

  Assert.IsTrue(FirstRun.EqualsTo(SecondRun), 'The same seed should generate the same values');
end;

procedure TPropertyRunnerTests.Run_SeedAttribute_ReplaysSameValues;
begin
  const FirstRun = RecordValuesWithSeedAttribute;
  const SecondRun = RecordValuesWithSeedAttribute;

  Assert.IsTrue(FirstRun.EqualsTo(SecondRun), 'The same Seed attribute should generate the same values');
end;

procedure TPropertyRunnerTests.Run_FailingPropertyWithSeedAttribute_ReportsSeed;
begin
  const Message = FailureMessageOf('PropertyNeverHoldsWithFixedSeed');

  Assert.Contains(Message, 'Seed: 99 (replay with [Seed(99)])');
end;

procedure TPropertyRunnerTests.Run_PropertyRaisesException_ReportsClassAndMessage;
begin
  const Message = FailureMessageOf('PropertyRaisesInvalidOp');

  Assert.Contains(Message, 'EInvalidOpException: Property raised');
end;

procedure TPropertyRunnerTests.Run_PropertyCallsAssertPass_RaisesTestPass;
begin
  Assert.WillRaise(
    procedure
    begin
      THypothesis.Run(Self, 'PropertyCallsAssertPass');
    end,
    ETestPass);
end;

procedure TPropertyRunnerTests.Run_GeneratorTypeDoesNotMatchParameter_RaisesInvalidCast;
begin
  Assert.WillRaise(
    procedure
    begin
      THypothesis.Run(Self, 'PropertyWithMismatchedGenerator');
    end,
    EInvalidCast);
end;

procedure TPropertyRunnerTests.Run_FailingProperty_RaisesTestFailure;
begin
  Assert.WillRaiseDescendant(
    procedure
    begin
      THypothesis.Run(Self, FloatPropertyName);
    end,
    ETestFailure);
end;

procedure TPropertyRunnerTests.Run_FailingFloatProperty_FormatsValueAsNumber;
begin
  const Message = FailureMessageOf(FloatPropertyName);

  Assert.Contains(Message, '1.5');
  Assert.DoesNotContain(Message, '1899');
end;

procedure TPropertyRunnerTests.Run_FailingDateProperty_FormatsValueAsDate;
begin
  const Message = FailureMessageOf('PropertyDateIsNever2000');

  Assert.Contains(Message, '2000-');
end;

procedure TPropertyRunnerTests.Run_FailingProperty_ReportsParameterNames;
begin
  const Message = FailureMessageOf('PropertyCountTextNeverHolds');

  Assert.Contains(Message, 'Minimal failing example: Count = 7, Text = ');
end;

procedure TPropertyRunnerTests.Run_SmallerValueFailsWithOtherException_KeepsOriginalFailure;
begin
  const Generator: IValueGenerator = THalvingGenerator.Create;

  const Message = FailureMessageWithGenerator('PropertyFailsByMagnitude', Generator);

  Assert.Contains(Message, 'Minimal failing example: Value = 125');
  Assert.Contains(Message, 'Failure: EInvalidOpException: ');
end;

procedure TPropertyRunnerTests.Run_SmallerValueFailsOtherAssertion_ShrinksAcrossAssertions;
begin
  const Generator: IValueGenerator = THalvingGenerator.Create;

  const Message = FailureMessageWithGenerator('PropertyAssertsByMagnitude', Generator);

  Assert.Contains(Message, 'Minimal failing example: Value = 0');
  Assert.Contains(Message, 'Failure: ETestFailureStrCompare: ');
end;

procedure TPropertyRunnerTests.Run_ArrayElementsDoNotFitParameter_RaisesInvalidCastNamingParameter;
begin
  var Message := '';
  try
    THypothesis.Run(Self, 'PropertyArrayOfStringsFromIntegers');
  except
    on E: EInvalidCast do
      Message := E.Message;
  end;

  Assert.Contains(Message, 'Parameter Values ');
end;

procedure TPropertyRunnerTests.Run_FloatFailingAboveBoundary_ShrinksToBoundary;
begin
  var Minimal: Double := 0.0;
  try
    THypothesis.Run(Self, 'PropertyFloatIsAtMostHalf');
  except
    on E: TPropertyTestFailure do
    begin
      const MinimalValue = E.MinimalValues[0];
      Minimal := MinimalValue.AsExtended;
    end;
  end;

  const IsJustAboveBoundary = ((Minimal > FloatBoundary) and (Minimal < FloatBoundary + FloatShrinkTolerance));
  const FailureText = Format('Minimal failing value %g is not just above %g', [Minimal, FloatBoundary]);
  Assert.IsTrue(IsJustAboveBoundary, FailureText);
end;

procedure TPropertyRunnerTests.Run_FailingFloatProperty_FormatsValueWithAllSignificantDigits;
begin
  const Message = FailureMessageOf('PropertyFloatIsNeverJustAboveOne');

  Assert.Contains(Message, 'Minimal failing example: Value = 1.0000000000000002');
end;

procedure TPropertyRunnerTests.Run_FailingCollectionProperty_ReportsElements(const PropertyName: string; const Expected: string);
begin
  const ExpectedText = Format('Minimal failing example: %s', [Expected]);

  const Message = FailureMessageOf(PropertyName);

  Assert.Contains(Message, ExpectedText);
end;

function TPropertyRunnerTests.FailureMessageOf(const PropertyName: string): string;
begin
  Result := CaptureFailureMessage(PropertyName,
                                  procedure
                                  begin
                                    THypothesis.Run(Self, PropertyName);
                                  end);
end;

function TPropertyRunnerTests.FailureMessageWithGenerator(const PropertyName: string; const Generator: IValueGenerator): string;
begin
  Result := CaptureFailureMessage(PropertyName,
                                  procedure
                                  begin
                                    THypothesis.Run(Self, PropertyName, [Generator], 1);
                                  end);
end;

function TPropertyRunnerTests.CaptureFailureMessage(const PropertyName: string; const RunProperty: TProc): string;
begin
  Result := '';
  try
    RunProperty;
  except
    on E: TPropertyTestFailure do
      Exit(E.Message);
  end;

  Assert.FailFmt('Property %s should have failed', [PropertyName]);
end;

function TPropertyRunnerTests.RecordValuesWithRunnerSeed(const Seed: Integer): IList<Integer>;
begin
  FRecordedValues := TCollections.CreateList<Integer>;

  var Context := TRttiContext.Create;
  const Runner = TPropertyTestRunner.Create;
  try
    const FixtureType = Context.GetType(ClassType);
    const Method = FixtureType.GetMethod('PropertyRecordsValue');
    Runner.Seed := Seed;
    Runner.RunPropertyTest(Method, Self);
  finally
    Runner.Free;
    Context.Free;
  end;

  Result := FRecordedValues;
end;

function TPropertyRunnerTests.RecordValuesWithSeedAttribute: IList<Integer>;
begin
  FRecordedValues := TCollections.CreateList<Integer>;

  THypothesis.Run(Self, 'PropertyRecordsValueWithFixedSeed');

  Result := FRecordedValues;
end;

procedure TPropertyRunnerTests.PropertyFailsByMagnitude(const Value: Integer);
begin
  const IsLarge = (Value >= LargeValueThreshold);
  if IsLarge then
    raise EInvalidOpException.CreateFmt(LargeValueMessage, [Value]);

  Assert.FailFmt('Small value %d', [Value]);
end;

procedure TPropertyRunnerTests.PropertyAssertsByMagnitude(const Value: Integer);
begin
  const IsLarge = (Value >= LargeValueThreshold);
  if IsLarge then
    Assert.FailFmt(LargeValueMessage, [Value]);

  raise ETestFailureStrCompare.Create('small', 'large', 'Small value', nil);
end;

procedure TPropertyRunnerTests.PropertyAlwaysHolds(const Value: Integer);
begin
  Assert.IsTrue(Value >= 0);
end;

procedure TPropertyRunnerTests.PropertyRecordsValue(const Value: Integer);
begin
  FRecordedValues.Add(Value);
end;

procedure TPropertyRunnerTests.PropertyRecordsValueWithFixedSeed(const Value: Integer);
begin
  FRecordedValues.Add(Value);
end;

procedure TPropertyRunnerTests.PropertyNeverHoldsWithFixedSeed(const Value: Integer);
begin
  Assert.FailFmt('Value %d never holds', [Value]);
end;

procedure TPropertyRunnerTests.PropertyRaisesInvalidOp(const Value: Integer);
begin
  raise EInvalidOpException.CreateFmt('Property raised for %d', [Value]);
end;

procedure TPropertyRunnerTests.PropertyCallsAssertPass(const Value: Integer);
begin
  Assert.Pass('Passed explicitly');
end;

procedure TPropertyRunnerTests.PropertyWithMismatchedGenerator(const Value: Integer);
begin
  Assert.AreEqual(Value, Value);
end;

procedure TPropertyRunnerTests.PropertyFloatIsNotOneAndAHalf(const Value: Double);
begin
  const IsOneAndAHalf = SameValue(Value, 1.5);
  Assert.IsFalse(IsOneAndAHalf, 'Value should not be 1.5');
end;

procedure TPropertyRunnerTests.PropertyDateIsNever2000(const Day: TDate);
begin
  const IsYear2000 = (YearOf(Day) = 2000);
  Assert.IsFalse(IsYear2000, 'Day should not fall in 2000');
end;

procedure TPropertyRunnerTests.PropertyCountTextNeverHolds(const Count: Integer; const Text: string);
begin
  Assert.FailFmt('Count %d and text %s never hold', [Count, Text]);
end;

procedure TPropertyRunnerTests.PropertyArrayOfStringsFromIntegers(const Values: TArray<string>);
begin
  const HasElements = (Length(Values) > 0);
  Assert.IsTrue(HasElements, 'ArrayGen(1, 3) delivers at least one element');
end;

procedure TPropertyRunnerTests.PropertyFloatIsAtMostHalf(const Value: Double);
begin
  const IsAboveBoundary = (Value > FloatBoundary);
  Assert.IsFalse(IsAboveBoundary, 'Value should be at most 0.5');
end;

procedure TPropertyRunnerTests.PropertyFloatIsNeverJustAboveOne(const Value: Double);
begin
  Assert.Fail('A value just above one never holds');
end;

procedure TPropertyRunnerTests.PropertyArrayNeverHolds(const Values: TArray<Integer>);
begin
  Assert.Fail('An array never holds');
end;

procedure TPropertyRunnerTests.PropertyListNeverHolds(const Values: IList<Int64>);
begin
  Assert.Fail('A list never holds');
end;

procedure TPropertyRunnerTests.PropertyDictionaryNeverHolds(const Values: IDictionary<Int64, string>);
begin
  Assert.Fail('A dictionary never holds');
end;

end.
