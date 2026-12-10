unit Hypothesis.Generators.Strings;

interface

uses
  System.SysUtils,
  System.Rtti,
  Spring.Collections,
  Hypothesis.Generators.Interfaces;

type
  TStringCharSet = (Any, Alpha, Numeric, Ascii, Unicode, Email, Url, Regex);

  TStringGenerator = class(TInterfacedObject, IValueGenerator)
  private
    FMinLen: Integer;
    FMaxLen: Integer;
    FCharSet: TStringCharSet;
    FPatternGenerator: IValueGenerator;

    class function UrlPattern(const IncludeProtocol: Boolean): string;

    procedure GuardLengths;
    function CreatePatternGenerator: IValueGenerator;
    function GenerateChar: Char;
    function SimplifyChar(const Ch: Char): Char;

  public
    constructor Create(const MinLen: Integer; const MaxLen: Integer; const CharSet: TStringCharSet); overload;
    constructor Create(const IncludeProtocol: Boolean); overload;
    constructor Create(const RegexPattern: string); overload;

    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

implementation

uses
  Hypothesis.Generators.Regex;

const
  EmailPattern = '[a-z0-9]{1,8}(\.[a-z0-9]{1,8}){0,2}@(example|test|mail|email|domain)\.com';
  UrlProtocolPattern = '(https?|ftp)://';
  UrlHostAndPathPattern = '(example\.com|test\.com|website\.org|site\.net|domain\.io)' +
                          '(/index|/page|/api/data|/users/profile|/docs)?';
  UrlWithProtocolPattern = UrlProtocolPattern + UrlHostAndPathPattern;

resourcestring
  UnsupportedCharSet = 'Unsupported string character set: %d';
  InvalidLengths = 'String length range is invalid: MinLen (%d) must be at least 0 and at most MaxLen (%d)';
  RegexNeedsPattern = 'TStringCharSet.Regex needs a pattern; create the generator with TStringGenerator.Create(RegexPattern)';

class function TStringGenerator.UrlPattern(const IncludeProtocol: Boolean): string;
begin
  if IncludeProtocol then
    Result := UrlWithProtocolPattern
  else
    Result := UrlHostAndPathPattern;
end;

constructor TStringGenerator.Create(const MinLen: Integer; const MaxLen: Integer; const CharSet: TStringCharSet);
begin
  inherited Create;
  FMinLen := MinLen;
  FMaxLen := MaxLen;
  FCharSet := CharSet;
  GuardLengths;
  FPatternGenerator := CreatePatternGenerator;
end;

constructor TStringGenerator.Create(const IncludeProtocol: Boolean);
begin
  inherited Create;
  FCharSet := TStringCharSet.Url;
  const Pattern = UrlPattern(IncludeProtocol);
  FPatternGenerator := TRegexGenerator.Create(Pattern);
end;

constructor TStringGenerator.Create(const RegexPattern: string);
begin
  inherited Create;
  FCharSet := TStringCharSet.Regex;
  FPatternGenerator := TRegexGenerator.Create(RegexPattern);
end;

procedure TStringGenerator.GuardLengths;
begin
  const IsValid = ((FMinLen >= 0) and (FMinLen <= FMaxLen));
  if not IsValid then
    raise EArgumentOutOfRangeException.CreateFmt(InvalidLengths, [FMinLen, FMaxLen]);
end;

function TStringGenerator.CreatePatternGenerator: IValueGenerator;
begin
  case FCharSet of
    TStringCharSet.Email   : Result := TRegexGenerator.Create(EmailPattern);
    TStringCharSet.Url     : Result := TRegexGenerator.Create(UrlWithProtocolPattern);
    TStringCharSet.Regex   : raise EArgumentException.Create(RegexNeedsPattern);
    TStringCharSet.Any,
    TStringCharSet.Alpha,
    TStringCharSet.Numeric,
    TStringCharSet.Ascii,
    TStringCharSet.Unicode : Result := nil;
  else
    raise ENotSupportedException.CreateFmt(UnsupportedCharSet, [Ord(FCharSet)]);
  end;
end;

function TStringGenerator.GenerateChar: Char;
begin
  case FCharSet of
    TStringCharSet.Alpha:
      begin
        if Random(2) = 0 then
          Result := Chr(Ord('A') + Random(26))
        else
          Result := Chr(Ord('a') + Random(26));
      end;

    TStringCharSet.Numeric:
      Result := Chr(Ord('0') + Random(10));

    TStringCharSet.Any:
      Result := Chr(32 + Random(95));

    TStringCharSet.Ascii:
      Result := Chr(32 + Random(95));

    TStringCharSet.Unicode:
      begin
        // Generate Unicode characters from various ranges
        case Random(4) of
          0: Result := Chr(32 + Random(95));             // Basic Latin
          1: Result := Chr($00A0 + Random(96));          // Latin-1 Supplement
          2: Result := Chr($0100 + Random(128));         // Latin Extended-A
          3: Result := Chr($0370 + Random(128));         // Greek and Coptic
        else
          Result := Chr(32 + Random(95));
        end;
      end;
  else
    Result := ' ';
  end;
end;

function TStringGenerator.SimplifyChar(const Ch: Char): Char;
begin
  case FCharSet of
    TStringCharSet.Alpha:
      begin
        if (Ch >= 'a') and (Ch <= 'z') then
          Result := 'a'
        else if (Ch >= 'A') and (Ch <= 'Z') then
          Result := 'A'
        else
          Result := Ch;
      end;

    TStringCharSet.Numeric:
      Result := '0';

    TStringCharSet.Any:
      Result := ' ';

    TStringCharSet.Ascii:
      Result := ' ';

    TStringCharSet.Unicode:
      Result := 'a';
  else
    Result := Ch;
  end;
end;

function TStringGenerator.GenerateValue: TValue;
var
  Len: Integer;
  Builder: TStringBuilder;
  I: Integer;
begin
  if Assigned(FPatternGenerator) then
    Exit(FPatternGenerator.GenerateValue);

  Len := FMinLen + Random(FMaxLen - FMinLen + 1);
  Builder := TStringBuilder.Create(Len);
  try
    for I := 1 to Len do
      Builder.Append(GenerateChar);

    Result := TValue.From<string>(Builder.ToString);
  finally
    Builder.Free;
  end;
end;

function TStringGenerator.Shrink(const Value: TValue): IList<TValue>;
var
  StrValue: string;
  Candidates: IList<TValue>;
  NewLen: Integer;
  HalfLen: Integer;
  I: Integer;
  Simplified: string;
begin
  if Assigned(FPatternGenerator) then
    Exit(FPatternGenerator.Shrink(Value));

  Candidates := TCollections.CreateList<TValue>;
  StrValue := Value.AsString;

  if StrValue.Length > FMinLen then
  begin
    Candidates.Add(TValue.From<string>(StrValue.Substring(0, FMinLen)));

    HalfLen := (StrValue.Length + FMinLen) div 2;
    if (HalfLen > FMinLen) and (HalfLen < StrValue.Length) then
      Candidates.Add(TValue.From<string>(StrValue.Substring(0, HalfLen)));

    NewLen := StrValue.Length - 1;
    if NewLen > FMinLen then
      Candidates.Add(TValue.From<string>(StrValue.Substring(0, NewLen)));
  end;

  Simplified := StrValue;
  for I := 1 to Simplified.Length do
  begin
    if Simplified[I] <> SimplifyChar(Simplified[I]) then
    begin
      Simplified[I] := SimplifyChar(Simplified[I]);
      Candidates.Add(TValue.From<string>(Simplified));
      Break;
    end;
  end;

  Result := Candidates;
end;

end.
