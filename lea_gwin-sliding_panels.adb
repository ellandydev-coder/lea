with LEA_GWin.MDI_Main,
     LEA_Common.Color_Themes;

with GWindows.Base,
     GWindows.Colors,
     GWindows.Types;

with Interfaces.C;
with System;
with Ada.Unchecked_Conversion;

package body LEA_GWin.Sliding_Panels is

  use Interfaces.C;

  TV_FIRST                 : constant := 16#1100#;
  TVM_SETBKCOLOR           : constant := TV_FIRST + 29;
  TVM_SETTEXTCOLOR         : constant := TV_FIRST + 30;
  TVM_SETLINECOLOR         : constant := TV_FIRST + 40;
  TVM_SETEXTENDEDSTYLE     : constant := TV_FIRST + 44;

  TVS_EX_DOUBLEBUFFER      : constant := 16#0004#;
  TVS_EX_FADEINOUTEXPANDOS : constant := 16#0040#;

  function SendMessage
    (hWnd   : GWindows.Types.Handle;
     Msg    : unsigned;
     wParam : unsigned;
     lParam : unsigned) return long;
  pragma Import (StdCall, SendMessage, "SendMessageW");

  function LoadLibrary (lpLibFileName : access constant GWindows.GChar_C) return System.Address;
  pragma Import (StdCall, LoadLibrary, "LoadLibraryW");

  function GetProcAddress (hModule : System.Address; lpProcName : access constant char) return System.Address;
  pragma Import (StdCall, GetProcAddress, "GetProcAddress");

  type SetWindowTheme_Access is access procedure
    (hWnd          : GWindows.Types.Handle;
     pszSubAppName : access constant GWindows.GChar_C;
     pszSubIdList  : access constant GWindows.GChar_C);
  pragma Convention (StdCall, SetWindowTheme_Access);

  function To_SetWindowTheme is new Ada.Unchecked_Conversion
    (Source => System.Address,
     Target => SetWindowTheme_Access);

  function Color_To_COLORREF is new Ada.Unchecked_Conversion
    (Source => GWindows.Colors.Color_Type,
     Target => unsigned);

  Theme_Name : aliased constant GWindows.GString_C :=
    ('E', 'x', 'p', 'l', 'o', 'r', 'e', 'r', GWindows.GChar_C'Val (0));

  Uxtheme_Dll : aliased constant GWindows.GString_C :=
    ('u', 'x', 't', 'h', 'e', 'm', 'e', '.', 'd', 'l', 'l', GWindows.GChar_C'Val (0));

  Proc_Name : aliased constant char_array := To_C ("SetWindowTheme");

  procedure Modernize_Tree (Tree_Hwnd : GWindows.Types.Handle) is
    use type GWindows.Types.Handle;
    use type System.Address;
    h_Mod    : System.Address;
    p_Func   : System.Address;
    Theme_Fn : SetWindowTheme_Access;
    dummy    : long;
    pragma Unreferenced (dummy);
  begin
    if Tree_Hwnd /= GWindows.Types.Null_Handle then
      h_Mod := LoadLibrary (Uxtheme_Dll (Uxtheme_Dll'First)'Access);
      if h_Mod /= System.Null_Address then
        p_Func := GetProcAddress (h_Mod, Proc_Name (Proc_Name'First)'Access);
        if p_Func /= System.Null_Address then
          Theme_Fn := To_SetWindowTheme (p_Func);
          Theme_Fn (Tree_Hwnd, Theme_Name (Theme_Name'First)'Access, null);
        end if;
      end if;

      dummy := SendMessage
        (Tree_Hwnd,
         TVM_SETEXTENDEDSTYLE,
         TVS_EX_DOUBLEBUFFER or TVS_EX_FADEINOUTEXPANDOS,
         TVS_EX_DOUBLEBUFFER or TVS_EX_FADEINOUTEXPANDOS);
    end if;
  end Modernize_Tree;

  overriding procedure On_Bar_Moved (Splitter : in out LEA_splitter) is
  begin
    LEA_GWin.MDI_Main.MDI_Main_Type (Splitter.MDI_Main.all).Memorize_Splitters;
    GWindows.GControls.GSize_Bars.GSize_Bar_Type (Splitter).On_Bar_Moved;
  end On_Bar_Moved;

  ---------------------
  --  Project Panel  --
  ---------------------

  overriding procedure On_Create (Window : in out Project_Panel_Type) is
    use GWindows.Base;
    Tree_Hwnd : GWindows.Types.Handle;
  begin
    Window.Dock (At_Left);
    Window.Splitter.Create (Window, At_Right, Width => 5);
    Window.Project_Tree.Create (Window, 1, 1, 20, 20, Lines_At_Root => False);
    Window.Project_Tree.Dock (Fill);

    --  NB: the handle is only valid once the control has been created
    Tree_Hwnd :=
      GWindows.Base.Handle (GWindows.Base.Base_Window_Type'Class (Window.Project_Tree));
    Modernize_Tree (Tree_Hwnd);
    Window.Apply_Options;

    Window.Splitter.Set_Dashes (Dash_Height        => 30,
                                Dash_Width         => 1,
                                Spacing_Height     => 0,
                                Spacing_Width      => 1,
                                Number_Of_Dashes_V => 1,
                                Number_Of_Dashes_H => 2);
  end On_Create;

  procedure Apply_Options (Window : in out Project_Panel_Type) is
    use LEA_Common.Color_Themes;
    use type GWindows.Types.Handle;

    Tree_Hwnd : constant GWindows.Types.Handle :=
      GWindows.Base.Handle (GWindows.Base.Base_Window_Type'Class (Window.Project_Tree));
    Bg_Ref    : constant unsigned :=
      Color_To_COLORREF (Color_Convert (Theme_Color (status_bar_background)));
    Fg_Ref    : constant unsigned :=
      Color_To_COLORREF (Color_Convert (Theme_Color (status_bar_foreground)));
    dummy     : long;
    pragma Unreferenced (dummy);
  begin
    Window.Splitter.Background_Color (Color_Convert (Theme_Color (splitter_background)));
    Window.Splitter.Dashes_Color (Color_Convert (Theme_Color (splitter_dashes)));

    if Tree_Hwnd /= GWindows.Types.Null_Handle then
      dummy := SendMessage (Tree_Hwnd, TVM_SETBKCOLOR, 0, Bg_Ref);
      dummy := SendMessage (Tree_Hwnd, TVM_SETTEXTCOLOR, 0, Fg_Ref);
      dummy := SendMessage (Tree_Hwnd, TVM_SETLINECOLOR, 0, Fg_Ref);
      Window.Project_Tree.Redraw;
    end if;
  end Apply_Options;

  ---------------------
  --  Message Panel  --
  ---------------------

  overriding procedure On_Create (Window : in out Message_Panel_Type) is
    use GWindows.Base, GWindows.Common_Controls;
  begin
    Window.Dock (At_Bottom);
    Window.Splitter.Create (Window, At_Top, Height => 5);
    Window.Message_List.Create (Window, 1, 1, 20, 20, View => Report_View);

    Window.Apply_Options;
    Window.Splitter.Set_Dashes (Dash_Height        => 1,
                                Dash_Width         => 40,
                                Spacing_Height     => 1,
                                Spacing_Width      => 0,
                                Number_Of_Dashes_V => 2,
                                Number_Of_Dashes_H => 1);
  end On_Create;

  procedure Apply_Options (Window : in out Message_Panel_Type) is
    use LEA_Common.Color_Themes;
  begin
    Window.Splitter.Background_Color (Color_Convert (Theme_Color (splitter_background)));
    Window.Splitter.Dashes_Color (Color_Convert (Theme_Color (splitter_dashes)));
    Window.Message_List.Apply_Options;
    Window.Redraw;
  end Apply_Options;

  ------------------------
  --  Subprogram Panel  --
  ------------------------

  --  Nothing to be done yet

end LEA_GWin.Sliding_Panels;