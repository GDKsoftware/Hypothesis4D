unit Hypothesis.Generators.DateTimes;

interface

uses
  System.Rtti,
  System.SysUtils,
  System.DateUtils,
  Spring.Collections,
  Hypothesis.Generators.Interfaces;

type
  /// <summary>
  /// Generator for TDateTime and TDate values.
  /// </summary>
  /// <remarks>
  /// Generates random dates and datetimes within a year range or a date range.
  /// Shrinking behavior: Dates shrink towards year 2000, January 1st, midnight.
  /// </remarks>
  TDateTimeGenerator = class(TInterfacedObject, IValueGenerator)
  private
    FMinDate: TDate;
    FMaxDate: TDate;
    FIncludeTime: Boolean;

    procedure GuardDates;
    function GenerateTime: TTime;
    procedure AddDateShrinks(const Candidates: IList<TValue>; const DateTime: TDateTime);
    procedure AddTimeShrinks(const Candidates: IList<TValue>; const DateTime: TDateTime);
    function ShrinkTarget: TDate;
    procedure AddDateCandidate(const Candidates: IList<TValue>; const Year: Word; const Month: Word; const Day: Word;
                               const TimePart: TDateTime);
    procedure AddCandidate(const Candidates: IList<TValue>; const Candidate: TDateTime);
  public
    constructor Create(const MinYear: Word; const MaxYear: Word; const IncludeTime: Boolean);
    constructor CreateForDates(const MinDate: TDate; const MaxDate: TDate; const IncludeTime: Boolean);

    /// <summary>
    /// Generates a random date or datetime value.
    /// </summary>
    function GenerateValue: TValue;

    /// <summary>
    /// Returns shrink candidates for the given date/datetime value.
    /// </summary>
    function Shrink(const Value: TValue): IList<TValue>;
  end;

  /// <summary>
  /// Generator for TTime values (time of day only).
  /// </summary>
  /// <remarks>
  /// Generates random times between 00:00:00.000 and 23:59:59.999.
  /// Shrinking behavior: Times shrink towards midnight (00:00:00.000).
  /// </remarks>
  TTimeGenerator = class(TInterfacedObject, IValueGenerator)
  public
    /// <summary>
    /// Generates a random time value.
    /// </summary>
    function GenerateValue: TValue;

    /// <summary>
    /// Returns shrink candidates for the given time value.
    /// </summary>
    function Shrink(const Value: TValue): IList<TValue>;
  end;

implementation

uses
  System.Math;

const
  PreferredYear = 2000;
  IsoDateFormat = 'yyyy-mm-dd';

resourcestring
  DatesReversed = 'Date range is reversed: MinDate (%s) is after MaxDate (%s)';

{ TDateTimeGenerator }

constructor TDateTimeGenerator.Create(const MinYear: Word; const MaxYear: Word;
                                       const IncludeTime: Boolean);
begin
  CreateForDates(EncodeDate(MinYear, 1, 1), EncodeDate(MaxYear, 12, 31), IncludeTime);
end;

constructor TDateTimeGenerator.CreateForDates(const MinDate: TDate; const MaxDate: TDate;
                                              const IncludeTime: Boolean);
begin
  inherited Create;
  FMinDate := Trunc(MinDate);
  FMaxDate := Trunc(MaxDate);
  FIncludeTime := IncludeTime;
  GuardDates;
end;

procedure TDateTimeGenerator.GuardDates;
begin
  const IsReversed = (FMinDate > FMaxDate);
  if not IsReversed then
    Exit;

  const MinDateText = FormatDateTime(IsoDateFormat, FMinDate, TFormatSettings.Invariant);
  const MaxDateText = FormatDateTime(IsoDateFormat, FMaxDate, TFormatSettings.Invariant);
  raise EArgumentOutOfRangeException.CreateFmt(DatesReversed, [MinDateText, MaxDateText]);
end;

function TDateTimeGenerator.GenerateValue: TValue;
begin
  const DayCount = Trunc(FMaxDate) - Trunc(FMinDate) + 1;
  const DatePart: TDate = FMinDate + Random(DayCount);

  if FIncludeTime then
    Exit(TValue.From<TDateTime>(DatePart + GenerateTime));

  Result := TValue.From<TDate>(DatePart);
end;

function TDateTimeGenerator.GenerateTime: TTime;
begin
  Result := EncodeTime(Random(24), Random(60), Random(60), Random(1000));
end;

function TDateTimeGenerator.Shrink(const Value: TValue): IList<TValue>;
begin
  Result := TCollections.CreateList<TValue>;
  const DateTime: TDateTime = Value.AsExtended;

  AddDateShrinks(Result, DateTime);
  if FIncludeTime then
    AddTimeShrinks(Result, DateTime);
end;

