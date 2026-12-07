with Survival; use Survival;

package body Experience is

   function Observe (Game : Game_State) return Observation is
   (
      Day   =>    Day (Game),
      Hunger   => Hunger (Game), 
      Food => Food (Game) , 
      Location => Player_Position (Game),
      Food_Available => Has_Map_Food (Game), 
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

         Base_Reward : constant Integer := 
            (case Outcome is
               when Dead => -100,
               when Goal_Reached    => 100,
               when Running => 
                  (if After.Day > Before.Day then 1 else 0));
         
         Pickup_Reward : constant Integer :=
            (if Before.Food_Available and then not After.Food_Available then 5 else 0);

         Meal_Reward : constant Integer :=
         (if After.Food >= Before.Food then 0
            elsif Before.Hunger >= 30 then 1
            else -1);
      begin
         Result := 
            (Before  => Before,
             Choice  => Choice,
             Reward  => Base_Reward + Pickup_Reward + Meal_Reward,
             After   => After,
             Outcome => Outcome);
      end;
   end Apply;
end Experience;