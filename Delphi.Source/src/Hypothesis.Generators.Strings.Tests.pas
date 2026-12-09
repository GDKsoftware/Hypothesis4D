unit Hypothesis.Generators.Strings.Tests;

interface

uses
  DUnitX.TestFramework,
  System.Rtti,
  System.SysUtils,
  System.RegularExpressions,
  Spring.Collections,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Generators.Strings;

type
  [TestFixture]
  TStringGeneratorTests = class
  private
    function IsAlpha(const Ch: Char): Boolean;
    function IsNumeric(const Ch: Char): Boolean;
    function IsAscii(const Ch: Char): Boolean;
  public
    [Test]
    procedure TestGenerateAlphaString;

    [Test]
    procedure TestGenerateNumericString;

    [Test]
    procedure TestGenerateAsciiString;

    [Test]
    procedure TestGenerateUnicodeString;

    [Test]
    procedure TestGenerateEmail;

    [Test]
    procedure TestGenerateUrl;

    [Test]
    procedure TestGenerateUrlWithoutProtocol;

    [Test]
    procedure TestGenerateFromRegexSimple;

    [Test]
    procedure TestShrinkStringTowardEmpty;

    [Test]
    procedure TestShrinkStringTowardSimpler;

    [Test]
    procedure Shrink_StringAtMinLen_SimplifiesCharacters;

    [Test]
    [TestCase('Min above max', '10;5', ';')]
    [TestCase('Negative min', '-1;5', ';')]
    procedure Create_InvalidLengthBounds_RaisesArgumentOutOfRange(const MinLen: Integer; const MaxLen: Integer);

    [Test]
    procedure Create_RegexCharSetWithoutPattern_RaisesArgumentException;

    [Test]
    [TestCase('Exact repeat', '\d{3}-\d{2}', ';')]
    [TestCase('Bounded repeat', 'a{2,4}', ';')]
    [TestCase('Open repeat', 'b{2,}c', ';')]
    [TestCase('Several ranges in one class', '[a-cx-z0-9]{5}', ';')]
    [TestCase('Negated class', '[^a-z]{4}', ';')]
    [TestCase('Group and alternation', '(cat|dog)s?', ';')]
    [TestCase('Nested groups', '((ab)+|c)*d', ';')]
    [TestCase('Escapes', '\w+@\w+\.com', ';')]
    [TestCase('Escaped metacharacters', '\(\[\.\]\)\{1\}', ';')]
    [TestCase('Anchored', '^[A-Z][a-z]*$', ';')]
    [TestCase('Class with escapes', '[\d\-_]{3}', ';')]
    procedure GenerateValue_RegexPattern_MatchesPattern(const Pattern: string);

    [Test]
    [TestCase('Unclosed group', '(abc', ';')]
    [TestCase('Unclosed class', '[abc', ';')]
    [TestCase('Unclosed repeat', 'a{2', ';')]
    [TestCase('Reversed repeat', 'a{3,1}', ';')]
    [TestCase('Reversed class range', '[z-a]', ';')]
    [TestCase('Nothing to repeat', '*a', ';')]
    procedure Create_InvalidRegexPattern_RaisesArgumentException(const Pattern: string);

    [Test]
    procedure Shrink_RegexValue_CandidatesMatchPatternAndAreShorterOrSimpler;

    [Test]
    procedure GenerateValue_Email_HasValidLocalPart;

    [Test]
    procedure Shrink_Email_CandidatesAreValidEmails;
  end;

implementation

{ TStringGeneratorTests }

function TStringGeneratorTests.IsAlpha(const Ch: Char): Boolean;
begin
  Result := ((Ch >= 'A') and (Ch <= 'Z')) or ((Ch >= 'a') and (Ch <= 'z'));
end;

function TStringGeneratorTests.IsNumeric(const Ch: Char): Boolean;
begin
  Result := (Ch >= '0') and (Ch <= '9');
end;

