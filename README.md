# Hypothesis for Delphi

A minimal property-based testing library for Delphi, inspired by [Python's Hypothesis library](https://hypothesis.readthedocs.io/en/latest/).

## Overview

Hypothesis for Delphi enables property-based testing using custom attributes and automatic value generation with shrinking support. Instead of writing individual test cases with specific values, you define properties that should hold true for all valid inputs, and Hypothesis generates test data automatically.

### Property-Based Testing vs Traditional Testing

Traditional unit tests verify behavior with specific, hand-picked examples: "when I reverse 'hello', I get 'olleh'". Property-based testing takes a different approach by defining general rules: "reversing any string twice returns the original". Hypothesis then automatically generates hundreds of test cases to verify this property holds for empty strings, single characters, long strings, special characters, and edge cases you might not have thought of. When a property fails, Hypothesis automatically "shrinks" the failing input to find the simplest example that breaks your code, making debugging much easier. This approach catches corner cases that manual testing often misses, while requiring less test code to write and maintain. Property-based testing complements traditional example-based tests perfectly: use examples for specific known scenarios and edge cases, and use properties to verify general behavior across a wide range of inputs.

## Features

- **Automatic Value Generation**: Generate random test data based on declarative strategies
- **Smart Shrinking**: When a test fails, automatically finds the minimal failing example
- **DUnitX Integration**: Seamless integration with the DUnitX test framework
- **Type-Safe**: Leverages Delphi's RTTI and generics for type safety
- **Configurable**: Control iteration counts and random seeds for reproducibility

## Requirements

- Delphi 11 (or newer)
- DUnitX test framework
- Spring4D collections library

## Installation

1. Add the `Delphi.Source\src` folder to your project's search path
2. Ensure DUnitX and Spring4D are available in your project
3. Add the required units to your test project:
   - `Hypothesis.Attributes` - Strategy attribute declarations
   - `Hypothesis.Runner` - Test execution helper
   - `Hypothesis.Core` - Core test runner (automatically included)
   - `Hypothesis.Generators.*` - Value generators (automatically included)

## Quick Start

```delphi
unit MyTests;

interface

uses
  DUnitX.TestFramework,
  Hypothesis.Attributes,
  Hypothesis.Runner;

type
  [TestFixture]
  TMyPropertyTests = class
  public
    [Test]
    procedure RunTestStringReverse;

    [ForAll(100)]
    procedure TestStringReverse([StringAlpha(0, 50)] const Text: string);
  end;

implementation

uses
  System.SysUtils;

function ReverseString(const S: string): string;
begin
  Result := '';
  for var I := S.Length downto 1 do
    Result := Result + S[I];
end;

procedure TMyPropertyTests.RunTestStringReverse;
begin
  THypothesis.Run(Self, 'TestStringReverse');
end;

procedure TMyPropertyTests.TestStringReverse(const Text: string);
begin
  var Reversed := ReverseString(Text);
  var DoubleReversed := ReverseString(Reversed);

  Assert.AreEqual(Text, DoubleReversed,
    'Reversing a string twice should give the original string');
end;

end.
```

## Strategy Attributes

### Integer Strategies

#### `IntRange(Min, Max)`
Generates integers within the specified range (inclusive).

```delphi
[Test]
procedure RunTestIntRange;

[ForAll(100)]
procedure TestIntRange([IntRange(-100, 100)] const Value: Integer);

// Implementation
procedure TMyTests.RunTestIntRange;
begin
  THypothesis.Run(Self, 'TestIntRange');
end;
```

#### `IntPositive(Max)`
Generates positive integers from 1 to Max (inclusive).

```delphi
[ForAll(100)]
procedure TestPositive([IntPositive(1000)] const Count: Integer);
```

#### `IntNegative(Min)`
Generates negative integers from Min to -1 (inclusive).

```delphi
[ForAll(100)]
procedure TestNegative([IntNegative(-1000)] const Debt: Integer);
```

#### `IntNonZero(Min, Max)`
Generates integers in the range Min to Max, excluding zero.

```delphi
[ForAll(100)]
procedure TestNonZero([IntNonZero(-100, 100)] const Divisor: Integer);
```

### String Strategies

#### `StringGen(MinLen, MaxLen)`
Generates strings of printable ASCII characters (space up to `~`).

```delphi
[ForAll(100)]
procedure TestAnyString([StringGen(0, 100)] const Text: string);
```

#### `StringAlpha(MinLen, MaxLen)`
Generates strings containing only alphabetic characters (A-Z, a-z).

```delphi
[ForAll(100)]
procedure TestAlphaString([StringAlpha(1, 50)] const Name: string);
```

#### `StringNumeric(MinLen, MaxLen)`
Generates strings containing only numeric digits (0-9).

```delphi
[ForAll(100)]
procedure TestNumericString([StringNumeric(5, 10)] const Code: string);
```

#### `StringAscii(MinLen, MaxLen)`
Generates strings of printable ASCII characters, the same set as `StringGen`.

```delphi
[ForAll(100)]
procedure TestAsciiString([StringAscii(1, 50)] const Text: string);
```

#### `StringUnicode(MinLen, MaxLen)`
Generates strings with characters from Basic Latin, Latin-1 Supplement, Latin Extended-A and Greek.

```delphi
[ForAll(100)]
procedure TestUnicodeString([StringUnicode(1, 50)] const Text: string);
```

#### `StringEmail`
Generates email addresses such as `a1b.2c@example.com`.

```delphi
[ForAll(100)]
procedure TestEmail([StringEmail] const Email: string);
```

#### `StringUrl(IncludeProtocol)`
Generates URLs such as `https://example.com/docs`. Pass `False` to leave out the protocol; the default is `True`.

```delphi
[ForAll(100)]
procedure TestUrl([StringUrl] const Url: string);
```

#### `StringRegex(Pattern)`
Generates strings that match a regular expression. The supported syntax:

- literal characters, and escaped metacharacters such as `\.` or `\(`
- the escapes `\d \D \w \W \s \S \t \n \r`
- `.` for any printable ASCII character
- character classes with one or more ranges, such as `[a-cx-z0-9]`, and negated classes such as `[^a-z]`
- the quantifiers `*`, `+`, `?`, `{n}`, `{n,}` and `{n,m}`; the open-ended ones repeat at most four times beyond their minimum
- groups `(...)` and `(?:...)`, and alternation with `|`
- the anchors `^` and `$`

Other syntax, such as backreferences or lookarounds, raises `EArgumentException` when the generator is created. Shrinking only tries shorter or simpler strings that still match the pattern.

```delphi
[ForAll(100)]
procedure TestPostcode([StringRegex('[1-9][0-9]{3} ?[A-Z]{2}')] const Postcode: string);
```

### Boolean Strategies

#### `Boolean`
Generates boolean values (True or False).

```delphi
[ForAll(100)]
procedure TestBoolean([Boolean] const Flag: Boolean);
```

### Float/Double Strategies

#### `FloatRange(Min, Max, AllowNaN, AllowInfinity)`
Generates floating-point values within the specified range.

```delphi
[ForAll(100)]
procedure TestFloatRange([FloatRange(-100.0, 100.0)] const Value: Double);

// With special values
[ForAll(100)]
procedure TestFloatSpecial([FloatRange(-10.0, 10.0, True, True)] const Value: Double);
```

#### `FloatPositive(Max)`
Generates positive floating-point values greater than zero.

```delphi
[ForAll(100)]
procedure TestPositiveFloat([FloatPositive(1000.0)] const Amount: Double);
```

#### `FloatNegative(Min)`
Generates negative floating-point values less than zero.

```delphi
[ForAll(100)]
procedure TestNegativeFloat([FloatNegative(-1000.0)] const Debt: Double);
```

#### `FloatUnit`
Generates floating-point values in the unit interval [0.0, 1.0].

```delphi
[ForAll(100)]
procedure TestProbability([FloatUnit] const Probability: Double);
```

### Date/DateTime Strategies

#### `DateRange(MinYear, MaxYear)`
Generates date values (TDate) from 1 January of `MinYear` to 31 December of `MaxYear`. Every day in that range is equally likely.

```delphi
[ForAll(100)]
procedure TestDate([DateRange(1900, 2100)] const Date: TDate);
```

#### `DateTimeRange(MinYear, MaxYear)`
Generates datetime values (TDateTime) with both date and time components.

```delphi
[ForAll(100)]
procedure TestDateTime([DateTimeRange(1900, 2100)] const DT: TDateTime);
```

#### `DateRecent(Days)`
Generates dates from `Days` days ago up to and including today, never in the future.

```delphi
[ForAll(100)]
procedure TestRecentDate([DateRecent(30)] const Date: TDate);
```

#### `TimeRange`
Generates time values (TTime) representing time of day (00:00:00 to 23:59:59).

```delphi
[ForAll(100)]
procedure TestTime([TimeRange] const Time: TTime);
```

### Collection Strategies

Put `ArrayGen`, `ListGen` or `DictionaryGen` on the parameter, or pass a generator from one of the helper methods to the generator-based `Run` overload.

#### Collection attributes

`ArrayGen(MinCount, MaxCount)`, `ListGen(MinCount, MaxCount)` and `DictionaryGen(MinCount, MaxCount)` generate a collection with MinCount to MaxCount items. A Delphi attribute cannot take another attribute as an argument, so the element strategy is a separate attribute on the same parameter. `DictionaryGen` takes two: the key strategy first, then the value strategy.

```delphi
[ForAll(100)]
procedure TestSum([ArrayGen(1, 10)] [IntRange(1, 100)] const Values: TArray<Integer>);

[ForAll(100)]
procedure TestNames([ListGen(0, 5)] [StringAlpha(1, 20)] const Names: IList<string>);

[ForAll(50)]
procedure TestLookup([DictionaryGen(1, 5)] [IntRange(1, 1000)] [StringAlpha(1, 20)] const Names: IDictionary<Int64, string>);
```

`ArrayGen` works for any dynamic array type that the element values fit, such as `TArray<Integer>` with an integer strategy. `ListGen` and `DictionaryGen` take integer, string, float and Boolean strategies and produce `IList<Int64>`, `IList<string>`, `IList<Double>` or `IList<Boolean>`, and an `IDictionary` with `Int64` or `string` keys. A dictionary always gets at least MinCount entries; if the key strategy cannot produce that many different keys, the property test stops with an `EArgumentException`.

#### Using Collection Helpers

With the helper methods you pass the generators to the generator-based `Run` overload:

```delphi
type
  [TestFixture]
  TCollectionTests = class
  public
    [Test]
    procedure RunTestArraySum;
    procedure TestArraySum(const Values: TArray<Int64>);
  end;

implementation

procedure TCollectionTests.RunTestArraySum;
begin
  THypothesis.Run(Self, 'TestArraySum', [
    THypothesis.ArrayOfIntegers(5, 10, 1, 100)
  ], 50);
end;

procedure TCollectionTests.TestArraySum(const Values: TArray<Int64>);
var
  Sum: Int64;
  I: Integer;
begin
  Sum := 0;
  for I := 0 to High(Values) do
    Sum := Sum + Values[I];

  Assert.IsTrue(Sum > 0, 'Sum of positive integers should be positive');
  Assert.IsTrue(Length(Values) >= 5);
  Assert.IsTrue(Length(Values) <= 10);
end;
```

#### Array Helper Methods

- `ArrayOfIntegers(MinCount, MaxCount, MinValue, MaxValue, ExcludeZero)` - Arrays of Int64
- `ArrayOfStrings(MinCount, MaxCount, MinLen, MaxLen, CharSet)` - Arrays of strings
- `ArrayOfFloats(MinCount, MaxCount, MinValue, MaxValue, AllowNaN, AllowInfinity)` - Arrays of Double
- `ArrayOfBooleans(MinCount, MaxCount)` - Arrays of Boolean
- `ArrayOf(MinCount, MaxCount, ElementGenerator, ElementTypeInfo)` - Generic array generator

`TStringCharSet` is declared in `Hypothesis.Generators.Strings`; add that unit to your uses clause when you pass a character set.

```delphi
// Generate array of 3-7 strings, each 5-15 characters long
THypothesis.ArrayOfStrings(3, 7, 5, 15, TStringCharSet.Alpha)

// Generate array of 10-20 floats between -1.0 and 1.0
THypothesis.ArrayOfFloats(10, 20, -1.0, 1.0)
```

#### List Helper Methods

Lists use Spring4D's `IList<T>` interface from `Spring.Collections`:

- `ListOfIntegers(MinCount, MaxCount, MinValue, MaxValue, ExcludeZero)` - Lists of Int64
- `ListOfStrings(MinCount, MaxCount, MinLen, MaxLen, CharSet)` - Lists of strings
- `ListOfFloats(MinCount, MaxCount, MinValue, MaxValue, AllowNaN, AllowInfinity)` - Lists of Double
- `ListOfBooleans(MinCount, MaxCount)` - Lists of Boolean
- `ListOf(MinCount, MaxCount, ElementGenerator, ElementTypeInfo)` - Generic list generator

```delphi
procedure TTests.RunTestListContains;
begin
  THypothesis.Run(Self, 'TestListContains', [
    THypothesis.ListOfIntegers(5, 10, 1, 100)
  ], 50);
end;

procedure TTests.TestListContains(const Values: IList<Int64>);
begin
  if Values.Count > 0 then
    Assert.IsTrue(Values.Contains(Values[0]));
end;
```

#### Dictionary Helper Methods

Dictionaries use Spring4D's `IDictionary<K,V>` interface from `Spring.Collections`:

- `DictIntegerToString(MinCount, MaxCount, KeyMin, KeyMax, ValueMinLen, ValueMaxLen, ValueCharSet)` - Int64 → string
- `DictStringToInteger(MinCount, MaxCount, KeyMinLen, KeyMaxLen, KeyCharSet, ValueMin, ValueMax)` - string → Int64
- `DictStringToString(MinCount, MaxCount, KeyMinLen, KeyMaxLen, KeyCharSet, ValueMinLen, ValueMaxLen, ValueCharSet)` - string → string
- `DictOf(MinCount, MaxCount, KeyGenerator, ValueGenerator, KeyTypeInfo, ValueTypeInfo)` - Generic dictionary generator

```delphi
// Generate dictionary with 3-8 entries, Int64 keys (1-100), string values (5-15 chars)
THypothesis.DictIntegerToString(3, 8, 1, 100, 5, 15, TStringCharSet.Alpha)
```

#### Multiple Collection Parameters

You can pass multiple generators to test interactions between collections:

```delphi
procedure TTests.RunTestArrayConcatenation;
begin
  THypothesis.Run(Self, 'TestArrayConcatenation', [
    THypothesis.ArrayOfIntegers(3, 5, 1, 100),
    THypothesis.ArrayOfIntegers(3, 5, 1, 100)
  ], 50);
end;

procedure TTests.TestArrayConcatenation(const A1, A2: TArray<Int64>);
var
  Combined: TArray<Int64>;
begin
  SetLength(Combined, Length(A1) + Length(A2));
  // ... concatenation logic ...
  Assert.AreEqual(Length(A1) + Length(A2), Length(Combined));
end;
```

## Configuring Iterations

Use the `ForAll` attribute to specify the number of test iterations (default: 10).

```delphi
[ForAll(1000)]
procedure TestWithManyIterations([IntRange(1, 100)] const Value: Integer);
```

## Replaying a failing run

Every run starts from a new random seed, so each run tries other values. The failure message shows the seed. To run the same values again, add the `Seed` attribute with that number to the property:

```delphi
[ForAll(100)]
[Seed(1302457795)]
procedure TestStringReverse([StringAlpha(0, 50)] const Text: string);
```

Remove the attribute once the bug is fixed; with it, the property only ever checks that one sequence of values.

If you call `TPropertyTestRunner` yourself, set its `Seed` property before the run. A `Seed` attribute on the method wins over the property.

The generators use Delphi's `Random`. The runner sets `RandSeed` to the seed at the start of a run and puts the previous value back at the end, so other tests keep their own random sequence. A property that calls `Random` itself gets the same numbers on a replay.

## Multiple Parameters

Property tests can accept multiple parameters with different strategies.

### Using Attribute-Based Generation

```delphi
[ForAll(100)]
procedure TestAddition([IntRange(-1000, 1000)] const A: Integer;
                       [IntRange(-1000, 1000)] const B: Integer);

// Implementation
procedure TMyTests.TestAddition(const A: Integer; const B: Integer);
begin
  const Sum = Int64(A) + Int64(B);
  Assert.AreEqual(Sum, Int64(B) + Int64(A), 'Addition should be commutative');
end;
```

### Using Generator-Based Execution

For more complex scenarios or when using collections, you can pass generators directly:

```delphi
[Test]
procedure RunTestComplexScenario;

procedure TestComplexScenario(const Values: TArray<Int64>; const Name: string);

// Implementation
procedure TTests.RunTestComplexScenario;
begin
  THypothesis.Run(Self, 'TestComplexScenario', [
    THypothesis.ArrayOfIntegers(5, 10, 1, 100),
    TStringGenerator.Create(3, 20, TStringCharSet.Alpha)
  ], 50);
end;
```

`THypothesis` only has helper methods for collections. For other values, create the generator directly, like `TStringGenerator` from `Hypothesis.Generators.Strings` above.

`TStringGenerator.Create(MinLen, MaxLen, CharSet)` is meant for the character sets. With `TStringCharSet.Email` or `TStringCharSet.Url` it ignores MinLen and MaxLen, and `TStringCharSet.Regex` raises `EArgumentException` because there is no pattern; use `TStringGenerator.Create(IncludeProtocol)` for URLs and `TStringGenerator.Create(RegexPattern)` for a pattern.

## How Shrinking Works

When a test fails, Hypothesis automatically searches for a simpler failing example:

- **Integers**: Binary search towards zero within valid range
- **Strings**: Reduce length and simplify characters, also when the string is at its minimum length. `StringRegex`, `StringEmail` and `StringUrl` only try values that still match their pattern
- **Booleans**: True shrinks to False
- **Floats**: Special values → zero → whole number towards zero → steps towards zero that halve each time, so a value ends just past the point where the property starts to fail
- **Dates**: Year shrinks towards 2000, month towards January, day towards 1st
- **DateTimes**: Date components shrink as above, time shrinks towards midnight
- **Times**: Hour/minute/second/millisecond each shrink towards zero
- **Collections**: Shorter collections first, never below MinCount, then each item with its own strategy

Example failure output:

```
Property test failed on iteration 47/100
Original values: Text = 'AbCdEfGhIjKlMnOp', Count = 42
Minimal failing example: Text = 'A', Count = 1
Failure: ETestFailure: Expected [2] but got [1]
Seed: 12345678 (replay with [Seed(12345678)])
```

Each value appears with its parameter name, formatted by the parameter's type: a `TDate` as `2024-03-01`, a `TTime` as `13:45:00.000`, a `TDateTime` as both, and other floats as numbers such as `1.5`, with as many digits as it takes to read back the exact value (`0.5000000000000001`). An array or list shows its elements, such as `[3, 97]`, and a dictionary its entries, such as `{1: 'a'}`.

The `Failure` line gives the exception class and message of the minimal example. Shrinking only accepts a smaller example that fails the same way as the original: with the same exception class, or with any DUnitX assertion failure if the original failed an assertion. If the original failed an assertion and a smaller value raises `EDivByZero`, Hypothesis skips that smaller value and reports the assertion failure.

A failing property raises `TPropertyTestFailure`, a descendant of DUnitX's `ETestFailure`, so DUnitX reports the test as failed rather than as an error. `Assert.Pass` inside a property ends the test as passed. Mistakes in the test itself are reported as errors: a generator whose values do not fit the parameter type raises `EInvalidCast` with the name of the parameter, and a method without `ForAll`, a parameter without a strategy attribute, a parameter with a second strategy attribute (only `ArrayGen`, `ListGen` and `DictionaryGen` take more, for their elements), a collection attribute without the right number of element strategies or an unknown method name raises `EInvalidPropertyTest`.

## Best Practices

1. **Keep properties simple**: Each test should verify one property
2. **Use appropriate ranges**: Don't generate more values than needed
3. **Handle edge cases**: Consider empty strings, zero, negative numbers
4. **Use meaningful parameter names**: The failure message lists every value with its parameter name
5. **Start with fewer iterations**: Use 10-100 iterations during development, increase for CI

## Examples

The project includes two types of examples:

### Example Code
[Delphi.Source/examples/Hypothesis.Examples.pas](Delphi.Source/examples/Hypothesis.Examples.pas) - Simple utility classes demonstrating testable code:
- `TStringUtils`: String manipulation functions
- `TMathUtils`: Mathematical operations

### Example Tests
[Delphi.Source/examples/Hypothesis.Examples.Tests.pas](Delphi.Source/examples/Hypothesis.Examples.Tests.pas) - Property-based tests for the example code:
- String reversal properties (involutive, length preservation)
- Arithmetic properties (commutativity, associativity)
- Consistency checks

### Framework Tests
[Delphi.Source/src/Hypothesis.Core.Tests.pas](Delphi.Source/src/Hypothesis.Core.Tests.pas) - Property tests for the attribute strategies:
- Integer properties (sign, addition, absolute value) and the positive, negative and non-zero strategies
- Boolean, float and date/time properties
- String properties (reverse, concatenation, uppercase) and the alpha, numeric, ASCII, Unicode, email, URL and regex strategies
- Combined integer and string properties

Each generator has its own tests next to it in [Delphi.Source/src](Delphi.Source/src), in `Hypothesis.Generators.*.Tests.pas`.

## Building and running the tests

The test project is [Delphi.Source/tests/Hypothesis4D.UnitTests.dproj](Delphi.Source/tests/Hypothesis4D.UnitTests.dproj), for Win32, Win64 and Linux64. It runs the framework tests and the example tests.

The project has no path to Spring4D. It finds Spring4D through the Delphi library path, like your own projects do. Spring4D's `Build.exe`, GetIt and Delphinus all add it there. If you compiled Spring4D yourself, add its `Library\<Delphi version>\<platform>\Release` folder to the library path for each platform (Tools > Options > Language > Delphi > Library). MSBuild reads the same library path, so a command-line build needs no extra settings.

On Windows, run `build.bat` from the repository root. It builds the tests for Win32 and Win64, runs them and ends with a non-zero exit code when a build or a test fails. It uses Delphi 13; set `RSVARS` to the `rsvars.bat` of another Delphi version to use that one.

For Linux64 you need the Linux SDK in the IDE. Build from a RAD Studio Command Prompt:

```bat
msbuild Delphi.Source\tests\Hypothesis4D.UnitTests.dproj /t:Build /p:Config=Debug /p:Platform=Linux64
```

Then run `Delphi.Source/tests/Linux64/Debug/Hypothesis4D.UnitTests` on Linux or in WSL.

## Architecture

The library consists of the following main components:

1. **Hypothesis.Attributes**: Custom attributes for declaring strategies (`ForAll`, `IntRange`, `StringAlpha`, etc.)
2. **Hypothesis.Generators.\***: Value generators with shrinking logic
   - `Hypothesis.Generators.Interfaces`: Base interface for all generators
   - `Hypothesis.Generators.Integers`: Integer value generation and shrinking
   - `Hypothesis.Generators.Strings`: String value generation and shrinking
   - `Hypothesis.Generators.Booleans`: Boolean value generation and shrinking
   - `Hypothesis.Generators.Floats`: Float value generation and shrinking
   - `Hypothesis.Generators.DateTimes`: Date, datetime and time value generation and shrinking
   - `Hypothesis.Generators.Collections`: Array, list and dictionary generation and shrinking
   - `Hypothesis.Generators.Regex`: Generates and shrinks strings that match a regular expression, for `StringRegex`, `StringEmail` and `StringUrl`
   - `Hypothesis.Generators.Factory`: Creates appropriate generators from attributes
3. **Hypothesis.Core**: Test runner with RTTI-based parameter inspection and shrinking orchestration
4. **Hypothesis.Runner**: DUnitX framework integration helper (`THypothesis.Run`)
5. **Hypothesis.Exceptions**: `TPropertyTestFailure` for a failing property and `EInvalidPropertyTest` for a property test that cannot run

## Limitations

Current implementation includes:

**✅ Supported Types**:
- Integers (Int64)
- Strings (with multiple character sets)
- Booleans
- Floats/Doubles (with special values)
- Dates, DateTimes, and Times
- Collections (TArray, IList, IDictionary)

**⚠️ Collection Limitations**:
- List and dictionary items are limited to: Int64, string, Double, Boolean
- Dictionary keys are Int64 or string

**📋 Not Yet Implemented**:
- Records and custom object types
- Advanced shrinking strategies
- Database/persistence for test cases
- Stateful testing
- Custom strategy composition
- Full generic collection support

Future versions may add support for records, advanced shrinking, and more flexible collection generators.

## Troubleshooting

### "Parameter has no strategy attribute"
Ensure all test method parameters have a strategy attribute (e.g., `IntRange`, `StringAlpha`).

### "Unsupported attribute type"
Check that you're using one of the supported strategy attributes.

### Tests are too slow
Reduce the number of iterations in the `ForAll` attribute or narrow the value ranges.

## Contributing

This is an experimental library. Feedback and contributions are welcome.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.

## Acknowledgments

Inspired by the excellent [Hypothesis library for Python](https://hypothesis.readthedocs.io/).
