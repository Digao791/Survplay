with Rewards;
with Survival; use Survival;

package body Experience is

   function Observe (Game : Game_State) return Observation is
   (
      Day   =>    Day (Game),
      Hunger   => Hunger (Game), 
      Food => Food (Game) , 
      Location => Player_Position (Game),
      Fruits => Fruits (Game),    -- which bushes have fruit
      Tick => Tick (Game)
   );

   procedure Apply 
      (Game : in out Game_State;
       Choice : Action;
       Result : out Transition)
   is
      Before : constant Observation := Observe (Game);
   begin
      Step (Game, Choice);
      declare
         Outcome : constant Run_Status := Status (Game);
         After   : constant Observation := Observe (Game);
      begin
         Result := 
            (Before  => Before,
             Choice  => Choice,
             Reward  => Rewards.Total (Before, After, Outcome),
             After   => After,
             Outcome => Outcome);
      end;
   end Apply;
end Experience;