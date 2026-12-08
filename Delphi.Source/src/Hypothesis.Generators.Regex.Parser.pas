unit Hypothesis.Generators.Regex.Parser;

interface

uses
  System.SysUtils,
  Spring.Collections,
  Hypothesis.Generators.Regex.Nodes;

type
  TRegexParser = class
  private
    FPattern: string;
    FPosition: Integer;

    class function PrintableChars: TArray<Char>;
    class function WordChars: TArray<Char>;
    class function CharRange(const First: Char; const Last: Char): TArray<Char>;
    class function Complement(const Chars: TArray<Char>): TArray<Char>;
    class function EmptyNode: IRegexNode;

    constructor Create(const Pattern: string);

    function ParsePattern: IRegexNode;
    function ParseAlternation: IRegexNode;
    function ParseSequence: IRegexNode;
    function IsSequenceEnd: Boolean;
    function ParseAtom: IRegexNode;
    function ParseEscapeNode: IRegexNode;
    function ParseGroup: IRegexNode;
    function ParseClass: IRegexNode;
    procedure AddClassItem(const Chars: ISet<Char>);
    function ParseEscape: TArray<Char>;
    function ParseQuantifier(const Item: IRegexNode): IRegexNode;
    function TryParseCountRange(out MinCount: Integer; out MaxCount: Integer): Boolean;
    function ParseNumber: Integer;
    function HasMore: Boolean;
    function IsDigitAt(const Position: Integer): Boolean;
    function Current: Char;
    function NextChar: Char;
    procedure Expect(const Expected: Char; const Reason: string);
    function SyntaxError(const Reason: string): EArgumentException;

  public
    class function Parse(const Pattern: string): IRegexNode;
  end;

implementation

const
  FirstPrintable = ' ';
  LastPrintable = '~';
  UnboundedRepeatExtra = 4;
  MaxRepeatCount = 1000;

resourcestring
  InvalidPattern = 'Invalid regex pattern "%s" at position %d: %s';
  UnmatchedClosingParenthesis = 'unmatched ")"';
  NothingToRepeat = 'nothing to repeat';
  UnclosedGroup = 'missing ")"';
  UnsupportedGroup = 'only plain groups "(...)" and "(?:...)" are supported';
  UnclosedClass = 'missing "]"';
  EmptyClass = 'character class matches no printable character';
  ReversedClassRange = 'character range is reversed';
  TrailingBackslash = 'pattern ends with "\"';
  UnsupportedEscape = 'escape "\%s" is not supported';
  UnclosedRepeat = 'missing "}"';
  ReversedRepeat = 'repeat count {n,m} has n greater than m';
  RepeatTooLarge = 'repeat count is larger than %d';

class function TRegexParser.Parse(const Pattern: string): IRegexNode;
begin
  const Parser = TRegexParser.Create(Pattern);
  try
    Result := Parser.ParsePattern;
  finally
    Parser.Free;
  end;
end;

class function TRegexParser.PrintableChars: TArray<Char>;
begin
  Result := CharRange(FirstPrintable, LastPrintable);
end;

class function TRegexParser.WordChars: TArray<Char>;
begin
  Result := CharRange('0', '9') + CharRange('A', 'Z') + ['_'] + CharRange('a', 'z');
end;

class function TRegexParser.CharRange(const First: Char; const Last: Char): TArray<Char>;
begin
  SetLength(Result, Ord(Last) - Ord(First) + 1);
  for var Index := 0 to High(Result) do
  begin
    Result[Index] := Chr(Ord(First) + Index);
  end;
end;

class function TRegexParser.Complement(const Chars: TArray<Char>): TArray<Char>;
begin
  const Excluded = TCollections.CreateSet<Char>(Chars);
  const Remaining = TCollections.CreateList<Char>;
  for var Ch in PrintableChars do
  begin
    if not Excluded.Contains(Ch) then
      Remaining.Add(Ch);
  end;

  Result := Remaining.ToArray;
end;

class function TRegexParser.EmptyNode: IRegexNode;
begin
  Result := TRegexSequenceNode.Create(TCollections.CreateList<IRegexNode>);
