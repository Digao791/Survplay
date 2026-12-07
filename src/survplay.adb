with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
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

      procedure Show_Progress
      (Completed : Positive; Snapshot : Experiments.Results)
      is
         Win_Rate : constant Float :=
         100.0 * Float (Snapshot.Wins) / Float (Completed);
      begin
         Put_Line
         ("Episode" & Positive'Image (Completed)
            & " | Wins" & Natural'Image (Snapshot.Wins)
            & " | Win rate" & Float'Image (Win_Rate) & "%");
      end Show_Progress;

      Metrics : Training_Metrics.Monitor;

      Summary  : constant Experiments.Results :=
         Experiments.Run 
            (Episodes => Episodes, Seed => 42,
             Mode => Experiment, 
             Metrics => Metrics,
             On_Progress => Show_Progress'Access);

      Mean_End_Day   : constant Float := 
         Float (Summary.Total_End_Day) / Float (Episodes);
      Mean_Reward    : constant Float :=
         Float (Summary.Total_Reward) / Float (Episodes);
   begin

      New_Line;
      Put_Line ("Metrics");
      Put_Line ("Episodes:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Episodes (Metrics)));
      Put_Line ("Wins:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Wins (Metrics))
                & " | Deaths:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Deaths (Metrics)));
      Put_Line ("Win rate:" & Float'Image (Training_Metrics.Win_Rate (Metrics)) & "%");
      Put_Line ("Average end day:"
                & Float'Image (Training_Metrics.Average_End_Day (Metrics)));
      Put_Line ("Average reward:"
                & Float'Image (Training_Metrics.Average_Reward (Metrics)));
      Put_Line ("Best reward:"
                & Integer'Image (Training_Metrics.Best_Reward (Metrics)));



      if Experiment in Experiments.Training then
         New_Line;
         Put_Line ("Greedy evaluation");
         Put_Line
         ("Outcome: " & Survival.Run_Status'Image (Summary.Evaluation.Outcome));
         Put_Line ("Ending day:" & Positive'Image (Summary.Evaluation.End_Day));
         Put_Line ("Reward:" & Integer'Image (Summary.Evaluation.Reward));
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
