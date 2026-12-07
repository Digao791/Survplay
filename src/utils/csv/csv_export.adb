with Ada.Characters.Handling;
with Ada.Directories;
with Ada.Float_Text_IO;
with Ada.Strings.Fixed;
with Game_Config;

package body Csv_Export is 

   Exported : Boolean := False;

   --  CSV cells: '.' decimal, no padding, no scientific notation.
   function Cell (Value : Integer) return String is
      (Ada.Strings.Fixed.Trim (Integer'Image (Value), Ada.Strings.Both));

   function Cell (Value : Float) return String is
      Buffer : String (1 .. 16);
   begin
      Ada.Float_Text_IO.Put (Buffer, Value, Aft => 4, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
   end Cell;

   procedure Write_Episode
         (Episode : Positive; Epsilon : Float;
          Outcome : Survival.Run_Status; End_Day : Positive;
          Reward : Integer) is
   begin
         Put_Line
            (Csv, Cell (Episode) & ',' & Cell (Epsilon) & ','
             & Survival.Run_Status'Image (Outcome) & ','
             & Cell (End_Day) & ',' & Cell (Reward));

   end Write_Episode;

   procedure Write_File (File_Name : String) is
   begin
      begin
         Ada.Directories.Create_Path (Game_Config.Results_Directory);
         Create (Csv, Out_File, File_Name);
         Put_Line (Csv, "episode,epsilon,outcome,end_day,reward");
      exception
         when Name_Error | Use_Error =>
            Put_Line (Standard_Error, "Warning: could not create " & File_Name);
      end;
   end Write_File;


end Csv_Export;