with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with Metrics_Display;
with Player;
with Survival;
with Experiments;
with Grid;
with Training_Metrics;

procedure Survplay is
   use type Survival.Run_Status;
   use type Experiments.Experiment_Mode;
   Mode  : constant String := 
      (if Ada.Command_Line.Argument_Count = 1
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
      Episodes : constant Positive := 1_000;

      Metrics : Training_Metrics.Monitor;

      Summary  : Experiments.Results;
   begin

      New_Line;
      Put_Line ("Run in Mode : [ " & Experiment'Image & " ]");
      New_Line;

      Metrics_Display.Display_Interval_Header;
      Summary := Experiments.Run 
      (Episodes => Episodes, Seed => 42, 
               Mode => Experiment, Metrics => Metrics,
                On_Progress => Metrics_Display.Display_Interval'Access);
      
      New_Line;
      Metrics_Display.Display_Metrics (Metrics);

      if Experiment in Experiments.Training then
         New_Line;
         Metrics_Display.Display_Evaluation_Metrics (Metrics);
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
   else
      Put_Line (Standard_Error, "Usage: survplay [--manual | --random | --train]");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;

end Survplay;
