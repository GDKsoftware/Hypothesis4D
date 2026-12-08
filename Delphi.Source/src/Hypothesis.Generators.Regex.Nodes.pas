unit Hypothesis.Generators.Regex.Nodes;

interface

uses
  System.SysUtils,
  Spring.Collections;

type
  IRegexNode = interface
    ['{4C0E8D27-6B1A-4F59-9E2D-7A3B5C1F8E60}']

    procedure AppendRandom(const Builder: TStringBuilder);
    procedure AppendSimplest(const Builder: TStringBuilder);
  end;

  TRegexCharSetNode = class(TInterfacedObject, IRegexNode)
  private
    FChars: TArray<Char>;

  public
    constructor Create(const Chars: TArray<Char>);

    procedure AppendRandom(const Builder: TStringBuilder);
    procedure AppendSimplest(const Builder: TStringBuilder);
  end;

  TRegexSequenceNode = class(TInterfacedObject, IRegexNode)
  private
    FItems: IList<IRegexNode>;

  public
    constructor Create(const Items: IList<IRegexNode>);

    procedure AppendRandom(const Builder: TStringBuilder);
    procedure AppendSimplest(const Builder: TStringBuilder);
  end;

  TRegexAlternationNode = class(TInterfacedObject, IRegexNode)
  private
    FOptions: IList<IRegexNode>;

  public
    constructor Create(const Options: IList<IRegexNode>);

    procedure AppendRandom(const Builder: TStringBuilder);
    procedure AppendSimplest(const Builder: TStringBuilder);
  end;

  TRegexRepeatNode = class(TInterfacedObject, IRegexNode)
  private
    FItem: IRegexNode;
    FMinCount: Integer;
    FMaxCount: Integer;

  public
    constructor Create(const Item: IRegexNode; const MinCount: Integer; const MaxCount: Integer);

    procedure AppendRandom(const Builder: TStringBuilder);
    procedure AppendSimplest(const Builder: TStringBuilder);
  end;

implementation

{ TRegexCharSetNode }

constructor TRegexCharSetNode.Create(const Chars: TArray<Char>);
begin
  inherited Create;
  const SortedChars = TCollections.CreateList<Char>(Chars);
  SortedChars.Sort;
  FChars := SortedChars.ToArray;
end;

procedure TRegexCharSetNode.AppendRandom(const Builder: TStringBuilder);
begin
  Builder.Append(FChars[Random(Length(FChars))]);
end;

procedure TRegexCharSetNode.AppendSimplest(const Builder: TStringBuilder);
begin
  Builder.Append(FChars[0]);
end;

{ TRegexSequenceNode }

constructor TRegexSequenceNode.Create(const Items: IList<IRegexNode>);
begin
  inherited Create;
  FItems := Items;
end;

procedure TRegexSequenceNode.AppendRandom(const Builder: TStringBuilder);
begin
  for var Item in FItems do
  begin
    Item.AppendRandom(Builder);
  end;
end;

procedure TRegexSequenceNode.AppendSimplest(const Builder: TStringBuilder);
begin
  for var Item in FItems do
  begin
    Item.AppendSimplest(Builder);
  end;
end;

{ TRegexAlternationNode }

constructor TRegexAlternationNode.Create(const Options: IList<IRegexNode>);
begin
  inherited Create;
  FOptions := Options;
end;

procedure TRegexAlternationNode.AppendRandom(const Builder: TStringBuilder);
begin
  const Option = FOptions[Random(FOptions.Count)];
  Option.AppendRandom(Builder);
end;

procedure TRegexAlternationNode.AppendSimplest(const Builder: TStringBuilder);
begin
  const FirstOption = FOptions.First;
  FirstOption.AppendSimplest(Builder);
end;

{ TRegexRepeatNode }

constructor TRegexRepeatNode.Create(const Item: IRegexNode; const MinCount: Integer; const MaxCount: Integer);
begin
  inherited Create;
  FItem := Item;
  FMinCount := MinCount;
  FMaxCount := MaxCount;
end;

procedure TRegexRepeatNode.AppendRandom(const Builder: TStringBuilder);
begin
  const Count = FMinCount + Random(FMaxCount - FMinCount + 1);
  for var Iteration := 1 to Count do
  begin
    FItem.AppendRandom(Builder);
  end;
end;

procedure TRegexRepeatNode.AppendSimplest(const Builder: TStringBuilder);
begin
  for var Iteration := 1 to FMinCount do
  begin
    FItem.AppendSimplest(Builder);
  end;
end;

end.
