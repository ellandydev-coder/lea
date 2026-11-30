with GWindows.Common_Controls;
with GWindows;

package LEA_GWin.Project_Tree is

  --  Indices alineados con folders.bmp
  Icon_Folder_Closed : constant := 0;
  Icon_Folder_Open   : constant := 1;
  Icon_File_Generic  : constant := 2;
  Icon_Ada_Spec      : constant := 3;  --  .ads
  Icon_Ada_Body      : constant := 4;  --  .adb
  Icon_Ada_Project   : constant := 5;  --  .gpr / alire.toml

  --  Muestra el estado vacio cuando no hay carpeta abierta
  procedure Show_Empty_State
    (Tree : in out GWindows.Common_Controls.Tree_View_Control_Type);

  --  Actualiza el texto (idioma) y la posición (redimensionado) del estado
  --  vacío, sin tocar el contenido del árbol
  procedure Refresh_Empty_State
    (Tree : in out GWindows.Common_Controls.Tree_View_Control_Type);

  --  Escanea y puebla el explorador con una ruta especifica
  procedure Populate_Explorer
    (Tree      : in out GWindows.Common_Controls.Tree_View_Control_Type;
     Root_Path : in     GWindows.GString);

end LEA_GWin.Project_Tree;