end;

constructor TRegexParser.Create(const Pattern: string);
begin
  inherited Create;
  FPattern := Pattern;
  FPosition := 1;
end;

function TRegexParser.ParsePattern: IRegexNode;
begin
  Result := ParseAlternation;
  if HasMore then
    raise SyntaxError(UnmatchedClosingParenthesis);
end;

function TRegexParser.ParseAlternation: IRegexNode;
begin
  const Options = TCollections.CreateList<IRegexNode>;
  const FirstOption = ParseSequence;
  Options.Add(FirstOption);
  while HasMore and (Current = '|') do
  begin
    Inc(FPosition);
    const NextOption = ParseSequence;
    Options.Add(NextOption);
  end;

  const HasSingleOption = (Options.Count = 1);
  if HasSingleOption then
    Exit(FirstOption);

  Result := TRegexAlternationNode.Create(Options);
end;

function TRegexParser.ParseSequence: IRegexNode;
begin
  const Items = TCollections.CreateList<IRegexNode>;
  while not IsSequenceEnd do
  begin
    const Atom = ParseAtom;
    const Quantified = ParseQuantifier(Atom);
    Items.Add(Quantified);
  end;

  Result := TRegexSequenceNode.Create(Items);
end;

function TRegexParser.IsSequenceEnd: Boolean;
begin
  Result := (not HasMore) or CharInSet(Current, ['|', ')']);
end;

function TRegexParser.ParseAtom: IRegexNode;
begin
  const Ch = NextChar;
  case Ch of
    '('           : Result := ParseGroup;
    '['           : Result := ParseClass;
    '.'           : Result := TRegexCharSetNode.Create(PrintableChars);
    '\'           : Result := ParseEscapeNode;
    '^', '$'      : Result := EmptyNode;
    '*', '+', '?' : raise SyntaxError(NothingToRepeat);
  else
    Result := TRegexCharSetNode.Create([Ch]);
  end;
end;

function TRegexParser.ParseEscapeNode: IRegexNode;
begin
  const Escaped = ParseEscape;
  Result := TRegexCharSetNode.Create(Escaped);
end;

function TRegexParser.ParseGroup: IRegexNode;
begin
  const IsSpecialGroup = (HasMore and (Current = '?'));
  if IsSpecialGroup then
  begin
    const IsNonCapturing = ((FPosition < Length(FPattern)) and (FPattern[FPosition + 1] = ':'));
    if not IsNonCapturing then
      raise SyntaxError(UnsupportedGroup);

    Inc(FPosition, 2);
  end;

  Result := ParseAlternation;
  Expect(')', UnclosedGroup);
end;

function TRegexParser.ParseClass: IRegexNode;
begin
  const IsNegated = (HasMore and (Current = '^'));
  if IsNegated then
    Inc(FPosition);

  const Members = TCollections.CreateSet<Char>;
  repeat
    if not HasMore then
      raise SyntaxError(UnclosedClass);

    AddClassItem(Members);
  until HasMore and (Current = ']');
  Inc(FPosition);

  var Chars := Members.ToArray;
  if IsNegated then
    Chars := Complement(Chars);

  const IsEmpty = (Length(Chars) = 0);
  if IsEmpty then
    raise SyntaxError(EmptyClass);

  Result := TRegexCharSetNode.Create(Chars);
end;