procedure TDateTimeGenerator.AddDateShrinks(const Candidates: IList<TValue>; const DateTime: TDateTime);
begin
  const TimePart: TDateTime = Frac(DateTime);
  var Year, Month, Day: Word;
  DecodeDate(DateTime, Year, Month, Day);

  const Target = ShrinkTarget;
  const IsAtTarget = (Trunc(DateTime) = Trunc(Target));
  if not IsAtTarget then
    AddCandidate(Candidates, Target);

  const IsAfterFirstOfMonth = (Day > 1);
  if IsAfterFirstOfMonth then
    AddDateCandidate(Candidates, Year, Month, 1, TimePart);

  const IsAfterJanuary = (Month > 1);
  if IsAfterJanuary then
    AddDateCandidate(Candidates, Year, 1, Day, TimePart);

  const TargetYear = YearOf(Target);
  const IsAfterTargetYear = (Year > TargetYear);
  const IsBeforeTargetYear = (Year < TargetYear);
  if IsAfterTargetYear then
    AddDateCandidate(Candidates, Year - 1, Month, Day, TimePart)
  else if IsBeforeTargetYear then
    AddDateCandidate(Candidates, Year + 1, Month, Day, TimePart);
end;

procedure TDateTimeGenerator.AddTimeShrinks(const Candidates: IList<TValue>; const DateTime: TDateTime);
begin
  var Hour, Minute, Second, Millisecond: Word;
  DecodeTime(DateTime, Hour, Minute, Second, Millisecond);
  const DatePart: TDateTime = Int(DateTime);

  const IsMidnight = ((Hour = 0) and (Minute = 0) and (Second = 0) and (Millisecond = 0));
  if not IsMidnight then
    AddCandidate(Candidates, DatePart);

  const HasMilliseconds = (Millisecond > 0);
  if HasMilliseconds then
    AddCandidate(Candidates, DatePart + EncodeTime(Hour, Minute, Second, 0));

  const HasSeconds = (Second > 0);
  if HasSeconds then
    AddCandidate(Candidates, DatePart + EncodeTime(Hour, Minute, 0, 0));

  const HasMinutes = (Minute > 0);
  if HasMinutes then
    AddCandidate(Candidates, DatePart + EncodeTime(Hour, 0, 0, 0));
end;

function TDateTimeGenerator.ShrinkTarget: TDate;
begin
  const PreferredDate: TDate = EncodeDate(PreferredYear, 1, 1);
  Result := EnsureRange(PreferredDate, FMinDate, FMaxDate);
end;

procedure TDateTimeGenerator.AddDateCandidate(const Candidates: IList<TValue>; const Year: Word; const Month: Word; const Day: Word;
                                              const TimePart: TDateTime);
begin
  const IsExistingDate = IsValidDate(Year, Month, Day);
  if IsExistingDate then
    AddCandidate(Candidates, EncodeDate(Year, Month, Day) + TimePart);
end;

procedure TDateTimeGenerator.AddCandidate(const Candidates: IList<TValue>; const Candidate: TDateTime);
begin
  const CandidateDate = Trunc(Candidate);
  const IsInRange = ((CandidateDate >= FMinDate) and (CandidateDate <= FMaxDate));
  if IsInRange then
    Candidates.Add(TValue.From<TDateTime>(Candidate));
end;

{ TTimeGenerator }

function TTimeGenerator.GenerateValue: TValue;
var
  Hour, Min, Sec, MSec: Word;
begin
  Hour := Random(24);
  Min := Random(60);
  Sec := Random(60);
  MSec := Random(1000);
  Result := TValue.From<TTime>(EncodeTime(Hour, Min, Sec, MSec));
end;

function TTimeGenerator.Shrink(const Value: TValue): IList<TValue>;
var
  Time: TDateTime;
  Hour, Min, Sec, MSec: Word;
  Candidates: IList<TValue>;
begin
  Candidates := TCollections.CreateList<TValue>;
  Time := Value.AsExtended;

  DecodeTime(Time, Hour, Min, Sec, MSec);

  // Shrink towards midnight (00:00:00.000)
  if (Hour <> 0) or (Min <> 0) or (Sec <> 0) or (MSec <> 0) then
    Candidates.Add(TValue.From<TTime>(EncodeTime(0, 0, 0, 0)));

  // Shrink milliseconds
  if MSec > 0 then
    Candidates.Add(TValue.From<TTime>(EncodeTime(Hour, Min, Sec, 0)));

  // Shrink seconds
  if Sec > 0 then
    Candidates.Add(TValue.From<TTime>(EncodeTime(Hour, Min, 0, 0)));

  // Shrink minutes
  if Min > 0 then
    Candidates.Add(TValue.From<TTime>(EncodeTime(Hour, 0, 0, 0)));

  Result := Candidates;
end;

end.
