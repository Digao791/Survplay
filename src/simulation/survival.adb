package body Survival is
   Hunger_Per_Day : constant Natural := 10;
   Hunger_Relief : constant Natural := 30;
   Fatal_Hunger : constant Natural := 100;
   Survival_Goal : constant Positive := 30;

   procedure Step (State : in out Game_State; Choice : Action) is
   begin
      if State.Current_Status /= Running then
         return;
      end if;

      case Choice is
         when Wait =>
            null;

         when Eat =>
            if State.Food_Stock > 0 then
               State.Food_Stock := State.Food_Stock - 1;
               State.Hunger_Level :=
               Natural'Max (0, State.Hunger_Level - Hunger_Relief);
            end if;
      end case;

      State.Hunger_Level := State.Hunger_Level + Hunger_Per_Day;

      if State.Hunger_Level >= Fatal_Hunger then
         State.Current_Status := Dead;
      elsif State.Current_Day = Survival_Goal then
         State.Current_Status := Goal_Reached;
      else
         State.Current_Day := State.Current_Day + 1;
      end if;
   end Step;

   function Day (State : Game_State) return Positive is (State.Current_Day);
   function Hunger (State : Game_State) return Natural is (State.Hunger_Level);
   function Status (State : Game_State) return Run_Status is (State.Current_Status);
   function Food (State : Game_State) return Natural is (State.Food_Stock);
end Survival;