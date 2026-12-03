program ConsoleFireDAC;

{ Scenarios S1, S2 and S3: connect to an encrypted database with FireDAC (TFDConnection).

  Key transfer method A: FireDAC works on the ISC API of fbclient, and fbcrypt registers
  the key callback for the current thread. The key exchange is protected.
  The server does not need UnsafeClient = true.

  Standard output is the same on each run (see expected-output.txt).
  Full error texts go to standard error. }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  FireDAC.Stan.Intf,
  FireDAC.Stan.Option,
  FireDAC.Stan.Error,
  FireDAC.Stan.Def,
  FireDAC.Stan.Async,
  FireDAC.Phys.Intf,
  FireDAC.Phys,
  FireDAC.Phys.FB,
  FireDAC.Phys.FBDef,
  FireDAC.DApt,
  FireDAC.Comp.Client,
  FireDAC.ConsoleUI.Wait,
  FbCryptApi in '..\common\FbCryptApi.pas',
  ExampleCommon in '..\common\ExampleCommon.pas';

var
  FbCrypt: TFbCrypt;

function QueryNote(const AAlias: string): string;
var
  Connection: TFDConnection;
begin
  Connection := TFDConnection.Create(nil);
  try
    Connection.DriverName := 'FB';
    Connection.LoginPrompt := False;
    Connection.Params.Values['Database'] := ServerDsn(AAlias);
    Connection.Params.Values['User_Name'] := Env('FBCRYPT_USER');
    Connection.Params.Values['Password'] := Env('FBCRYPT_PASSWORD');
    Connection.Params.Values['CharacterSet'] := 'UTF8';

    // The callback must be registered in the thread that opens the connection.
    FbCrypt.RegisterForThread;
    Connection.Open;

    Result := Connection.ExecSQLScalar('select note from demo where id = 1');
    Connection.Close;
  finally
    Connection.Free;
  end;
end;

procedure ExpectError(const ATitle, AAlias: string);
begin
  try
    QueryNote(AAlias);
    WriteLn(ATitle, ': NO ERROR - this is wrong');
  except
    on E: Exception do
    begin
      WriteLn(ATitle, ': error, as expected');
      WriteLn(ErrOutput, '--- ', ATitle);
      WriteLn(ErrOutput, E.ClassName, ': ', E.Message);
      WriteLn(ErrOutput);
    end;
  end;
end;

var
  DriverLink: TFDPhysFBDriverLink;
  ClientDir: string;
begin
  try
    ClientDir := Env('FBCRYPT_CLIENT');

    // FireDAC and fbcrypt must use the same fbclient.dll.
    // Set VendorLib before the first connection.
    DriverLink := TFDPhysFBDriverLink.Create(nil);
    DriverLink.VendorLib := FbClientLibrary(ClientDir);

    FbCrypt := TFbCrypt.Create(ClientDir);
    try
      // S1: one key
      FbCrypt.AddKey('Red', ReadKey('Red'));
      WriteLn('S1 connect with key Red: ', QueryNote('crypt_red'));

      // S3: two keys in the list, two databases
      FbCrypt.AddKey('Green', ReadKey('Green'));
      WriteLn('S3 two keys, database crypt_red: ', QueryNote('crypt_red'));
      WriteLn('S3 two keys, database crypt_green: ', QueryNote('crypt_green'));

      // S2: errors. ClearKeys removes all keys from the list.
      FbCrypt.ClearKeys;
      ExpectError('S2 no key', 'crypt_red');
      FbCrypt.AddKey('Red', ReadKey('Green'));
      ExpectError('S2 wrong key value', 'crypt_red');
      FbCrypt.ClearKeys;
      FbCrypt.AddKey('Blue', ReadKey('Red'));
      ExpectError('S2 wrong key name', 'crypt_red');

      // Back to the right key
      FbCrypt.ClearKeys;
      FbCrypt.AddKey('Red', ReadKey('Red'));
      WriteLn('S1 connect again with key Red: ', QueryNote('crypt_red'));
    finally
      FbCrypt.Free;
      DriverLink.Free;
    end;
  except
    on E: Exception do
    begin
      WriteLn(ErrOutput, 'ERROR: ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
