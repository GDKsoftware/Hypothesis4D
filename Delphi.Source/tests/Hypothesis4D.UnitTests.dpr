program Hypothesis4D.UnitTests;

{$IFNDEF TESTINSIGHT}
{$APPTYPE CONSOLE}
{$ENDIF}
{$STRONGLINKTYPES ON}
uses
  System.SysUtils,
  {$IFDEF TESTINSIGHT}
  TestInsight.DUnitX,
  {$ELSE}
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  {$ENDIF }
  DUnitX.TestFramework,
  Hypothesis.Core.Tests in '..\src\Hypothesis.Core.Tests.pas',
  Hypothesis.Generators.Factory in '..\src\Hypothesis.Generators.Factory.pas',
  Hypothesis.Core in '..\src\Hypothesis.Core.pas',
  Hypothesis.Attributes in '..\src\Hypothesis.Attributes.pas',
  Hypothesis.Exceptions in '..\src\Hypothesis.Exceptions.pas',
  Hypothesis.Runner in '..\src\Hypothesis.Runner.pas',
  Hypothesis.Generators.Integers in '..\src\Hypothesis.Generators.Integers.pas',
  Hypothesis.Generators.Strings in '..\src\Hypothesis.Generators.Strings.pas',
  Hypothesis.Generators.Interfaces in '..\src\Hypothesis.Generators.Interfaces.pas',
  Hypothesis.Examples.Tests in '..\examples\Hypothesis.Examples.Tests.pas',
  Hypothesis.Examples in '..\examples\Hypothesis.Examples.pas',
  Hypothesis.Generators.Booleans.Tests in '..\src\Hypothesis.Generators.Booleans.Tests.pas',
  Hypothesis.Generators.Booleans in '..\src\Hypothesis.Generators.Booleans.pas',
  Hypothesis.Generators.DateTimes in '..\src\Hypothesis.Generators.DateTimes.pas',
  Hypothesis.Generators.Floats in '..\src\Hypothesis.Generators.Floats.pas',
  Hypothesis.Generators.DateTimes.Tests in '..\src\Hypothesis.Generators.DateTimes.Tests.pas',
  Hypothesis.Generators.Floats.Tests in '..\src\Hypothesis.Generators.Floats.Tests.pas',
  Hypothesis.Generators.Collections in '..\src\Hypothesis.Generators.Collections.pas',
  Hypothesis.Generators.Strings.Tests in '..\src\Hypothesis.Generators.Strings.Tests.pas',
  Hypothesis.Generators.Collections.Tests in '..\src\Hypothesis.Generators.Collections.Tests.pas',
  Hypothesis.Generators.Regex in '..\src\Hypothesis.Generators.Regex.pas',
  Hypothesis.Generators.Regex.Nodes in '..\src\Hypothesis.Generators.Regex.Nodes.pas',
  Hypothesis.Generators.Regex.Parser in '..\src\Hypothesis.Generators.Regex.Parser.pas',
  Hypothesis.Generators.Integers.Tests in '..\src\Hypothesis.Generators.Integers.Tests.pas',
  Hypothesis.Generators.Factory.Tests in '..\src\Hypothesis.Generators.Factory.Tests.pas';

{ keep comment here to protect the following conditional from being removed by the IDE when adding a unit }
{$IFNDEF TESTINSIGHT}
var
  runner: ITestRunner;
  results: IRunResults;
  logger: ITestLogger;
  nunitLogger : ITestLogger;
{$ENDIF}
begin
{$IFDEF TESTINSIGHT}
  TestInsight.DUnitX.RunRegisteredTests;
{$ELSE}
  try
    //Check command line options, will exit if invalid
    TDUnitX.CheckCommandLine;
    //Create the test runner
    runner := TDUnitX.CreateRunner;
    //Tell the runner to use RTTI to find Fixtures
    runner.UseRTTI := True;
    //When true, Assertions must be made during tests;
    runner.FailsOnNoAsserts := False;

    //tell the runner how we will log things
    //Log to the console window if desired
    if TDUnitX.Options.ConsoleMode <> TDunitXConsoleMode.Off then
    begin
      logger := TDUnitXConsoleLogger.Create(TDUnitX.Options.ConsoleMode = TDunitXConsoleMode.Quiet);
      runner.AddLogger(logger);
    end;
    //Generate an NUnit compatible XML File
    nunitLogger := TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    runner.AddLogger(nunitLogger);

    //Run tests
    results := runner.Execute;
    if not results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

    {$IFNDEF CI}
    //We don't want this happening when running under CI.
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
    {$ENDIF}
  except
    on E: Exception do
      System.Writeln(E.ClassName, ': ', E.Message);
  end;
{$ENDIF}
end.
