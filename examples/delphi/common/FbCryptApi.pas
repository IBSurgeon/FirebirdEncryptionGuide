unit FbCryptApi;

{ Wrapper of the fbcrypt library from the client package of the encryption plugin.

  fbcrypt sends the key with the protected key exchange. The server does not need
  UnsafeClient = true.

  Delphi 10.4 or later, Windows (Win32 and Win64).
  The bitness of the program, fbcrypt.dll and fbclient.dll must be the same. }

interface

{$IFNDEF MSWINDOWS}
  {$MESSAGE FATAL 'This unit is for Windows only'}
{$ENDIF}

uses
  Winapi.Windows, System.SysUtils;

type
  EFbCrypt = class(Exception);

  // extern "C" int fbcrypt_init(const char* clientPathName);
  TFbCryptInitFunc = function(clientPathName: PAnsiChar): Integer; stdcall;
  // extern "C" int fbcrypt_key(const char* name, const unsigned char* data, unsigned dl);
  TFbCryptKeyFunc = function(name: PAnsiChar; data: PByte; dl: Cardinal): Integer; stdcall;
  // extern "C" int fbcrypt_callback(void* provider);
  TFbCryptCallbackFunc = function(provider: Pointer): Integer; stdcall;

  TFbCrypt = class
  private
    FHandle: HMODULE;
    FInit: TFbCryptInitFunc;
    FKey: TFbCryptKeyFunc;
    FCallback: TFbCryptCallbackFunc;
    function GetProc(const AName: string): Pointer;
    procedure CheckCallback(ACode: Integer);
  public
    { AClientDir: folder with fbcrypt.dll, fbclient.dll and libcrypto-*.dll
      (Client\32bit or Client\64bit of the plugin package).
      FireDAC must load fbclient.dll from the same folder:
      set TFDPhysFBDriverLink.VendorLib := FbClientLibrary(AClientDir). }
    constructor Create(const AClientDir: string);
    destructor Destroy; override;
    { Adds a key to the key list of fbcrypt. The list is global for the process. }
    procedure AddKey(const AName: string; const AKey: TBytes);
    { Removes all keys from the key list. }
    procedure ClearKeys;
    { For components on the ISC API (FireDAC, IBX, ZeosLib).
      Call it in the thread that opens the connection, before the connection opens. }
    procedure RegisterForThread;
    { For code on the object-oriented API (Firebird.pas): pass the pointer to IProvider. }
    procedure RegisterForProvider(AProvider: Pointer);
  end;

{ Full path of fbclient.dll in the client folder. }
function FbClientLibrary(const AClientDir: string): string;

implementation

function FbClientLibrary(const AClientDir: string): string;
begin
  Result := IncludeTrailingPathDelimiter(AClientDir) + 'fbclient.dll';
end;

{ TFbCrypt }

function TFbCrypt.GetProc(const AName: string): Pointer;
begin
  Result := GetProcAddress(FHandle, PChar(AName));
  if Result = nil then
    raise EFbCrypt.CreateFmt('Function %s is not found in the fbcrypt library', [AName]);
end;

constructor TFbCrypt.Create(const AClientDir: string);
var
  Dir, LibraryName, ClientName: string;
  Code: Integer;
  Search: TSearchRec;
begin
  inherited Create;
  Dir := IncludeTrailingPathDelimiter(AClientDir);

  // fbcrypt loads libcrypto by name. Load it by the full path first:
  // Windows then finds the loaded module.
  if FindFirst(Dir + 'libcrypto-*.dll', faAnyFile, Search) = 0 then
  begin
    try
      repeat
        LoadLibrary(PChar(Dir + Search.Name));
      until FindNext(Search) <> 0;
    finally
      FindClose(Search);
    end;
  end;

  LibraryName := Dir + 'fbcrypt.dll';
  FHandle := LoadLibrary(PChar(LibraryName));
  if FHandle = 0 then
    raise EFbCrypt.CreateFmt('Cannot load %s (error %d). Check the path and the bitness.',
      [LibraryName, GetLastError]);
  FInit := TFbCryptInitFunc(GetProc('fbcrypt_init'));
  FKey := TFbCryptKeyFunc(GetProc('fbcrypt_key'));
  FCallback := TFbCryptCallbackFunc(GetProc('fbcrypt_callback'));

  ClientName := FbClientLibrary(AClientDir);
  Code := FInit(PAnsiChar(AnsiString(ClientName)));
  if Code < 0 then
    raise EFbCrypt.CreateFmt('fbcrypt_init = %d: cannot load %s. Check the path and the bitness. ' +
      'Another reason: fbcrypt_init was called before with another path.', [Code, ClientName]);
end;

destructor TFbCrypt.Destroy;
begin
  // The library stays loaded: fbclient keeps the pointer to the callback of fbcrypt.
  inherited Destroy;
end;

procedure TFbCrypt.AddKey(const AName: string; const AKey: TBytes);
var
  Code: Integer;
begin
  if Length(AKey) = 0 then
    raise EFbCrypt.Create('The key is empty');
  Code := FKey(PAnsiChar(AnsiString(AName)), @AKey[0], Length(AKey));
  if Code < 0 then
    raise EFbCrypt.CreateFmt('fbcrypt_key = %d', [Code]);
end;

procedure TFbCrypt.ClearKeys;
begin
  FInit(nil);
end;

procedure TFbCrypt.CheckCallback(ACode: Integer);
var
  Reason: string;
begin
  if ACode >= 0 then
    Exit;
  case ACode of
    -1: Reason := 'cannot register the keys';
    -5: Reason := 'the loaded fbclient is older than 3.0';
    -10: Reason := 'fbcrypt_init was not called';
  else
    Reason := 'unknown error';
  end;
  raise EFbCrypt.CreateFmt('fbcrypt_callback = %d: %s', [ACode, Reason]);
end;

procedure TFbCrypt.RegisterForThread;
begin
  CheckCallback(FCallback(nil));
end;

procedure TFbCrypt.RegisterForProvider(AProvider: Pointer);
begin
  CheckCallback(FCallback(AProvider));
end;

end.