function TStringGeneratorTests.IsAscii(const Ch: Char): Boolean;
begin
  Result := (Ord(Ch) >= 32) and (Ord(Ch) <= 126);
end;

procedure TStringGeneratorTests.TestGenerateAlphaString;
var
  Generator: IValueGenerator;
  Value: TValue;
  Text: string;
  I: Integer;
begin
  Generator := TStringGenerator.Create(5, 10, TStringCharSet.Alpha);
  Value := Generator.GenerateValue;
  Text := Value.AsString;

  Assert.IsTrue((Text.Length >= 5) and (Text.Length <= 10), 'String length should be in range [5, 10]');

  for I := 1 to Text.Length do
    Assert.IsTrue(IsAlpha(Text[I]), 'All characters should be alphabetic');
end;

procedure TStringGeneratorTests.TestGenerateNumericString;
var
  Generator: IValueGenerator;
  Value: TValue;
  Text: string;
  I: Integer;
begin
  Generator := TStringGenerator.Create(3, 8, TStringCharSet.Numeric);
  Value := Generator.GenerateValue;
  Text := Value.AsString;

  Assert.IsTrue((Text.Length >= 3) and (Text.Length <= 8), 'String length should be in range [3, 8]');

  for I := 1 to Text.Length do
    Assert.IsTrue(IsNumeric(Text[I]), 'All characters should be numeric');
end;

procedure TStringGeneratorTests.TestGenerateAsciiString;
var
  Generator: IValueGenerator;
  Value: TValue;
  Text: string;
  I: Integer;
begin
  Generator := TStringGenerator.Create(5, 15, TStringCharSet.Ascii);
  Value := Generator.GenerateValue;
  Text := Value.AsString;

  Assert.IsTrue((Text.Length >= 5) and (Text.Length <= 15), 'String length should be in range [5, 15]');

  for I := 1 to Text.Length do
    Assert.IsTrue(IsAscii(Text[I]), 'All characters should be ASCII (32-126)');
end;

procedure TStringGeneratorTests.TestGenerateUnicodeString;
var
  Generator: IValueGenerator;
  Value: TValue;
  Text: string;
begin
  Generator := TStringGenerator.Create(5, 15, TStringCharSet.Unicode);
  Value := Generator.GenerateValue;
  Text := Value.AsString;

  Assert.IsTrue((Text.Length >= 5) and (Text.Length <= 15), 'String length should be in range [5, 15]');
  // Unicode strings may contain characters outside basic ASCII range
  Assert.IsTrue(Text.Length > 0, 'Generated string should not be empty');
end;

procedure TStringGeneratorTests.TestGenerateEmail;
var
  Generator: IValueGenerator;
  Value: TValue;
  Email: string;
  AtPos: Integer;
begin
  Generator := TStringGenerator.Create(0, 0, TStringCharSet.Email);
  Value := Generator.GenerateValue;
  Email := Value.AsString;

  Assert.IsTrue(Email.Contains('@'), 'Email should contain @ symbol');
  Assert.IsTrue(Email.Length > 3, 'Email should have minimum length');

  AtPos := Email.IndexOf('@');
  Assert.IsTrue(AtPos > 0, 'Email should have local part before @');
  Assert.IsTrue(AtPos < Email.Length - 1, 'Email should have domain after @');
end;

procedure TStringGeneratorTests.TestGenerateUrl;
var
  Generator: IValueGenerator;
  Value: TValue;
  Url: string;
begin
  Generator := TStringGenerator.Create(True); // With protocol
  Value := Generator.GenerateValue;
  Url := Value.AsString;

  Assert.IsTrue(Url.Length > 0, 'URL should not be empty');
  Assert.IsTrue(Url.Contains('.'), 'URL should contain a domain');
  Assert.IsTrue(Url.StartsWith('http://') or Url.StartsWith('https://') or Url.StartsWith('ftp://'),
                'URL with protocol should start with http://, https://, or ftp://');
