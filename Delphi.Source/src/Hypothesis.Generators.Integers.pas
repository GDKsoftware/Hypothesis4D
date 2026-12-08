unit Hypothesis.Generators.Integers;

interface

uses
  System.SysUtils,
  System.Rtti,
  Spring.Collections,
  Hypothesis.Generators.Interfaces;

type
  TIntegerGenerator = class(TInterfacedObject, IValueGenerator)
  private
    FMin: Int64;
    FMax: Int64;
    FExcludeZero: Boolean;

    procedure GuardBounds;
    function GenerateInRange: Int64;
    function Span: UInt64;
    function RandomUpTo(const Limit: UInt64): UInt64;
    function RandomBits: UInt64;
    function AddOffsetToMin(const Offset: UInt64): Int64;

  public
    constructor Create(const Min: Int64; const Max: Int64; const ExcludeZero: Boolean = False);

    function GenerateValue: TValue;
    function Shrink(const Value: TValue): IList<TValue>;
  end;

implementation

resourcestring
  MinAboveMax = 'Integer range is reversed: Min (%d) is greater than Max (%d)';
  OnlyZeroExcluded = 'Integer range [0, 0] has no values left when zero is excluded';

constructor TIntegerGenerator.Create(const Min: Int64; const Max: Int64; const ExcludeZero: Boolean);
begin
  inherited Create;
  FMin := Min;
  FMax := Max;
  FExcludeZero := ExcludeZero;
  GuardBounds;
end;

procedure TIntegerGenerator.GuardBounds;
begin
  const IsReversed = (FMin > FMax);
  if IsReversed then
    raise EArgumentOutOfRangeException.CreateFmt(MinAboveMax, [FMin, FMax]);

  const HasOnlyZero = (FExcludeZero and (FMin = 0) and (FMax = 0));
  if HasOnlyZero then
    raise EArgumentOutOfRangeException.Create(OnlyZeroExcluded);
end;

function TIntegerGenerator.GenerateValue: TValue;
begin
  var Generated: Int64;
  repeat
    Generated := GenerateInRange;
  until (not FExcludeZero) or (Generated <> 0);

  Result := TValue.From<Int64>(Generated);
end;

function TIntegerGenerator.GenerateInRange: Int64;
begin
  const Offset = RandomUpTo(Span);
  Result := AddOffsetToMin(Offset);
end;

function TIntegerGenerator.Span: UInt64;
begin
  const CrossesZero = ((FMin < 0) and (FMax >= 0));
  if CrossesZero then
    Result := UInt64(FMax) + UInt64(-(FMin + 1)) + 1
  else
    Result := UInt64(FMax - FMin);
end;

function TIntegerGenerator.RandomUpTo(const Limit: UInt64): UInt64;
begin
  var Mask := Limit;
  Mask := Mask or (Mask shr 1);
  Mask := Mask or (Mask shr 2);
  Mask := Mask or (Mask shr 4);
  Mask := Mask or (Mask shr 8);
  Mask := Mask or (Mask shr 16);
  Mask := Mask or (Mask shr 32);

  repeat
    Result := RandomBits and Mask;
  until Result <= Limit;
end;

function TIntegerGenerator.RandomBits: UInt64;
const
  ChunkBits = 16;
  ChunkCount = 4;
begin
  Result := 0;
  for var Iteration := 1 to ChunkCount do
  begin
    const Chunk = UInt64(Random(1 shl ChunkBits));
    Result := (Result shl ChunkBits) or Chunk;
  end;
end;

function TIntegerGenerator.AddOffsetToMin(const Offset: UInt64): Int64;
const
  HalfOfUInt64 = UInt64(High(Int64)) + 1;
begin
  const FitsInInt64 = (Offset < HalfOfUInt64);
  if FitsInInt64 then
    Exit(FMin + Int64(Offset));

  Result := FMin + High(Int64) + 1;
  Result := Result + Int64(Offset - HalfOfUInt64);
end;

function TIntegerGenerator.Shrink(const Value: TValue): IList<TValue>;
var
  IntValue: Int64;
  Candidates: IList<TValue>;
  Step: Int64;
  Candidate: Int64;
begin
  Candidates := TCollections.CreateList<TValue>;
  IntValue := Value.AsInt64;

  if IntValue = 0 then
    Exit(Candidates);

  if (IntValue >= FMin) and (IntValue <= FMax) then
  begin
    if (IntValue > 0) and (FMin <= 0) and (not FExcludeZero) then
      Candidates.Add(TValue.From<Int64>(0));

    if (IntValue < 0) and (FMax >= 0) and (not FExcludeZero) then
      Candidates.Add(TValue.From<Int64>(0));

    Step := Abs(IntValue div 2);
    while Step > 0 do
    begin
      if IntValue > 0 then
      begin
        Candidate := IntValue - Step;
        if (Candidate >= FMin) and (Candidate <> IntValue) then
        begin
          if (not FExcludeZero) or (Candidate <> 0) then
            Candidates.Add(TValue.From<Int64>(Candidate));
        end;
      end
      else
      begin
        Candidate := IntValue + Step;
        if (Candidate <= FMax) and (Candidate <> IntValue) then
        begin
          if (not FExcludeZero) or (Candidate <> 0) then
            Candidates.Add(TValue.From<Int64>(Candidate));
        end;
      end;

      Step := Step div 2;
    end;
  end;

  Result := Candidates;
end;

end.
