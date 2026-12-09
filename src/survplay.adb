with Ada.Characters;
with Ada.Characters.Handling;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with Ada.Strings.Fixed;
with Metrics_Display;
with Player;
with Survival;
with Experiments;
with Grid;
with Training_Metrics;
with Game_Config;
with Csv_Export;
with Watch_Mode;

procedure Survplay is
   use type Survival.Run_Status;
   use type Experiments.Experiment_Mode;

   Export_Csv : constant Boolean :=
      (if Ada.Command_Line.Argument_Count = 2 and
         then Ada.Command_Line.Argument (2) = "--csv" then True else False);

   Mode  : constant String := 
      (if Ada.Command_Line.Argument_Count = 1 or else Export_Csv
         then Ada.Command_Line.Argument (1) else "");
   
   procedure Play (Manual_Mode : Boolean) is
      Game : Survival.Game_State;
   begin
      Put_Line("Welcome to the Survival Game!");
      loop
         Put_Line
           ("Day" & Positive'Image (Survival.Day (Game))
            & " | Hunger" & Natural'Image (Survival.Hunger (Game))
            & " | Food" & Natural'Image (Survival.Food (Game))
            & " | " & Survival.Run_Status'Image (Survival.Status (Game)));

         exit when Survival.Status (Game) /= Survival.Running;
         declare
            Location : constant Grid.Position := Survival.Player_Position (Game);
         begin
            Put_Line
            ("Position:"
               & Grid.Row_Index'Image (Location.Row)
               & ","
               & Grid.Column_Index'Image (Location.Column));
         end;
         if Manual_Mode then
            Survival.Step (Game, Player.Read_Action);
         else
            Survival.Step (Game, Player.Chose_Action (Game));
         end if;
      end loop;
   end Play;

   procedure Print_Experiment (Experiment : Experiments.Experiment_Mode) is
      Episodes : constant Positive := Game_Config.Training_Episodes;
      Metrics : Training_Metrics.Monitor;
      Summary  : Experiments.Results;
      Csv_Name : constant String :=
         Game_Config.Results_Directory & "/"
         & Ada.Characters.Handling.To_Lower (Experiment'Image)
         & "_seed" & Ada.Strings.Fixed.Trim 
         (Game_Config.Seed'Image, Ada.Strings.Left) & ".csv";
      Exported : Boolean := False;
   begin

      New_Line;
      Put_Line ("Run in Mode : [ " & Experiment'Image & " ]");
      New_Line;
      Put_Line (Export_Csv'Image);
      Put_Line (Ada.Command_Line.Argument_Count'Image);

      if Export_Csv then
         Csv_Export.Experiment := Experiment;
         CSV_Export.Write_File (File_Name => Csv_Name);
      end if;

      Metrics_Display.Display_Interval_Header;
      Summary := Experiments.Run
      (Episodes => Episodes, Seed => Game_Config.Seed, 
               Mode => Experiment, Metrics => Metrics,
               On_Episode => (if Is_Open (CSV_Export.Csv) then CSV_Export.Write_Episode'Access else null),
                On_Progress => Metrics_Display.Display_Interval'Access);
      
      if Is_Open (CSV_Export.Csv) then
         Close (CSV_Export.Csv);
         Exported := True;
      end if;

      New_Line;
      Metrics_Display.Display_Metrics (Metrics);

      if Exported then
         New_Line;
         Put_Line ("Episodes CSV: " & Csv_Name);
      end if;

   end Print_Experiment;

begin
   if Ada.Command_Line.Argument_Count = 0 then
      Play (Manual_Mode => False);
   elsif Mode = "--manual" then
      Play (Manual_Mode => True);
   elsif Mode = "--random" then
      Print_Experiment (Experiments.Random_Baseline);
   elsif Mode = "--train" then
      Print_Experiment (Experiments.Training);
   elsif Mode = "--watch" then
      Watch_Mode.Run;
   else
      Put_Line (Standard_Error, "Usage: survplay [--manual | --random | --train [--csv] | --watch]");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;

end Survplay;