end;

procedure TStringGeneratorTests.TestGenerateUrlWithoutProtocol;
var
  Generator: IValueGenerator;
  Value: TValue;
  Url: string;
begin
  Generator := TStringGenerator.Create(False); // Without protocol
  Value := Generator.GenerateValue;
  Url := Value.AsString;

  Assert.IsTrue(Url.Length > 0, 'URL should not be empty');
  Assert.IsTrue(Url.Contains('.'), 'URL should contain a domain');
  Assert.IsFalse(Url.Contains('://'), 'URL without protocol should not contain ://');
end;

procedure TStringGeneratorTests.TestGenerateFromRegexSimple;
var
  Generator: IValueGenerator;
  Value: TValue;
  Text: string;
begin
  Generator := TStringGenerator.Create('[a-z][0-9]');
  Value := Generator.GenerateValue;
  Text := Value.AsString;

  Assert.AreEqual(2, Text.Length, 'Pattern [a-z][0-9] should generate 2 characters');
  Assert.IsTrue((Text[1] >= 'a') and (Text[1] <= 'z'), 'First character should be lowercase letter');
  Assert.IsTrue((Text[2] >= '0') and (Text[2] <= '9'), 'Second character should be digit');
end;

procedure TStringGeneratorTests.TestShrinkStringTowardEmpty;
var
  Generator: IValueGenerator;
  Value: TValue;
  Shrinks: IList<TValue>;
begin
  Generator := TStringGenerator.Create(0, 100, TStringCharSet.Alpha);
  Value := TValue.From<string>('ABCDEF');
  Shrinks := Generator.Shrink(Value);

  Assert.IsTrue(Shrinks.Count > 0, 'String should shrink to simpler candidates');

  // First shrink candidate should be empty string
  Assert.AreEqual('', Shrinks[0].AsString, 'First shrink candidate should be empty string');
end;

procedure TStringGeneratorTests.TestShrinkStringTowardSimpler;
var
  Generator: IValueGenerator;
  Value: TValue;
  Shrinks: IList<TValue>;
  I: Integer;
  ShrunkLength: Integer;
  OriginalLength: Integer;
begin
  Generator := TStringGenerator.Create(0, 100, TStringCharSet.Alpha);
  Value := TValue.From<string>('HELLO');
  Shrinks := Generator.Shrink(Value);

  Assert.IsTrue(Shrinks.Count > 0, 'String should shrink to simpler candidates');

  OriginalLength := 5;
  for I := 0 to Shrinks.Count - 1 do
  begin
    ShrunkLength := Shrinks[I].AsString.Length;
    Assert.IsTrue(ShrunkLength <= OriginalLength,
                  'Each shrink candidate should be shorter than or equal to original');
  end;
end;

procedure TStringGeneratorTests.Shrink_StringAtMinLen_SimplifiesCharacters;
begin
  const Generator: IValueGenerator = TStringGenerator.Create(3, 10, TStringCharSet.Alpha);

  const Candidates = Generator.Shrink(TValue.From<string>('xyz'));

  const HasSimplerFirstCharacter = Candidates.Any(function(const Candidate: TValue): Boolean
                                                  begin
                                                    Result := (Candidate.AsString = 'ayz');
                                                  end);
  const AllKeepMinLen = Candidates.All(function(const Candidate: TValue): Boolean
                                       begin
                                         Result := (Candidate.AsString.Length = 3);
                                       end);
  Assert.IsTrue(HasSimplerFirstCharacter, 'The first character must simplify to "a"');
  Assert.IsTrue(AllKeepMinLen, 'No candidate may drop below MinLen');
end;

procedure TStringGeneratorTests.Create_InvalidLengthBounds_RaisesArgumentOutOfRange(const MinLen: Integer; const MaxLen: Integer);
begin
  Assert.WillRaise(
    procedure
    begin
      TStringGenerator.Create(MinLen, MaxLen, TStringCharSet.Alpha);
    end,
    EArgumentOutOfRangeException);
