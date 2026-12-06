with Ada.Text_IO; use Ada.Text_IO;
with Survival;

procedure Survplay is
   Game : Survival.Game_State;
   use type Survival.Run_Status;
begin

   Put_Line("Welcome to the Survival Game!");
   loop

   Put_Line
        ("Day" & Positive'Image (Survival.Day (Game))
         & " | Hunger" & Natural'Image (Survival.Hunger (Game))
         & " | " & Survival.Run_Status'Image (Survival.Status (Game)));

   exit when Survival.Status(Game) /= Survival.Running;

   Survival.Advance_Day(Game);
   end loop;

end Survplay;
