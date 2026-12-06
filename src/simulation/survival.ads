package Survival is
   type Run_Status is (Running, Dead, Goal_Reached);
   type Game_State is private;
   type Action is (Wait, Eat);

   procedure Step(State : in out Game_State; Choice : Action);
   function Day (State : Game_State) return Positive;
   function Hunger (State : Game_State) return Natural;
   function Status (State : Game_State) return Run_Status;
   function Food (State : Game_State) return Natural;

   private
      type Game_State is record
         Current_Day  : Positive := 1;
         Hunger_Level : Natural := 0;
         Current_Status : Run_Status := Running;
         Food_Stock : Natural := 40;
      end record;
end Survival;