unit Hypothesis.Generators.Regex;

interface

uses
  System.SysUtils,
  System.Rtti,
  System.RegularExpressions,
  Spring.Collections,
  Hypothesis.Generators.Interfaces,
  Hypothesis.Generators.Regex.Nodes;

type
  TRegexGenerator = class(TInterfacedObject, IValueGenerator)
  private
    FRoot: IRegexNode;
    FFullMatch: TRegEx;

    function SimplestValue: string;
    procedure AddCandidate(const Candidates: IList<TValue>; const Candidate: string; const Original: string);
    procedure AddDeletions(const Candidates: IList<TValue>; const Original: string);
    procedure AddSimplerCharacters(const Candidates: IList<TValue>; const Original: string);
    function IsShortlexSmaller(const Candidate: string; const Original: string): Boolean;

  public
    constructor Create(const Pattern: string);

    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

implementation

uses
  Hypothesis.Generators.Regex.Parser;

const
  SimpleChars = ' 0Aa';

constructor TRegexGenerator.Create(const Pattern: string);
begin
  inherited Create;
  FRoot := TRegexParser.Parse(Pattern);
  const FullMatchPattern = Format('\A(?:%s)\z', [Pattern]);
  FFullMatch := TRegEx.Create(FullMatchPattern);
end;

function TRegexGenerator.GenerateValue: TValue;
begin
  const Builder = TStringBuilder.Create;
  try
    FRoot.AppendRandom(Builder);
    Result := TValue.From<string>(Builder.ToString);
  finally
    Builder.Free;
  end;
end;

function TRegexGenerator.Shrink(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  const Original = Value.AsString;

  const Simplest = SimplestValue;
  AddCandidate(Result, Simplest, Original);
  AddDeletions(Result, Original);
  AddSimplerCharacters(Result, Original);
end;

function TRegexGenerator.SimplestValue: string;
begin
  const Builder = TStringBuilder.Create;
  try
    FRoot.AppendSimplest(Builder);
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

procedure TRegexGenerator.AddCandidate(const Candidates: IList<TValue>; const Candidate: string; const Original: string);
begin
  const IsNew = (not Candidates.Any(function(const Existing: TValue): Boolean
                                    begin
                                      Result := (Existing.AsString = Candidate);
                                    end));
  const IsUsable = (IsNew and IsShortlexSmaller(Candidate, Original) and FFullMatch.IsMatch(Candidate));
  if IsUsable then
    Candidates.Add(TValue.From<string>(Candidate));
end;

procedure TRegexGenerator.AddDeletions(const Candidates: IList<TValue>; const Original: string);
begin
  for var Index := 1 to Original.Length do
  begin
    const Shorter = Original.Remove(Index - 1, 1);
    AddCandidate(Candidates, Shorter, Original);
  end;
end;

procedure TRegexGenerator.AddSimplerCharacters(const Candidates: IList<TValue>; const Original: string);
begin
  for var Index := 1 to Original.Length do
  begin
    for var Simple in SimpleChars do
    begin
      const IsSimpler = (Simple < Original[Index]);
      if not IsSimpler then
        Continue;

      var Simpler := Original;
      Simpler[Index] := Simple;
      AddCandidate(Candidates, Simpler, Original);
    end;
  end;
end;

function TRegexGenerator.IsShortlexSmaller(const Candidate: string; const Original: string): Boolean;
begin
  const IsShorter = (Candidate.Length < Original.Length);
  const IsSameLengthAndSmaller = ((Candidate.Length = Original.Length) and (CompareStr(Candidate, Original) < 0));
  Result := IsShorter or IsSameLengthAndSmaller;
end;

end.
