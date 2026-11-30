with LEA_Resource_GUI;

package body LEA_GWin.I18N is

  --  Constantes de caracteres de control y diacríticos
  HTab    : constant GCharacter := GCharacter'Val (9);
  CR      : constant GCharacter := GCharacter'Val (13);
  LF      : constant GCharacter := GCharacter'Val (10);
  A_Acute : constant GCharacter := GCharacter'Val (16#E1#);
  I_Acute : constant GCharacter := GCharacter'Val (16#ED#);
  O_Acute : constant GCharacter := GCharacter'Val (16#F3#);
  N_Tilde : constant GCharacter := GCharacter'Val (16#F1#);

  type Menu_Titles_Array is array (1 .. 8) of GString (1 .. 12);

  Spanish_Titles : constant array (1 .. 8) of GString_Unbounded :=
    (1 => G2GU ("&Archivo"),
     2 => G2GU ("&Editar"),
     3 => G2GU ("&Navegar"),
     4 => G2GU ("A&cciones"),
     5 => G2GU ("&Ver"),
     6 => G2GU ("&Opciones"),
     7 => G2GU ("&Ventana"),
     8 => G2GU ("&Ayuda"));

  English_Titles : constant array (1 .. 8) of GString_Unbounded :=
    (1 => G2GU ("&File"),
     2 => G2GU ("&Edit"),
     3 => G2GU ("&Navigate"),
     4 => G2GU ("&Actions"),
     5 => G2GU ("&View"),
     6 => G2GU ("&Options"),
     7 => G2GU ("&Window"),
     8 => G2GU ("&Help"));

  function Main_Menu_Title
    (Position : Positive;
     Lang     : UI_Language_Type) return GString
  is
  begin
    if Position in 1 .. 8 then
      case Lang is
        when Spanish => return GU2G (Spanish_Titles (Position));
        when English => return GU2G (English_Titles (Position));
      end case;
    end if;
    return "";
  end Main_Menu_Title;

  function Recent_Files_Title
    (Lang : UI_Language_Type) return GString
  is
  begin
    case Lang is
      when Spanish => return "Abrir &recientes";
      when English => return "Open &recent";
    end case;
  end Recent_Files_Title;

  function Project_Tree_Empty_Text
    (Lang : UI_Language_Type) return GString
  is
  begin
    case Lang is
      when Spanish =>
        return "Ninguna carpeta abierta" & CR & LF & "Presiona Ctrl+O";
      when English =>
        return "No folder open" & CR & LF & "Press Ctrl+O";
    end case;
  end Project_Tree_Empty_Text;

  function Command_Text
    (ID   : Integer;
     Lang : UI_Language_Type) return GString
  is
    use LEA_Resource_GUI;
  begin
    case Lang is
      when Spanish =>
        case ID is
          --  Archivo
          when IDM_New_File                => return "&Nuevo" & HTab & "Ctrl+N";
          when IDM_Open_File               => return "&Abrir..." & HTab & "Ctrl+O";
          when IDM_Open_Containing_Folder  => return "Abrir &carpeta contenedora";
          when IDM_Save_File               => return "&Guardar" & HTab & "Ctrl+S";
          when IDM_Save_As                 => return "Guardar &como..." & HTab & "F12";
          when IDM_Save_All                => return "Guardar &todo modificado";
          when IDM_Close                   => return "&Cerrar" & HTab & "Ctrl+W / Ctrl+F4";
          when IDM_Open_Project            => return "Abrir &Proyecto";
          when IDM_QUIT                    => return "&Salir" & HTab & "Alt+F4";

          --  Editar
          when IDM_Undo                    => return "&Deshacer" & HTab & "Ctrl+Z";
          when IDM_Redo                    => return "&Rehacer" & HTab & "Ctrl+Y";
          when IDM_Cut                     => return "Cor&tar al portapapeles" & HTab & "Ctrl+X";
          when IDM_Copy                    => return "&Copiar al portapapeles" & HTab & "Ctrl+C";
          when IDM_Copy_Messages           => return "Copiar me&nsajes al portapapeles";
          when IDM_Paste                   => return "&Pegar desde el portapapeles" & HTab & "Ctrl+V";
          when IDM_Duplicate               => return "&Duplicar l" & I_Acute & "nea o selecci" & O_Acute & "n" & HTab & "Ctrl+D";
          when IDM_Select_all              => return "Seleccionar &todo" & HTab & "Ctrl+A";
          when IDM_Indent                  => return "&Indentar selecci" & O_Acute & "n" & HTab & "Tab";
          when IDM_Unindent                => return "&Desindentar selecci" & O_Acute & "n" & HTab & "Shift+Tab";
          when IDM_Comment                 => return "Co&mentar selecci" & O_Acute & "n" & HTab & "F7";
          when IDM_Uncomment               => return "Descomen&tar selecci" & O_Acute & "n" & HTab & "Shift+F7";

          --  Navegar
          when IDM_Find                    => return "&Buscar y Reemplazar..." & HTab & "Ctrl+F";
          when IDM_Find_Next               => return "Buscar &siguiente" & HTab & "F3";
          when IDM_Find_Previous           => return "Buscar &anterior" & HTab & "Shift+F3";
          when IDM_Go_to_line              => return "&Ir a la l" & I_Acute & "nea..." & HTab & "Ctrl+G";
          when IDM_Next_bookmark           => return "Marcador si&guiente" & HTab & "F2";
          when IDM_Previous_bookmark       => return "Marcador a&nterior" & HTab & "Shift+F2";
          when IDM_Toggle_bookmark         => return "&Alternar marcador" & HTab & "Ctrl+F2";

          --  Acciones
          when IDM_Compile_single          => return "&Compilar este archivo" & HTab & "Shift+F4";
          when IDM_Build                   => return "&Construir aplicaci" & O_Acute & "n" & HTab & "F4";
          when IDM_Build_and_run           => return "Construir y &Ejecutar" & HTab & "F9";
          when IDM_Ada_Sample              => return "Ejemplo de &c" & O_Acute & "digo";

          --  Ver
          when IDM_Show_special_symbols    => return "Mostrar s" & I_Acute & "mbolos especiales";
          when IDM_Show_indentation_lines  => return "Mostrar l" & I_Acute & "neas de sangr" & I_Acute & "a";
          when IDM_Notepad_view            => return "Vista de &bloc de notas";
          when IDM_Studio_view             => return "Vista de &estudio";
          when IDM_HAC_Mode                => return "Modo sin proyecto / &HAC";
          when IDM_GNAT_Mode               => return "Modo &GNAT";
          when IDM_Alire_Mode              => return "Modo &Alire";

          --  Opciones
          when IDM_General_options         => return "Opciones &generales";
          when IDM_HAC_options             => return "Opciones de &HAC";

          --  Ventana
          when IDM_WINDOW_CASCADE          => return "&Cascada";
          when IDM_WINDOW_TILE_HORIZONTAL  => return "Mosaico &horizontal";
          when IDM_WINDOW_TILE_VERTICAL    => return "Mosaico &vertical";
          when IDM_WINDOW_CLOSE_ALL        => return "&Cerrar todo";

          --  Ayuda
          when IDM_Quick_Help              => return "&Ayuda r" & A_Acute & "pida" & HTab & "F1";
          when IDM_Web                     => return "P" & A_Acute & "gina &Web de LEA";
          when IDM_ABOUT                   => return "&Acerca de LEA";

          when others => return "";
        end case;

      when English =>
        case ID is
          --  File
          when IDM_New_File                => return "&New" & HTab & "Ctrl+N";
          when IDM_Open_File               => return "&Open..." & HTab & "Ctrl+O";
          when IDM_Open_Containing_Folder  => return "Open containing &folder";
          when IDM_Save_File               => return "&Save" & HTab & "Ctrl+S";
          when IDM_Save_As                 => return "Save &as..." & HTab & "F12";
          when IDM_Save_All                => return "Sav&e all modified";
          when IDM_Close                   => return "&Close" & HTab & "Ctrl+W / Ctrl+F4";
          when IDM_Open_Project            => return "Open &Project";
          when IDM_QUIT                    => return "&Quit" & HTab & "Alt+F4";

          --  Edit
          when IDM_Undo                    => return "&Undo" & HTab & "Ctrl+Z";
          when IDM_Redo                    => return "&Redo" & HTab & "Ctrl+Y";
          when IDM_Cut                     => return "Cu&t to clipboard" & HTab & "Ctrl+X";
          when IDM_Copy                    => return "&Copy to clipboard" & HTab & "Ctrl+C";
          when IDM_Copy_Messages           => return "Copy me&ssages to clipboard";
          when IDM_Paste                   => return "&Paste from clipboard" & HTab & "Ctrl+V";
          when IDM_Duplicate               => return "&Duplicate line or selection" & HTab & "Ctrl+D";
          when IDM_Select_all              => return "Select &all" & HTab & "Ctrl+A";
          when IDM_Indent                  => return "&Indent selection" & HTab & "Tab";
          when IDM_Unindent                => return "&Unindent selection" & HTab & "Shift+Tab";
          when IDM_Comment                 => return "Co&mment selection" & HTab & "F7";
          when IDM_Uncomment               => return "U&ncomment selection" & HTab & "Shift+F7";

          --  Navigate
          when IDM_Find                    => return "Find && Replace..." & HTab & "Ctrl+F";
          when IDM_Find_Next               => return "Find next" & HTab & "F3";
          when IDM_Find_Previous           => return "Find previous" & HTab & "Shift+F3";
          when IDM_Go_to_line              => return "&Go to line..." & HTab & "Ctrl+G";
          when IDM_Next_bookmark           => return "Next bookmark" & HTab & "F2";
          when IDM_Previous_bookmark       => return "Previous bookmark" & HTab & "Shift+F2";
          when IDM_Toggle_bookmark         => return "Toggle bookmark" & HTab & "Ctrl+F2";

          --  Actions
          when IDM_Compile_single          => return "&Compile this file" & HTab & "Shift+F4";
          when IDM_Build                   => return "&Build application" & HTab & "F4";
          when IDM_Build_and_run           => return "Build and &Run" & HTab & "F9";
          when IDM_Ada_Sample              => return "Code sam&ple";

          --  View
          when IDM_Show_special_symbols    => return "Show special symbols";
          when IDM_Show_indentation_lines  => return "Show indentation lines";
          when IDM_Notepad_view            => return "&Notepad view";
          when IDM_Studio_view             => return "&Studio view";
          when IDM_HAC_Mode                => return "&HAC / projectless mode";
          when IDM_GNAT_Mode               => return "&GNAT mode";
          when IDM_Alire_Mode              => return "&Alire mode";

          --  Options
          when IDM_General_options         => return "&General options";
          when IDM_HAC_options             => return "&HAC options";

          --  Window
          when IDM_WINDOW_CASCADE          => return "&Cascade";
          when IDM_WINDOW_TILE_HORIZONTAL  => return "Tile &Horizontal";
          when IDM_WINDOW_TILE_VERTICAL    => return "Tile &Vertical";
          when IDM_WINDOW_CLOSE_ALL        => return "&Close All";

          --  Help
          when IDM_Quick_Help              => return "&Quick help" & HTab & "F1";
          when IDM_Web                     => return "LEA &Web page (contact, support)";
          when IDM_ABOUT                   => return "&About LEA";

          when others => return "";
        end case;
    end case;
  end Command_Text;

end LEA_GWin.I18N;