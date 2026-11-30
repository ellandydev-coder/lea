with Ada.Directories;
with Ada.Wide_Characters.Handling;
with GWindows.Base;
with GWindows.Common_Controls;
with GWindows.Types;
with Interfaces.C;
with Win32_Types;
with System;
with Ada.Unchecked_Conversion;
with LEA_Common.User_options;
with LEA_GWin.I18N;

package body LEA_GWin.Project_Tree is

  package Dirs renames Ada.Directories;
  package W_Ops renames Ada.Wide_Characters.Handling;
  use Interfaces.C;
  use type GWindows.Types.Handle;
  use type System.Address;

  TV_FIRST            : constant unsigned := 16#1100#;
  TVM_INSERTITEMW     : constant unsigned := TV_FIRST + 50;
  TVM_DELETEALLITEMS  : constant unsigned := TV_FIRST + 1;
  TVM_EXPAND          : constant unsigned := TV_FIRST + 2;
  TVM_SETBKCOLOR      : constant unsigned := TV_FIRST + 29;
  TVM_SETTEXTCOLOR    : constant unsigned := TV_FIRST + 30;
  TVM_SELECTITEM      : constant unsigned := TV_FIRST + 11;

  TVE_EXPAND          : constant unsigned := 16#0002#;

  TVIF_TEXT           : constant unsigned := 16#0001#;
  TVIF_IMAGE          : constant unsigned := 16#0002#;
  TVIF_SELECTEDIMAGE  : constant unsigned := 16#0020#;

  TREE_MASK : constant unsigned := TVIF_TEXT or TVIF_IMAGE or TVIF_SELECTEDIMAGE;

  WM_SETFONT         : constant unsigned := 16#0030#;
  WM_CTLCOLORSTATIC  : constant unsigned := 16#0138#;
  WM_SIZE            : constant unsigned := 16#0005#;
  GWLP_WNDPROC       : constant int      := -4;

  function To_Handle is new Ada.Unchecked_Conversion
    (Source => ptrdiff_t,
     Target => GWindows.Types.Handle);

  --  NB: the WParam of a message must be converted to a handle without any
  --  range check: on 64-bit Windows the GDI handles (HDC) may have the most
  --  significant bit set, and converting them to a signed type (like
  --  ptrdiff_t) raises a range check failure (Constraint_Error).
  function Wparam_To_Handle is new Ada.Unchecked_Conversion
    (Source => GWindows.Types.Wparam,
     Target => GWindows.Types.Handle);

  function Handle_To_Lresult is new Ada.Unchecked_Conversion
    (Source => GWindows.Types.Handle,
     Target => GWindows.Types.Lresult);

  TVI_ROOT : constant GWindows.Types.Handle := To_Handle (-65536);
  TVI_LAST : constant GWindows.Types.Handle := To_Handle (-65534);

  type TVITEMW is record
    mask           : unsigned;
    hItem          : GWindows.Types.Handle;
    state          : unsigned;
    stateMask      : unsigned;
    pszText        : access constant GWindows.GChar_C;
    cchTextMax     : int;
    iImage         : int;
    iSelectedImage : int;
    cChildren      : int;
    lParam         : GWindows.Types.Lparam;
  end record;
  pragma Convention (C, TVITEMW);

  type TVINSERTSTRUCTW is record
    hParent      : GWindows.Types.Handle;
    hInsertAfter : GWindows.Types.Handle;
    item         : TVITEMW;
  end record;
  pragma Convention (C, TVINSERTSTRUCTW);

  type RECT is record
    Left   : Interfaces.C.long;
    Top    : Interfaces.C.long;
    Right  : Interfaces.C.long;
    Bottom : Interfaces.C.long;
  end record;
  pragma Convention (C, RECT);

  function SendMessage_Insert
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : unsigned;
     lParam : access constant TVINSERTSTRUCTW) return GWindows.Types.Handle;
  pragma Import (StdCall, SendMessage_Insert, "SendMessageW");

  function SendMessage_Simple
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : unsigned;
     lParam : GWindows.Types.Handle) return long;
  pragma Import (StdCall, SendMessage_Simple, "SendMessageW");

  function SendMessage_Color
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : unsigned;
     lParam : unsigned) return long;
  pragma Import (StdCall, SendMessage_Color, "SendMessageW");

  procedure SendMessage_Font
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : GWindows.Types.Handle;
     lParam : Interfaces.C.long);
  pragma Import (StdCall, SendMessage_Font, "SendMessageW");

  function CreateWindowExW
    (dwExStyle    : Interfaces.C.unsigned;
     lpClassName  : access constant GWindows.GChar_C;
     lpWindowName : access constant GWindows.GChar_C;
     dwStyle      : Interfaces.C.unsigned;
     X            : Interfaces.C.int;
     Y            : Interfaces.C.int;
     nWidth       : Interfaces.C.int;
     nHeight      : Interfaces.C.int;
     hWndParent   : GWindows.Types.Handle;
     hMenu        : GWindows.Types.Handle;
     hInstance    : GWindows.Types.Handle;
     lpParam      : System.Address) return GWindows.Types.Handle;
  pragma Import (StdCall, CreateWindowExW, "CreateWindowExW");

  procedure ShowWindow_API
    (hWnd     : GWindows.Types.Handle;
     nCmdShow : Interfaces.C.int);
  pragma Import (StdCall, ShowWindow_API, "ShowWindow");

  procedure MoveWindow_API
    (hWnd     : GWindows.Types.Handle;
     X        : Interfaces.C.int;
     Y        : Interfaces.C.int;
     nWidth   : Interfaces.C.int;
     nHeight  : Interfaces.C.int;
     bRepaint : Interfaces.C.int);
  pragma Import (StdCall, MoveWindow_API, "MoveWindow");

  function GetClientRect_API
    (hWnd   : GWindows.Types.Handle;
     lpRect : access RECT) return Interfaces.C.int;
  pragma Import (StdCall, GetClientRect_API, "GetClientRect");

  function CreateSolidBrush_API (crColor : unsigned) return GWindows.Types.Handle;
  pragma Import (StdCall, CreateSolidBrush_API, "CreateSolidBrush");

  function SetBkColor_API (hDC : GWindows.Types.Handle; crColor : unsigned) return unsigned;
  pragma Import (StdCall, SetBkColor_API, "SetBkColor");

  function SetTextColor_API (hDC : GWindows.Types.Handle; crColor : unsigned) return unsigned;
  pragma Import (StdCall, SetTextColor_API, "SetTextColor");

  function CreateFontW
    (cHeight         : int;
     cWidth          : int;
     cEscapement     : int;
     cOrientation    : int;
     cWeight         : int;
     bItalic         : unsigned;
     bUnderline      : unsigned;
     bStrikeOut      : unsigned;
     iCharSet        : unsigned;
     iOutPrecision   : unsigned;
     iClipPrecision  : unsigned;
     iQuality        : unsigned;
     iPitchAndFamily : unsigned;
     pszFaceName     : access constant GWindows.GChar_C) return GWindows.Types.Handle;
  pragma Import (StdCall, CreateFontW, "CreateFontW");

  function SetWindowLongPtrW
    (hWnd      : GWindows.Types.Handle;
     nIndex    : int;
     dwNewLong : System.Address) return System.Address;
  pragma Import (StdCall, SetWindowLongPtrW, "SetWindowLongPtrW");

  function CallWindowProcW
    (lpPrevWndFunc : System.Address;
     hWnd          : GWindows.Types.Handle;
     Msg           : unsigned;
     wParam        : GWindows.Types.Wparam;
     lParam        : GWindows.Types.Lparam) return GWindows.Types.Lresult;
  pragma Import (StdCall, CallWindowProcW, "CallWindowProcW");

  function SetWindowTextW
    (hWnd   : GWindows.Types.Handle;
     lpText : access constant GWindows.GChar_C) return Interfaces.C.long;
  pragma Import (StdCall, SetWindowTextW, "SetWindowTextW");

  function IsWindowVisible_API
    (hWnd : GWindows.Types.Handle) return Interfaces.C.int;
  pragma Import (StdCall, IsWindowVisible_API, "IsWindowVisible");

  Overlay_Label : GWindows.Types.Handle := GWindows.Types.Null_Handle;
  Dark_Brush    : GWindows.Types.Handle := GWindows.Types.Null_Handle;
  Modern_Font   : GWindows.Types.Handle := GWindows.Types.Null_Handle;
  Old_Tree_Proc : System.Address        := System.Null_Address;

  --  Texto a mostrar cuando no hay ninguna carpeta abierta, en el idioma
  --  elegido por el usuario
  function Empty_Text return GWindows.GString is
  begin
    return LEA_GWin.I18N.Project_Tree_Empty_Text
      (LEA_Common.User_options.options.ui_language);
  end Empty_Text;

  --  Copia una GString a un buffer C terminado en 0
  procedure Copy_To_C
    (Text   : GWindows.GString;
     Target : access GWindows.GString_C)
  is
    Idx : Interfaces.C.size_t := 0;
  begin
    for I in Text'Range loop
      Target (Idx) :=
        GWindows.GChar_C'Val (GWindows.GCharacter'Pos (Text (I)));
      Idx := Idx + 1;
    end loop;
    Target (Idx) := GWindows.GChar_C'Val (0);
  end Copy_To_C;

  --  Recalcula la posición del rótulo para centrarlo en el árbol
  procedure Position_Overlay (Tree_Hwnd : GWindows.Types.Handle) is
    Rect_Client : aliased RECT;
    Ok          : int;
    pragma Unreferenced (Ok);
    W, H, Lb_W, Lb_H, Pos_X, Pos_Y : int;
  begin
    if Overlay_Label = GWindows.Types.Null_Handle then
      return;
    end if;

    Ok := GetClientRect_API (Tree_Hwnd, Rect_Client'Unchecked_Access);
    W := int (Rect_Client.Right - Rect_Client.Left);
    H := int (Rect_Client.Bottom - Rect_Client.Top);

    if W <= 0 then
      W := 220;
    end if;
    if H <= 0 then
      H := 400;
    end if;

    Lb_W  := int'Min (W - 10, 220);
    if Lb_W < 40 then
      Lb_W := W;
    end if;
    Lb_H  := 48;
    Pos_X := (W - Lb_W) / 2;
    Pos_Y := (H - Lb_H) / 2;
    if Pos_X < 0 then
      Pos_X := 0;
    end if;
    if Pos_Y < 0 then
      Pos_Y := 0;
    end if;

    MoveWindow_API (Overlay_Label, Pos_X, Pos_Y, Lb_W, Lb_H, 1);
  end Position_Overlay;

  function Tree_Subclass_Proc
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : GWindows.Types.Wparam;
     lParam : GWindows.Types.Lparam) return GWindows.Types.Lresult;
  pragma Convention (StdCall, Tree_Subclass_Proc);

  function Tree_Subclass_Proc
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : GWindows.Types.Wparam;
     lParam : GWindows.Types.Lparam) return GWindows.Types.Lresult
  is
    Color_Bg   : constant unsigned := 16#00181818#;
    Color_Text : constant unsigned := 16#008A8A8A#;
    Hdc        : GWindows.Types.Handle;
    dummy      : unsigned;
    Result     : GWindows.Types.Lresult;
    pragma Unreferenced (dummy);
  begin
    if Msg = WM_CTLCOLORSTATIC then
      Hdc := Wparam_To_Handle (wParam);
      dummy := SetBkColor_API (Hdc, Color_Bg);
      dummy := SetTextColor_API (Hdc, Color_Text);
      return Handle_To_Lresult (Dark_Brush);
    end if;

    Result := CallWindowProcW (Old_Tree_Proc, hWnd, Msg, wParam, lParam);

    --  El rótulo del estado vacío es un control hijo: hay que recolocarlo
    --  cada vez que cambia el tamaño del árbol
    if Msg = WM_SIZE then
      Position_Overlay (hWnd);
    end if;

    return Result;
  end Tree_Subclass_Proc;

  function G2S (G : GWindows.GString) return String is
    S : String (1 .. G'Length);
  begin
    for I in G'Range loop
      if GWindows.GCharacter'Pos (G (I)) < 128 then
        S (I - G'First + 1) := Character'Val (GWindows.GCharacter'Pos (G (I)));
      else
        S (I - G'First + 1) := '?';
      end if;
    end loop;
    return S;
  end G2S;

  function S2G (S : String) return GWindows.GString is
    G : GWindows.GString (1 .. S'Length);
  begin
    for I in S'Range loop
      G (I - S'First + 1) := GWindows.GCharacter'Val (Character'Pos (S (I)));
    end loop;
    return G;
  end S2G;

  procedure Apply_Dark_Palette (Tree_Hwnd : GWindows.Types.Handle) is
    dummy : long;
    pragma Unreferenced (dummy);
    Color_Bg   : constant unsigned := 16#00181818#;
    Color_Text : constant unsigned := 16#00CCCCCC#;
  begin
    dummy := SendMessage_Color (Tree_Hwnd, TVM_SETBKCOLOR, 0, Color_Bg);
    dummy := SendMessage_Color (Tree_Hwnd, TVM_SETTEXTCOLOR, 0, Color_Text);
  end Apply_Dark_Palette;

  function Get_File_Icon (File_Name : GWindows.GString) return int is
    S_Name : constant String := G2S (File_Name);
    Ext    : constant String := Dirs.Extension (S_Name);
    G_Ext  : constant GWindows.GString := W_Ops.To_Lower (S2G (Ext));
    G_Base : constant GWindows.GString := W_Ops.To_Lower (S2G (Dirs.Simple_Name (S_Name)));
  begin
    if G_Base = "alire.toml" or G_Ext = "gpr" then
      return Icon_Ada_Project;
    elsif G_Ext = "ads" then
      return Icon_Ada_Spec;
    elsif G_Ext = "adb" then
      return Icon_Ada_Body;
    else
      return Icon_File_Generic;
    end if;
  end Get_File_Icon;

  function Insert_Tree_Node
    (Tree_Hwnd : GWindows.Types.Handle;
     Parent    : GWindows.Types.Handle;
     Text      : GWindows.GString;
     Image     : int;
     Sel_Image : int;
     Has_Icon  : Boolean := True) return GWindows.Types.Handle
  is
    Len         : constant size_t := size_t (Text'Length);
    C_Text      : aliased GWindows.GString_C (0 .. Len);
    Insert_Info : aliased TVINSERTSTRUCTW;
    Idx         : size_t := 0;
  begin
    for I in Text'Range loop
      C_Text (Idx) := GWindows.GChar_C'Val (GWindows.GCharacter'Pos (Text (I)));
      Idx := Idx + 1;
    end loop;
    C_Text (Len) := GWindows.GChar_C'Val (0);

    Insert_Info.hParent      := Parent;
    Insert_Info.hInsertAfter := TVI_LAST;

    if Has_Icon then
      Insert_Info.item.mask           := TREE_MASK;
      Insert_Info.item.iImage         := Image;
      Insert_Info.item.iSelectedImage := Sel_Image;
    else
      Insert_Info.item.mask           := TVIF_TEXT;
      Insert_Info.item.iImage         := -1;
      Insert_Info.item.iSelectedImage := -1;
    end if;

    Insert_Info.item.pszText        := C_Text (0)'Unrestricted_Access;
    Insert_Info.item.cChildren      := 0;
    Insert_Info.item.state          := 0;
    Insert_Info.item.stateMask      := 0;
    Insert_Info.item.cchTextMax     := 0;
    Insert_Info.item.lParam         := 0;
    Insert_Info.item.hItem          := GWindows.Types.Null_Handle;

    return SendMessage_Insert (Tree_Hwnd, TVM_INSERTITEMW, 0, Insert_Info'Unrestricted_Access);
  end Insert_Tree_Node;

  procedure Show_Empty_State
    (Tree : in out GWindows.Common_Controls.Tree_View_Control_Type)
  is
    Tree_Hwnd : constant GWindows.Types.Handle :=
      GWindows.Base.Handle (GWindows.Base.Base_Window_Type'Class (Tree));
    dummy     : long;
    pragma Unreferenced (dummy);

    WS_CHILD   : constant unsigned := 16#40000000#;
    WS_VISIBLE : constant unsigned := 16#10000000#;
    SS_CENTER  : constant unsigned := 16#00000001#;

    Font_Segoe : aliased constant GWindows.GString_C :=
      (GWindows.GChar_C'Val (Character'Pos ('S')),
       GWindows.GChar_C'Val (Character'Pos ('e')),
       GWindows.GChar_C'Val (Character'Pos ('g')),
       GWindows.GChar_C'Val (Character'Pos ('o')),
       GWindows.GChar_C'Val (Character'Pos ('e')),
       GWindows.GChar_C'Val (Character'Pos (' ')),
       GWindows.GChar_C'Val (Character'Pos ('U')),
       GWindows.GChar_C'Val (Character'Pos ('I')),
       GWindows.GChar_C'Val (0));

    Class_Static : aliased constant GWindows.GString_C :=
      (GWindows.GChar_C'Val (Character'Pos ('S')),
       GWindows.GChar_C'Val (Character'Pos ('T')),
       GWindows.GChar_C'Val (Character'Pos ('A')),
       GWindows.GChar_C'Val (Character'Pos ('T')),
       GWindows.GChar_C'Val (Character'Pos ('I')),
       GWindows.GChar_C'Val (Character'Pos ('C')),
       GWindows.GChar_C'Val (0));

    Empty_Text_G : constant GWindows.GString := Empty_Text;
    C_Text       : aliased GWindows.GString_C (0 .. Empty_Text_G'Length);
  begin
    Apply_Dark_Palette (Tree_Hwnd);
    dummy := SendMessage_Simple (Tree_Hwnd, TVM_DELETEALLITEMS, 0, GWindows.Types.Null_Handle);

    if Dark_Brush = GWindows.Types.Null_Handle then
      Dark_Brush := CreateSolidBrush_API (16#00181818#);
    end if;

    if Modern_Font = GWindows.Types.Null_Handle then
      Modern_Font := CreateFontW
        (-13, 0, 0, 0, 400, 0, 0, 0, 1, 0, 0, 5, 0, Font_Segoe (0)'Unrestricted_Access);
    end if;

    if Old_Tree_Proc = System.Null_Address then
      Old_Tree_Proc := SetWindowLongPtrW
        (Tree_Hwnd,
         GWLP_WNDPROC,
         Tree_Subclass_Proc'Address);
    end if;

    Copy_To_C (Empty_Text_G, C_Text'Unrestricted_Access);

    if Overlay_Label = GWindows.Types.Null_Handle then
      Overlay_Label := CreateWindowExW
        (dwExStyle    => 0,
         lpClassName  => Class_Static (0)'Unrestricted_Access,
         lpWindowName => C_Text (0)'Unrestricted_Access,
         dwStyle      => WS_CHILD or WS_VISIBLE or SS_CENTER,
         X            => 0,
         Y            => 0,
         nWidth       => 220,
         nHeight      => 48,
         hWndParent   => Tree_Hwnd,
         hMenu        => GWindows.Types.Null_Handle,
         hInstance    => GWindows.Types.Null_Handle,
         lpParam      => System.Null_Address);

      if Modern_Font /= GWindows.Types.Null_Handle then
        SendMessage_Font (Overlay_Label, WM_SETFONT, Modern_Font, 1);
      end if;
    else
      dummy := SetWindowTextW (Overlay_Label, C_Text (0)'Unrestricted_Access);
      ShowWindow_API (Overlay_Label, 1);
    end if;

    Position_Overlay (Tree_Hwnd);
  end Show_Empty_State;

  procedure Refresh_Empty_State
    (Tree : in out GWindows.Common_Controls.Tree_View_Control_Type)
  is
    Tree_Hwnd   : constant GWindows.Types.Handle :=
      GWindows.Base.Handle (GWindows.Base.Base_Window_Type'Class (Tree));
    Empty_Text_G : constant GWindows.GString := Empty_Text;
    C_Text       : aliased GWindows.GString_C (0 .. Empty_Text_G'Length);
    dummy        : Interfaces.C.long;
    pragma Unreferenced (dummy);
  begin
    --  Nada que hacer si no hay rótulo (nunca se mostró el estado vacío)
    if Overlay_Label = GWindows.Types.Null_Handle then
      return;
    end if;

    --  Si hay un proyecto cargado, el árbol tiene contenido: no tocar
    if IsWindowVisible_API (Overlay_Label) = 0 then
      return;
    end if;

    Copy_To_C (Empty_Text_G, C_Text'Unrestricted_Access);
    dummy := SetWindowTextW (Overlay_Label, C_Text (0)'Unrestricted_Access);
    Position_Overlay (Tree_Hwnd);
  end Refresh_Empty_State;

  procedure Add_Directory_Nodes
    (Tree_Hwnd : GWindows.Types.Handle;
     Parent    : GWindows.Types.Handle;
     Dir_Path  : String)
  is
    Search : Dirs.Search_Type;
    Item   : Dirs.Directory_Entry_Type;
  begin
    Dirs.Start_Search (Search, Dir_Path, "*", (Dirs.Directory => True, others => False));
    while Dirs.More_Entries (Search) loop
      Dirs.Get_Next_Entry (Search, Item);
      declare
        Simple   : constant String := Dirs.Simple_Name (Item);
        G_Simple : constant GWindows.GString := S2G (Simple);
      begin
        if Simple /= "." and Simple /= ".." and Simple /= ".git" and Simple /= "alire" and Simple /= "obj" then
          declare
            New_Node : constant GWindows.Types.Handle :=
              Insert_Tree_Node
                (Tree_Hwnd,
                 Parent,
                 G_Simple,
                 Icon_Folder_Closed,
                 Icon_Folder_Open,
                 Has_Icon => True);
          begin
            Add_Directory_Nodes (Tree_Hwnd, New_Node, Dirs.Full_Name (Item));
          end;
        end if;
      end;
    end loop;
    Dirs.End_Search (Search);

    Dirs.Start_Search (Search, Dir_Path, "*", (Dirs.Ordinary_File => True, others => False));
    while Dirs.More_Entries (Search) loop
      Dirs.Get_Next_Entry (Search, Item);
      declare
        Simple        : constant String := Dirs.Simple_Name (Item);
        G_Simple      : constant GWindows.GString := S2G (Simple);
        Icon_Idx      : constant int := Get_File_Icon (G_Simple);
        New_File_Node : GWindows.Types.Handle;
        pragma Unreferenced (New_File_Node);
      begin
        New_File_Node :=
          Insert_Tree_Node
            (Tree_Hwnd,
             Parent,
             G_Simple,
             Icon_Idx,
             Icon_Idx,
             Has_Icon => True);
      end;
    end loop;
    Dirs.End_Search (Search);
  exception
    when others =>
      null;
  end Add_Directory_Nodes;

  procedure Populate_Explorer
    (Tree      : in out GWindows.Common_Controls.Tree_View_Control_Type;
     Root_Path : in     GWindows.GString)
  is
    Tree_Hwnd   : constant GWindows.Types.Handle :=
      GWindows.Base.Handle (GWindows.Base.Base_Window_Type'Class (Tree));
    Native_Root : constant String := Win32_Types.To_Native_Path (G2S (Root_Path));
    Root_Simple : constant GWindows.GString := S2G (Dirs.Simple_Name (Native_Root));
    Root_Node   : GWindows.Types.Handle;
    dummy       : long;
    pragma Unreferenced (dummy);
  begin
    --  If the folder has disappeared, show the empty state instead of
    --  leaving an unexplained empty tree
    if not Dirs.Exists (Native_Root) then
      Show_Empty_State (Tree);
      return;
    end if;

    if Overlay_Label /= GWindows.Types.Null_Handle then
      ShowWindow_API (Overlay_Label, 0);
    end if;

    Apply_Dark_Palette (Tree_Hwnd);
    dummy := SendMessage_Simple (Tree_Hwnd, TVM_DELETEALLITEMS, 0, GWindows.Types.Null_Handle);

    Root_Node := Insert_Tree_Node
      (Tree_Hwnd,
       TVI_ROOT,
       Root_Simple,
       Icon_Folder_Closed,
       Icon_Folder_Open,
       Has_Icon => True);

    Add_Directory_Nodes (Tree_Hwnd, Root_Node, Native_Root);
    dummy := SendMessage_Simple (Tree_Hwnd, TVM_EXPAND, TVE_EXPAND, Root_Node);
  end Populate_Explorer;

end LEA_GWin.Project_Tree;