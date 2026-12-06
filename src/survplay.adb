with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line;
with Player;
with Survival;
with Experiments;

procedure Survplay is
   Game : Survival.Game_State;
   Manual_Mode: constant Boolean := 
      Ada.Command_Line.Argument_Count = 1
      and then Ada.Command_Line.Argument (1) = "--manual";
   use type Survival.Run_Status;
begin

   Put_Line("Welcome to the Survival Game!");
   if Ada.Command_Line.Argument_Count = 1
   and then Ada.Command_Line.Argument (1) = "--random"
   then
      declare
         Episodes : constant Positive := 1_000;
         Summary  : constant Experiments.Results :=
         Experiments.Evaluate_Random (Episodes => Episodes, Seed => 42);
         Mean_End_Day : constant Float :=
         Float (Summary.Total_End_Day) / Float (Episodes);
      begin
         Put_Line ("Episodes:" & Positive'Image (Episodes));
         Put_Line ("Wins:" & Natural'Image (Summary.Wins));
         Put_Line ("Mean ending day:" & Float'Image (Mean_End_Day));
         Put_Line ("Mean episode reward:" & 
            Float'Image (Float (Summary.Total_Reward) / Float (Episodes)));
      end;

      return;
   end if;
   loop

   Put_Line
        ("Day" & Positive'Image (Survival.Day (Game))
         & " | Hunger" & Natural'Image (Survival.Hunger (Game))
         & " | " & Survival.Run_Status'Image (Survival.Status (Game)));

   exit when Survival.Status(Game) /= Survival.Running;

   if Manual_Mode then
      Survival.Step (Game, Player.Read_Action);
   else
      Survival.Step (Game, Player.Chose_Action(Game));
   end if;

   end loop;

end Survplay;
