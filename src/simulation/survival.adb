package body Survival is
   Hunger_Per_Day : constant Natural := 10;
   Fatal_Hunger_Level : constant Natural := 100;
   Survival_Goal : constant Positive := 30;

   procedure Advance_Day(State : in out Game_State) is
   begin
      if State.Current_Status /= Running then
         return;
      end if;

      State.Hunger_Level := State.Hunger_Level + Hunger_Per_Day;

      if State.Hunger_Level >= Fatal_Hunger_Level then
         State.Current_Status := Dead;
      elsif State.Current_Day >= Survival_Goal then
         State.Current_Status := Goal_Reached;
      else
         State.Current_Day := State.Current_Day + 1;
      end if;

   end Advance_Day;

   function Day (State : Game_State) return Positive is (State.Current_Day);
   function Hunger (State : Game_State) return Natural is (State.Hunger_Level);
   function Status (State : Game_State) return Run_Status is (State.Current_Status);

end Survival;