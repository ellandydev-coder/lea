with Interfaces.C;

package Win32_Types is

   type Long is new Interfaces.C.long;

   function To_Native_Path (Path : String) return String is (Path);
   function To_Native_Path (Path : Wide_String) return Wide_String is (Path);

end Win32_Types;
