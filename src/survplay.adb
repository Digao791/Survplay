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

   if Survival.Hunger (Game) >= 30 and then Survival.Food (Game) > 0 then
      Survival.Step (Game, Survival.Eat);
   else
      Survival.Step (Game, Survival.Wait);
   end if;
   end loop;

end Survplay;
