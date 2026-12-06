package Survival is
   type Run_Status is (Running, Dead, Goal_Reached);
   type Game_State is private;
   procedure Advance_Day(State : in out Game_State);
   function Day (State : Game_State) return Positive;
   function Hunger (State : Game_State) return Natural;
   function Status (State : Game_State) return Run_Status;

   private
      type Game_State is record
         Current_Day  : Positive := 1;
         Hunger_Level : Natural := 0;
         Current_Status : Run_Status := Running;
      end record;
end Survival;