procedure TRegexParser.AddClassItem(const Chars: ISet<Char>);
begin
  const First = NextChar;
  const IsEscape = (First = '\');
  if IsEscape then
  begin
    const Escaped = ParseEscape;
    Chars.AddRange(Escaped);
    Exit;
  end;

  const IsRange = ((FPosition < Length(FPattern)) and (Current = '-') and (FPattern[FPosition + 1] <> ']'));
  if not IsRange then
  begin
    Chars.Add(First);
    Exit;
  end;

  Inc(FPosition);
  var Last := NextChar;
  const IsEscapedLast = (Last = '\');
  if IsEscapedLast then
    Last := NextChar;

  const IsReversed = (First > Last);
  if IsReversed then
    raise SyntaxError(ReversedClassRange);

  const RangeChars = CharRange(First, Last);
  Chars.AddRange(RangeChars);
end;

function TRegexParser.ParseEscape: TArray<Char>;
begin
  if not HasMore then
    raise SyntaxError(TrailingBackslash);

  const Escaped = NextChar;
  case Escaped of
    'd': Result := CharRange('0', '9');
    'D': Result := Complement(CharRange('0', '9'));
    'w': Result := WordChars;
    'W': Result := Complement(WordChars);
    's': Result := [' '];
    'S': Result := Complement([' ']);
    't': Result := [#9];
    'n': Result := [#10];
    'r': Result := [#13];
  else
    const IsUnsupportedLetterOrDigit = CharInSet(Escaped, ['0'..'9', 'A'..'Z', 'a'..'z']);
    if IsUnsupportedLetterOrDigit then
      raise SyntaxError(Format(UnsupportedEscape, [Escaped]));

    Result := [Escaped];
  end;
end;

function TRegexParser.ParseQuantifier(const Item: IRegexNode): IRegexNode;
begin
  if not HasMore then
    Exit(Item);

  var MinCount := 0;
  var MaxCount := 0;
  case Current of
    '*':
      begin
        MaxCount := UnboundedRepeatExtra;
        Inc(FPosition);
      end;
    '+':
      begin
        MinCount := 1;
        MaxCount := 1 + UnboundedRepeatExtra;
        Inc(FPosition);
      end;
    '?':
      begin
        MaxCount := 1;
        Inc(FPosition);
      end;
    '{':
      begin
        if not TryParseCountRange(MinCount, MaxCount) then
          Exit(Item);
      end;
  else
    Exit(Item);
  end;

  const IsLazy = (HasMore and (Current = '?'));
  if IsLazy then
    Inc(FPosition);

  Result := TRegexRepeatNode.Create(Item, MinCount, MaxCount);
end;

function TRegexParser.TryParseCountRange(out MinCount: Integer; out MaxCount: Integer): Boolean;
begin
  MinCount := 0;
  MaxCount := 0;
  const StartsWithNumber = IsDigitAt(FPosition + 1);
  if not StartsWithNumber then
    Exit(False);

  Inc(FPosition);
  MinCount := ParseNumber;
  MaxCount := MinCount;

  const HasUpperPart = (HasMore and (Current = ','));
  if HasUpperPart then
  begin
    Inc(FPosition);
    if IsDigitAt(FPosition) then
      MaxCount := ParseNumber
    else
      MaxCount := MinCount + UnboundedRepeatExtra;
  end;

  Expect('}', UnclosedRepeat);
  const IsReversed = (MinCount > MaxCount);
  if IsReversed then
    raise SyntaxError(ReversedRepeat);

  Result := True;
end;

function TRegexParser.ParseNumber: Integer;
begin
  Result := 0;
  while IsDigitAt(FPosition) do
  begin
    const Digit = Ord(NextChar) - Ord('0');
    Result := (Result * 10) + Digit;
    const IsTooLarge = (Result > MaxRepeatCount);
    if IsTooLarge then
      raise SyntaxError(Format(RepeatTooLarge, [MaxRepeatCount]));
  end;
end;

function TRegexParser.HasMore: Boolean;
begin
  Result := FPosition <= Length(FPattern);
end;

function TRegexParser.IsDigitAt(const Position: Integer): Boolean;
begin
  Result := (Position <= Length(FPattern)) and CharInSet(FPattern[Position], ['0'..'9']);
end;

function TRegexParser.Current: Char;
begin
  Result := FPattern[FPosition];
end;

function TRegexParser.NextChar: Char;
begin
  Result := FPattern[FPosition];
  Inc(FPosition);
end;

procedure TRegexParser.Expect(const Expected: Char; const Reason: string);
begin
  const IsExpected = (HasMore and (Current = Expected));
  if not IsExpected then
    raise SyntaxError(Reason);

  Inc(FPosition);
end;

function TRegexParser.SyntaxError(const Reason: string): EArgumentException;
begin
  Result := EArgumentException.CreateFmt(InvalidPattern, [FPattern, FPosition, Reason]);
end;

end.
