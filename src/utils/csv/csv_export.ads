with Survival;
with Ada.Text_IO; use Ada.Text_IO;

package Csv_Export is

   Csv : File_Type;

   procedure Write_Episode
      (Episode : Positive; Epsilon : Float;
          Outcome : Survival.Run_Status; End_Day : Positive;
          Reward : Integer);
   
   procedure Write_File (File_Name : String);
   
end Csv_Export;