end;

procedure TStringGeneratorTests.Create_RegexCharSetWithoutPattern_RaisesArgumentException;
begin
  Assert.WillRaise(
    procedure
    begin
      TStringGenerator.Create(1, 5, TStringCharSet.Regex);
    end,
    EArgumentException);
end;

procedure TStringGeneratorTests.GenerateValue_RegexPattern_MatchesPattern(const Pattern: string);
begin
  const Generator: IValueGenerator = TStringGenerator.Create(Pattern);
  const FullMatchPattern = Format('\A(?:%s)\z', [Pattern]);

  for var Iteration := 1 to 200 do
  begin
    const Generated = Generator.GenerateValue;

    const Text = Generated.AsString;
    const IsMatch = TRegEx.IsMatch(Text, FullMatchPattern);
    Assert.IsTrue(IsMatch, Format('"%s" does not match %s', [Text, Pattern]));
  end;
end;

procedure TStringGeneratorTests.Create_InvalidRegexPattern_RaisesArgumentException(const Pattern: string);
begin
  Assert.WillRaise(
    procedure
    begin
      TStringGenerator.Create(Pattern);
    end,
    EArgumentException);
end;

procedure TStringGeneratorTests.Shrink_RegexValue_CandidatesMatchPatternAndAreShorterOrSimpler;
begin
  const Pattern = '[a-z]{2,5}[0-9]';
  const FullMatchPattern = Format('\A(?:%s)\z', [Pattern]);
  const Generator: IValueGenerator = TStringGenerator.Create(Pattern);
  const Original = 'hello7';

  const Candidates = Generator.Shrink(TValue.From<string>(Original));

  Assert.IsTrue(Candidates.Count > 0, 'A regex value longer than its minimum must have shrink candidates');
  for var Candidate in Candidates do
  begin
    const Text = Candidate.AsString;
    const IsMatch = TRegEx.IsMatch(Text, FullMatchPattern);
    const IsSimpler = ((Text.Length < Original.Length) or ((Text.Length = Original.Length) and (Text < Original)));
    Assert.IsTrue(IsMatch, Format('Candidate "%s" does not match %s', [Text, Pattern]));
    Assert.IsTrue(IsSimpler, Format('Candidate "%s" is not simpler than "%s"', [Text, Original]));
  end;
end;

procedure TStringGeneratorTests.GenerateValue_Email_HasValidLocalPart;
begin
  const Generator: IValueGenerator = TStringGenerator.Create(0, 0, TStringCharSet.Email);

  for var Iteration := 1 to 500 do
  begin
    const Generated = Generator.GenerateValue;

    const Email = Generated.AsString;
    const LocalPart = Email.Substring(0, Email.IndexOf('@'));
    const IsValidLocalPart = TRegEx.IsMatch(LocalPart, '\A[a-z0-9]+(\.[a-z0-9]+)*\z');
    Assert.IsTrue(IsValidLocalPart, Format('Invalid local part in "%s"', [Email]));
  end;
end;

procedure TStringGeneratorTests.Shrink_Email_CandidatesAreValidEmails;
begin
  const Generator: IValueGenerator = TStringGenerator.Create(0, 0, TStringCharSet.Email);
  const Original = 'john.doe42@example.com';

  const Candidates = Generator.Shrink(TValue.From<string>(Original));

  Assert.IsTrue(Candidates.Count > 0, 'An e-mail address must have shrink candidates');
  for var Candidate in Candidates do
  begin
    const Email = Candidate.AsString;
    const IsValidEmail = TRegEx.IsMatch(Email, '\A[a-z0-9]+(\.[a-z0-9]+)*@[a-z]+\.com\z');
    Assert.IsTrue(IsValidEmail, Format('Candidate "%s" is not a valid e-mail address', [Email]));
  end;
end;

end.
