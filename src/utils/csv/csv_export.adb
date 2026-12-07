with Ada.Characters.Handling;
with Ada.Directories;
with Ada.Float_Text_IO;
with Ada.Strings.Fixed;
with Game_Config;

package body Csv_Export is 

   Exported : Boolean := False;

   use type Experiments.Experiment_Mode;

   --  CSV cells: '.' decimal, no padding, no scientific notation.
   function Cell (Value : Integer) return String is
      (Ada.Strings.Fixed.Trim (Integer'Image (Value), Ada.Strings.Both));

   function Cell (Value : Float) return String is
      Buffer : String (1 .. 16);
   begin
      Ada.Float_Text_IO.Put (Buffer, Value, Aft => 4, Exp => 0);
      return Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
   end Cell;

   procedure Write_Header is
      begin
         Put (Csv, "episode,epsilon,outcome,end_day,reward,steps");
         for Choice in Survival.Action loop
            Put (Csv, ',' & Ada.Characters.Handling.To_Lower
                              (Survival.Action'Image (Choice)));
         end loop;
         Put_Line (Csv, ",random_steps,new_states,td_avg,td_end");
      end Write_Header;

      procedure Write_Episode (Report : Experiments.Episode_Report) is
      begin
         Put (Csv, Cell (Report.Episode) & ',' & Cell (Report.Epsilon) & ','
                   & Survival.Run_Status'Image (Report.Outcome) & ','
                   & Cell (Report.End_Day) & ',' & Cell (Report.Reward) & ','
                   & Cell (Report.Steps));
         for Choice in Survival.Action loop
            Put (Csv, ',' & Cell (Report.Actions (Choice)));
         end loop;
         Put (Csv, ',' & Cell (Report.Random_Steps));
         if Experiment = Experiments.Training then
            Put (Csv, ',' & Cell (Report.New_States)
                      & ',' & Cell (Report.Avg_Abs_TD)
                      & ',' & Cell (Report.End_Abs_TD));
         else
            Put (Csv, ",,,");   --  nothing is learned in the random baseline
         end if;
         New_Line (Csv);
      end Write_Episode;

   procedure Write_File (File_Name : String; Experiment : Experiments.Experiment_Mode) 
   is
   begin
      begin
         Ada.Directories.Create_Path (Game_Config.Results_Directory);
         Create (Csv, Out_File, File_Name);
         Write_Header;
      exception
         when Name_Error | Use_Error =>
            Put_Line (Standard_Error, "Warning: could not create " & File_Name);
      end;
   end Write_File;


end Csv_Export;