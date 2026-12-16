with Grid;
with Survival; use Survival;

package Experience is

   -- Record of experience. Carries the information of current day
   type Observation is record 
      Day    : Positive;
      Hunger : Natural;
      Food   : Natural;
      Location : Grid.Position;
      Fruits : Fruit_Flags;     -- which bushes have fruit
      Tick   : Day_Tick;
   end record;
   -- Transition carries the information before and after choise
   type Transition is record
      Before   : Observation;
      Choice   : Action;
      Reward   : Integer;
      After    : Observation;
      Outcome  : Run_Status;
   end record;

   function Observe (Game : Game_State) return Observation;
   -- apply the choice in current game state and writes the new Result (Transition)
   procedure Apply 
      (Game : in out Game_State;
       Choice  :  Action;
       Result  :  out Transition)
   with Pre => Status (Game) in Running;


end Experience;